local Import = ...
local Remotes = Import("src/core/Remotes")
local Places = Import("src/core/Places")
local PlayerData = Import("src/game/PlayerData")
local Log = Import("src/core/Log")

-- Stat and trait reroll loops. Calls used by the game:
--   RerollChampionStats(uid, { lockedStatIds })  costs stat_reroll (+1 stat_lock per locked stat)
--   RerollChampionTrait(uid, slot)               costs trait_tokens, slot is "1" or "2"
-- Every reroll is confirmed by the player data before the next one is sent.
local Reroll = {
	Name = "Reroll",
	Config = Import("src/features/reroll/Config"),
	Active = nil,
	Status = "Idle",
	Messages = { stat = "Idle", trait = "Idle" },
	Handlers = {},
	_token = 0,
}

local GRADES = { "F", "D", "C", "B", "A", "S", "SS", "SSS" }
local GRADE_RANK = {}
for index, grade in ipairs(GRADES) do
	GRADE_RANK[grade] = index
end
local STATS = { "strength", "spirit", "vitality" }
local STAT_NAMES = { strength = "Strength", spirit = "Spirit", vitality = "Vitality" }
local RARITY_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 }
local HIGH_GRADE_STARS = 3

Reroll.Stats = STATS
Reroll.StatNames = STAT_NAMES
Reroll.TargetGrades = { "B", "A", "S", "SS", "SSS" }
Reroll.KeepRarities = { "None", "Mythic", "Secret" }

function Reroll:Init(app)
	self.App = app
end

local function prettyName(id)
	local text = string.gsub(tostring(id), "_", " ")
	return (string.gsub(text, "(%a)(%w*)", function(first, rest)
		return string.upper(first) .. rest
	end))
end

local function uidSuffix(uid)
	return string.match(tostring(uid), ":(%w+)$") or tostring(uid)
end

-- Stable label for a champion (name, shiny, short id), used by the dropdowns and saved settings
function Reroll.Label(uid, champion)
	local name = prettyName(champion.id)
	if champion.shiny then
		name ..= " (Shiny)"
	end
	return name .. " #" .. uidSuffix(uid)
end

-- Champions for the dropdowns: locked first, then shiny, then by name
function Reroll.ListChampions()
	local entries = {}
	for uid, champion in pairs(PlayerData.Champions()) do
		if type(champion) == "table" and champion.id then
			table.insert(entries, {
				Label = Reroll.Label(uid, champion),
				Locked = champion.locked == true,
				Shiny = champion.shiny == true,
			})
		end
	end
	table.sort(entries, function(a, b)
		if a.Locked ~= b.Locked then
			return a.Locked
		end
		if a.Shiny ~= b.Shiny then
			return a.Shiny
		end
		return a.Label < b.Label
	end)
	local labels = {}
	for _, entry in ipairs(entries) do
		table.insert(labels, entry.Label)
	end
	return labels
end

function Reroll.FindUid(label)
	local suffix = type(label) == "string" and string.match(label, "#(%w+)$")
	if not suffix then
		return nil
	end
	for uid in pairs(PlayerData.Champions()) do
		if uidSuffix(uid) == suffix then
			return uid
		end
	end
	return nil
end

local function traitDefs()
	local defs = PlayerData.Module("Shared.TraitDefs")
	return type(defs) == "table" and defs or nil
end

function Reroll.TraitRarity(traitId)
	local defs = traitDefs()
	if not defs or type(defs.get) ~= "function" then
		return nil
	end
	local ok, def = pcall(defs.get, traitId)
	if ok and type(def) == "table" then
		local rarity = def.rarity or def.Rarity
		return rarity and tostring(rarity) or nil
	end
	return nil
end

