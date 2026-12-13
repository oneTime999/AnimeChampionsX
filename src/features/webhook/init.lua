local Import = ...
local Services = Import("src/core/Services")
local Http = Import("src/core/Http")
local Store = Import("src/core/Store")
local MatchUI = Import("src/game/MatchUI")
local RaidEvents = Import("src/game/RaidEvents")
local PlayerData = Import("src/game/PlayerData")
local Allowance = Import("src/game/Allowance")
local Inventory = Import("src/game/Inventory")
local Embed = Import("src/features/webhook/Embed")
local Tower = Import("src/features/webhook/Tower")
local Log = Import("src/core/Log")

-- Raid reports use the server's run summary (MatchResults_Snapshot), the same data the
-- "Raid Completed" screen shows: rewards (chests included), stats, clear time and MVPs.
-- A run is reported when the next run starts, or once its summary stops changing.
local QUIET_TIME = 10
local MIN_WAIT = 20

local MVP_STATS = {
	{ Key = "damageDealt", Label = "Damage" },
	{ Key = "damageTaken", Label = "Tank" },
	{ Key = "healingDone", Label = "Healer" },
}

local ITEM_NAMES = {
	gems = "Gems",
	gold = "Gold",
	raid_medal = "Raid Medals",
	tower_coin = "Tower Coins",
	trait_tokens = "Trait Tokens",
	SeasonXP = "Season XP",
}

local Webhook = {
	Name = "Webhook",
	Config = Import("src/features/webhook/Config"),
	Session = { Wins = 0, Losses = 0 },
	HasPending = false,
	_running = false,
}

local function prettyName(id)
	local text = string.gsub(tostring(id), "_", " ")
	return (string.gsub(text, "(%a)(%w*)", function(first, rest)
		return string.upper(first) .. rest
	end))
end

function Webhook.ItemName(id)
	return ITEM_NAMES[id] or prettyName(id)
end

function Webhook:IsValidPlace()
	return game.PlaceId == self.Config.PlaceId
end

function Webhook:IsRunning()
	return self._running and self.App.Running
end

function Webhook:Post(payload)
	return Http.PostJson(Http.WithQuery(self.Config.Url, "with_components=true"), payload)
end

-- Item counts from the player data, or from the inventory screen as a fallback
local function readItems(keys)
	local amounts = {}
	local data = PlayerData.Get()
	local items = data and data.Items
	if type(items) == "table" then
		for _, key in ipairs(keys) do
			amounts[key] = tonumber(items[key]) or 0
		end
		return amounts
	end
	local ok, list = pcall(Inventory.GetItems)
	if ok and type(list) == "table" then
		for _, key in ipairs(keys) do
			amounts[key] = Inventory.Find(list, key)
		end
	end
	return amounts
end

local function readEntries(entries)
	local keys = {}
	for _, entry in ipairs(entries) do
		table.insert(keys, entry.Key)
	end
	return readItems(keys)
end

function Webhook:ReadResources()
	local resources = {}
	local amounts = readEntries(self.Config.Resources)
	for _, entry in ipairs(self.Config.Resources) do
		if amounts[entry.Key] then
			table.insert(resources, { Label = entry.Label, Amount = amounts[entry.Key] })
		end
	end
	return resources
end

-- "13/15": wins left for the current raid (hourly limit, or the daily limit of event raids)
function Webhook.WinsLeft()
	local used, limit = Allowance.Get(Allowance.MapOf(RaidEvents.ActivityId))
	if not used then
		return nil
	end
	return string.format("%d/%d", math.max(0, limit - used), limit)
end