-- Every trait id the game knows, rarest first
function Reroll.TraitIds()
	local ids, seen = {}, {}
	local function add(id)
		if type(id) == "string" and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(ids, id)
		end
	end

	local defs = traitDefs()
	if defs and type(defs.ids) == "function" then
		local ok, list = pcall(defs.ids)
		if ok and type(list) == "table" then
			for key, value in pairs(list) do
				if type(value) == "string" then
					add(value)
				elseif type(key) == "string" then
					add(key)
				end
			end
		end
	end
	local auto = PlayerData.Module("Shared.TraitAutoReroll")
	if type(auto) == "table" and type(auto.DEFAULT) == "table" then
		for _, id in pairs(auto.DEFAULT) do
			add(id)
		end
	end
	local data = PlayerData.Get()
	local settings = data and data.Settings
	if type(settings) == "table" and type(settings.AutoRerollTraits) == "table" then
		for _, id in pairs(settings.AutoRerollTraits) do
			add(id)
		end
	end

	local rank = {}
	for _, id in ipairs(ids) do
		rank[id] = RARITY_RANK[Reroll.TraitRarity(id) or ""] or 0
	end
	table.sort(ids, function(a, b)
		if rank[a] ~= rank[b] then
			return rank[a] > rank[b]
		end
		return a < b
	end)
	return ids
end

local function statGrade(champion, stat)
	local rolls = champion and champion.stat_rolls
	local entry = type(rolls) == "table" and rolls[stat] or nil
	return type(entry) == "table" and entry.grade or nil
end

local function statRank(champion, stat)
	return GRADE_RANK[tostring(statGrade(champion, stat))] or 0
end

local function traitAt(champion, slot)
	local traits = champion and champion.traits
	if type(traits) ~= "table" then
		return nil
	end
	return traits[slot] or traits[tonumber(slot)]
end

function Reroll.DescribeStats(champion)
	if not champion then
		return "No champion selected"
	end
	local parts = {}
	for _, stat in ipairs(STATS) do
		table.insert(parts, STAT_NAMES[stat] .. " " .. tostring(statGrade(champion, stat) or "-"))
	end
	return table.concat(parts, "  ·  ")
end

function Reroll.DescribeTraits(champion)
	if not champion then
		return "No champion selected"
	end
	return string.format("Slot 1: %s  ·  Slot 2: %s", tostring(traitAt(champion, "1") or "-"), tostring(traitAt(champion, "2") or "-"))
end

-- Changes on every accepted reroll (the item counter always drops)
local function statSignature(uid)
	local champion = PlayerData.Champion(uid)
	local parts = { tostring(PlayerData.Item("stat_reroll")) }
	for _, stat in ipairs(STATS) do
		local rolls = champion and champion.stat_rolls
		local entry = type(rolls) == "table" and rolls[stat] or nil
		table.insert(parts, type(entry) == "table" and (tostring(entry.grade) .. tostring(entry.roll)) or "-")
	end
	return table.concat(parts, "|")
end

local function traitSignature(uid, slot)
	return tostring(PlayerData.Item("trait_tokens")) .. "|" .. tostring(traitAt(PlayerData.Champion(uid), slot))
end

function Reroll:_isCurrent(token)
	return self._token == token and self.App and self.App.Running
end

function Reroll:_waitResult(token, read, before)
	local deadline = os.clock() + self.Config.ResultTimeout
	while self:_isCurrent(token) and os.clock() < deadline do
		if read() ~= before then
			return true
		end
		task.wait()
	end
	return false
end

-- The reroll machines are in the Upgrades area of the lobby
local function goToMachines()
	if game.PlaceId == Places.Lobby then
		Remotes.Invoke("HubWarp_Request", "Upgrades")
		task.wait(1.5)
	end
end