function Webhook:SendStatus()
	local cfg = self.Config
	if not cfg.Enabled or cfg.Url == "" or not Http.IsSupported() then
		return false
	end
	local amounts = readEntries(cfg.StatusResources)
	local resources = {}
	self._baseline = self._baseline or {}
	for _, entry in ipairs(cfg.StatusResources) do
		local amount = amounts[entry.Key]
		if amount then
			self._baseline[entry.Key] = self._baseline[entry.Key] or amount
			table.insert(resources, { Label = entry.Label, Amount = amount, Gained = amount - self._baseline[entry.Key] })
		end
	end
	-- real time since the script started in this server (DistributedGameTime slows down with low FPS)
	return self:Post(Embed.Status(cfg, resources, os.time() - self._startedAt, {
		Wins = self.Session.Wins,
		Losses = self.Session.Losses,
		WinsLeft = Webhook.WinsLeft(),
	}))
end

local function readLastSent()
	return tonumber(Store.GetMeta("StatusLastSent"))
end

local function writeLastSent(value)
	Store.SetMeta("StatusLastSent", value)
end

function Webhook:_statusLoop()
	local cfg = self.Config
	local lastSent = readLastSent() or os.time()
	if not readLastSent() then
		writeLastSent(lastSent)
	end

	local lastBaselineTry = -math.huge
	while self.App.Running do
		local now = os.time()
		if now - lastSent >= cfg.StatusInterval then
			lastSent = now
			writeLastSent(now)
			if cfg.StatusEnabled then
				pcall(self.SendStatus, self)
			end
		end
		if not self._baseline and os.clock() - lastBaselineTry >= 30 then
			lastBaselineTry = os.clock()
			local amounts = readEntries(cfg.StatusResources)
			if next(amounts) then
				self._baseline = amounts
			end
		end
		task.wait(1)
	end
end

function Webhook:SendTower(stats, rewards, lastFloor)
	local cfg = self.Config
	if not cfg.Enabled or not cfg.SendTower or cfg.Url == "" or not Http.IsSupported() then
		return false
	end
	return self:Post(Embed.Tower(cfg, stats, rewards, lastFloor))
end

function Webhook:SendTest()
	return self:Post(Embed.Test(self.Config))
end

local function myMember(snapshot)
	local members = type(snapshot.members) == "table" and snapshot.members or {}
	local first = nil
	for _, member in pairs(members) do
		if type(member) == "table" then
			first = first or member
			if tonumber(member.userId) == Services.LocalPlayer.UserId then
				return member
			end
		end
	end
	return first
end

-- Levels shown on the hotbar tiles (HUD.Hotbar[.Bottom].ChampionBar.Tiles.<uid>, "Lv 54").
-- The tiles are rebuilt when a stage or run changes, so the last levels seen are kept.
local function readHotbarLevels()
	local levels = {}
	local gui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	local hud = gui and gui:FindFirstChild("HUD")
	local hotbar = hud and hud:FindFirstChild("Hotbar")
	local bar = hotbar and hotbar:FindFirstChild("ChampionBar", true)
	local tiles = bar and bar:FindFirstChild("Tiles")
	if not tiles then
		return levels
	end
	for _, tile in ipairs(tiles:GetChildren()) do
		for _, item in ipairs(tile:GetDescendants()) do
			if item:IsA("TextLabel") then
				local level = tonumber(string.match(item.Text, "^Lv%s*(%d+)"))
				if level then
					levels[tile.Name] = level
					break
				end
			end
		end
	end
	return levels
end

function Webhook:UpdateLevels()
	self._seenLevels = self._seenLevels or {}
	for uid, level in pairs(readHotbarLevels()) do
		self._seenLevels[uid] = level
	end
end

-- Equipped champions with their level, and the gain since the previous report
function Webhook:ReadTeam()
	self:UpdateLevels()
	local data = PlayerData.Get()
	local equipped = data and type(data.EquippedChampions) == "table" and data.EquippedChampions or {}
	local champions = data and type(data.Champions) == "table" and data.Champions or {}
	self._levels = self._levels or {}
	local team = {}
	for index = 1, 10 do
		local uid = equipped[index] or equipped[tostring(index)]
		if uid == nil then
			break
		end
		local champion = champions[uid]
		local level = self._seenLevels and self._seenLevels[tostring(uid)] or nil
		if type(champion) == "table" then
			local previous = self._levels[uid]
			table.insert(team, {
				Name = prettyName(champion.id) .. (champion.shiny and " (Shiny)" or ""),
				Level = level,
				Gained = level and previous and level > previous and level - previous or 0,
			})
			self._levels[uid] = level or previous
		end
	end
	return team
end

function Webhook:BuildMatch(pending)
	local entry = pending.RunId and RaidEvents.Snapshots[pending.RunId] or nil
	local snapshot = entry and entry.Data or {}

	local activity = tostring(snapshot.activityId or RaidEvents.ActivityId or "")
	local mapId, tier = string.match(activity, "^([^/]+)/(%d+)")
	local map = mapId and string.format("%s (Tier %s)", prettyName(mapId), tier) or (activity ~= "" and prettyName(activity) or "Raid")

	local rewards = {}
	if type(snapshot.rewards) == "table" then
		for _, reward in pairs(snapshot.rewards) do
			if type(reward) == "table" then
				local id = reward.itemId or reward.characterId or reward.championId or reward.id or reward.kind or "item"
				table.insert(rewards, { Name = Webhook.ItemName(tostring(id)), Amount = tonumber(reward.amount) or 1 })
			end
		end
	end

	local member = myMember(snapshot)
	local stats = member and type(member.stats) == "table" and member.stats or snapshot.stats
	local mvps = {}
	local champions = member and type(member.champions) == "table" and member.champions or {}
	for _, stat in ipairs(MVP_STATS) do
		local best, bestValue = nil, 0
		for _, champion in pairs(champions) do
			local value = type(champion) == "table" and type(champion.stats) == "table" and tonumber(champion.stats[stat.Key]) or 0
			if value > bestValue then
				best, bestValue = champion, value
			end
		end
		if best then
			table.insert(mvps, { Label = stat.Label, Name = prettyName(best.characterId), Value = bestValue })
		end
	end

	local duration = tonumber(snapshot.clearTimeSeconds)
	if not duration and pending.StartedAt then
		duration = pending.EndedAt - pending.StartedAt
	end

	-- the server's final word on the run wins over the first signal seen
	local outcome = RaidEvents.ParseOutcome(snapshot.status) or pending.Outcome
	if pending.RunId and pending.RunId == RaidEvents.RunId and RaidEvents.Outcome then
		outcome = RaidEvents.Outcome
	end

	return {
		Outcome = outcome,
		Map = map,
		Duration = duration,
		WinsLeft = Webhook.WinsLeft(),
		Stats = type(stats) == "table" and stats or nil,
		Mvps = mvps,
		Rewards = rewards,
		Note = snapshot.rewardNote and tostring(snapshot.rewardNote) or nil,
		Team = self.Config.ShowLevels and self:ReadTeam() or nil,
	}
end