function Reroll:_runStat(token)
	local cfg = self.Config
	local uid = Reroll.FindUid(cfg.StatChampion)
	if not uid then
		return "Select a champion first"
	end
	local wanted = {}
	for _, stat in ipairs(STATS) do
		if cfg.StatList[stat] then
			table.insert(wanted, stat)
		end
	end
	if #wanted == 0 then
		return "Select at least one stat"
	end
	local target = GRADE_RANK[cfg.StatTarget] or GRADE_RANK.S
	local champion = PlayerData.Champion(uid)
	if not champion then
		return "Champion not found"
	end
	if target >= GRADE_RANK.SS and (tonumber(champion.stars) or 0) < HIGH_GRADE_STARS then
		return "SS and SSS need a 3 star champion"
	end

	goToMachines()
	local rolls, failures = 0, 0
	while self:_isCurrent(token) do
		champion = PlayerData.Champion(uid)
		if not champion then
			return "Champion is gone"
		end

		local missing = 0
		local locks = {}
		for _, stat in ipairs(wanted) do
			if statRank(champion, stat) >= target then
				table.insert(locks, stat)
			else
				missing += 1
			end
		end
		if missing == 0 then
			return string.format("Done after %d rerolls: %s", rolls, Reroll.DescribeStats(champion))
		end
		if PlayerData.Item("stat_reroll") < 1 then
			return string.format("Out of Stat Rerolls after %d rerolls", rolls)
		end
		if not cfg.StatUseLocks then
			locks = {}
		elseif #locks > PlayerData.Item("stat_lock") then
			-- rerolling without the locks would throw away the stats that already reached the grade
			return string.format("Out of Stat Locks after %d rerolls (%d needed)", rolls, #locks)
		end

		self.Status = string.format("Rerolling (%d done): %s", rolls, Reroll.DescribeStats(champion))
		local before = statSignature(uid)
		Remotes.Invoke("RerollChampionStats", uid, locks)
		if self:_waitResult(token, function()
			return statSignature(uid)
		end, before) then
			rolls += 1
			failures = 0
		else
			failures += 1
			if failures >= cfg.MaxFailures then
				return "The game did not accept the reroll (go to the reroll machines and try again)"
			end
		end
		if cfg.Delay > 0 then
			task.wait(cfg.Delay)
		end
	end
	return "Stopped"
end

function Reroll:_runTrait(token)
	local cfg = self.Config
	local uid = Reroll.FindUid(cfg.TraitChampion)
	if not uid then
		return "Select a champion first"
	end
	local slot = tostring(cfg.TraitSlot or "1")
	if not next(cfg.TraitTargets) then
		return "Select at least one trait to stop at"
	end
	local keepRank = RARITY_RANK[cfg.TraitKeepRarity]

	goToMachines()
	local rolls, failures = 0, 0
	while self:_isCurrent(token) do
		local champion = PlayerData.Champion(uid)
		if not champion then
			return "Champion is gone"
		end

		local current = traitAt(champion, slot)
		if current and cfg.TraitTargets[current] then
			return string.format("Got %s after %d rerolls", current, rolls)
		end
		if current and rolls > 0 and keepRank then
			local rarity = Reroll.TraitRarity(current)
			if rarity and (RARITY_RANK[rarity] or 0) >= keepRank then
				return string.format("Kept %s (%s) after %d rerolls", current, rarity, rolls)
			end
		end
		if PlayerData.Item("trait_tokens") < 1 then
			return string.format("Out of Trait Tokens after %d rerolls", rolls)
		end

		self.Status = string.format("Rerolling slot %s (%d done): %s", slot, rolls, tostring(current or "-"))
		local before = traitSignature(uid, slot)
		Remotes.Invoke("RerollChampionTrait", uid, slot)
		if self:_waitResult(token, function()
			return traitSignature(uid, slot)
		end, before) then
			rolls += 1
			failures = 0
		else
			failures += 1
			if failures >= cfg.MaxFailures then
				return "The game did not accept the reroll (check the slot is unlocked)"
			end
		end
		if cfg.Delay > 0 then
			task.wait(cfg.Delay)
		end
	end
	return "Stopped"
end

function Reroll:_start(kind, runner)
	self:Stop()
	local token = self._token
	self.Active = kind
	self.Status = "Starting"
	task.spawn(function()
		local ok, message = pcall(runner, self, token)
		if not ok then
			message = "Error: " .. tostring(message)
		end
		if self._token == token then
			self.Active = nil
			self.Status = message
			self.Messages[kind] = message
			Log.Add("%s reroll: %s", kind, message)
			if self.Handlers[kind] then
				pcall(self.Handlers[kind], message)
			end
		end
	end)
end

function Reroll:StartStat()
	self:_start("stat", Reroll._runStat)
end

function Reroll:StartTrait()
	self:_start("trait", Reroll._runTrait)
end

function Reroll:Stop()
	self._token += 1
	if self.Active then
		self.Messages[self.Active] = "Stopped"
	end
	self.Active = nil
end

return Reroll