function Webhook:SendMatch(pending)
	local match = self:BuildMatch(pending)
	if match.Outcome == "VICTORY" then
		self.Session.Wins += 1
	else
		self.Session.Losses += 1
	end
	local names = {}
	for _, reward in ipairs(match.Rewards) do
		table.insert(names, reward.Name .. " " .. reward.Amount)
	end
	Log.Add("Webhook %s: %s", match.Outcome, #names > 0 and table.concat(names, ", ") or "no rewards")

	local cfg = self.Config
	if not cfg.Enabled or cfg.Url == "" or not Http.IsSupported() then
		return
	end
	if match.Outcome == "VICTORY" and not cfg.SendOnVictory then
		return
	end
	if match.Outcome == "DEFEAT" and not cfg.SendOnDefeat then
		return
	end
	self:Post(Embed.Match(cfg, match, self.Session, self:ReadResources()))
end

function Webhook:_isFinal(pending)
	local now = os.clock()
	if RaidEvents.RunStartedAt > pending.EndedAt or now - pending.EndedAt >= self.Config.FallbackTimeout then
		return true
	end
	local raids = self.App:Get("raids")
	if raids and raids.ChestPending then
		pending.ChestAt = now
		return false
	end
	local entry = pending.RunId and RaidEvents.Snapshots[pending.RunId] or nil
	-- the server still waits for a chest to be opened: its rewards are not in the summary yet
	if entry and type(entry.Data) == "table" and entry.Data.chestWaiting == true then
		return false
	end
	local lastChange = math.max(entry and entry.At or pending.EndedAt, pending.ChestAt or -math.huge)
	return now - pending.EndedAt >= MIN_WAIT and now - lastChange >= QUIET_TIME
end

function Webhook:_raidLoop()
	local handledEndAt = -math.huge
	local pending = nil
	local lastLevels = -math.huge
	while self:IsRunning() do
		if self.Config.ShowLevels and os.clock() - lastLevels >= 3 then
			lastLevels = os.clock()
			pcall(self.UpdateLevels, self)
		end
		if not pending and RaidEvents.Outcome and RaidEvents.EndedAt > handledEndAt then
			handledEndAt = RaidEvents.EndedAt
			if RaidEvents.IsRaid() ~= false and not MatchUI.IsTower() then
				pending = {
					RunId = RaidEvents.RunId,
					Outcome = RaidEvents.Outcome,
					EndedAt = RaidEvents.EndedAt,
					StartedAt = RaidEvents.RunStartedAt > -math.huge and RaidEvents.RunStartedAt or nil,
				}
			end
		end

		-- an end that the server later contradicted (run still ongoing): forget it
		if pending and not RaidEvents.Outcome and RaidEvents.EndedAt < pending.EndedAt and RaidEvents.RunStartedAt <= pending.EndedAt then
			pending = nil
		end
		self.HasPending = pending ~= nil

		if pending then
			if not pending.RunId and RaidEvents.RunStartedAt <= pending.EndedAt then
				pending.RunId = RaidEvents.RunId
			end
			if self:_isFinal(pending) then
				local finished = pending
				pending = nil
				pcall(self.SendMatch, self, finished)
			end
		end
		task.wait(0.5)
	end
end

-- Pings @everyone when a new copy of a watched champion (Ice Admiral) shows up in the inventory.
-- The champions owned when the script starts are only remembered, never reported.
function Webhook:_watchChampions()
	local known = nil
	local watched = {}
	for _, id in ipairs(self.Config.PingChampionIds) do
		watched[string.lower(id)] = true
	end
	while self.App.Running do
		local data = PlayerData.Get()
		local champions = data and type(data.Champions) == "table" and data.Champions or nil
		-- an empty list is a save that has not loaded yet, never the baseline
		if champions and next(champions) then
			local current, counts = {}, {}
			for uid, champion in pairs(champions) do
				local id = type(champion) == "table" and string.lower(tostring(champion.id)) or ""
				if watched[id] then
					current[uid] = id
					counts[id] = (counts[id] or 0) + 1
				end
			end
			if known then
				for uid, id in pairs(current) do
					if not known[uid] and self.Config.PingChampions then
						local cfg = self.Config
						if cfg.Enabled and cfg.Url ~= "" and Http.IsSupported() then
							Log.Add("New %s, pinging", id)
							pcall(self.Post, self, Embed.Ping(cfg))
							pcall(self.Post, self, Embed.Drop(cfg, prettyName(id), counts[id]))
						end
					end
				end
			end
			known = current
		end
		task.wait(3)
	end
end

function Webhook:Init(app)
	self.App = app
	task.spawn(self._watchChampions, self)
	self._startedAt = os.time()
	task.spawn(self._statusLoop, self)
	if not self:IsValidPlace() then
		return
	end
	self._running = true
	task.spawn(RaidEvents.Init, app)
	task.spawn(function()
		pcall(Tower.Run, self)
	end)
	task.spawn(self._raidLoop, self)
end

function Webhook:Stop()
	self._running = false
end

return Webhook
