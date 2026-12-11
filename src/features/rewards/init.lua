local Import = ...
local Remotes = Import("src/core/Remotes")
local PlayerData = Import("src/game/PlayerData")
local Log = Import("src/core/Log")

-- Free rewards:
--   ClaimQuest(questId), ClaimAllSeasonPass(), ClaimAllMilestones(), ClaimAllDiscoveries(), ClaimDailyBonus()
-- A claim is only sent when the player data changed since the last attempt.
local Rewards = {
	Name = "Rewards",
	Config = Import("src/features/rewards/Config"),
	_running = false,
}

local STALE_RETRY = 1800
local attempts = {}

function Rewards:Init(app)
	self.App = app
	self:Start()
end

function Rewards:IsRunning()
	return self._running and self.App.Running
end

local function shouldTry(key, signature, retryDelay)
	local last = attempts[key]
	if not last then
		return true
	end
	local elapsed = os.clock() - last.At
	if last.Signature ~= signature then
		return elapsed >= retryDelay
	end
	return elapsed >= STALE_RETRY
end

local function claim(key, signature, remote, ...)
	attempts[key] = { Signature = signature, At = os.clock() }
	Log.Add("Claim %s", key)
	Remotes.Invoke(remote, ...)
	task.wait(1)
end

local function countsSignature(progress)
	local counts = type(progress) == "table" and progress.counts or nil
	if type(counts) ~= "table" then
		return tostring(progress)
	end
	local parts = {}
	for index, value in pairs(counts) do
		table.insert(parts, tostring(index) .. "=" .. tostring(value))
	end
	table.sort(parts)
	return table.concat(parts, ",")
end

-- Milestones with the next tier already reached (Config.Quests.Milestones)
local function claimableMilestones(data)
	local defs = PlayerData.Module("Config.Quests.Milestones")
	if type(defs) ~= "table" then
		return nil
	end
	local claimed = type(data.ClaimedMilestones) == "table" and data.ClaimedMilestones or {}
	local stats = type(data.Stats) == "table" and data.Stats or {}
	local ready = {}
	for _, def in pairs(defs) do
		if type(def) == "table" and def.id and type(def.tiers) == "table" and type(def.source) == "table" then
			local level = tonumber(claimed[def.id]) or 0
			local tier = def.tiers[level + 1]
			local value
			if def.source.kind == "stat" then
				value = (tonumber(stats[def.source.stat]) or 0) / (tonumber(def.source.scale) or 1)
			elseif def.source.kind == "count" then
				value = PlayerData.Count(data[def.source.field])
			end
			if type(tier) == "table" and value and value >= (tonumber(tier.threshold) or math.huge) then
				table.insert(ready, def.id .. ":" .. (level + 1))
			end
		end
	end
	table.sort(ready)
	return ready
end

function Rewards:_claimAll(data)
	local cfg = self.Config

	if cfg.AutoDailyBonus and data.DailyBonusClaimed == false and shouldTry("daily", "daily", cfg.ClaimRetryDelay) then
		claim("daily", "daily", "ClaimDailyBonus")
	end

	if cfg.AutoQuests and type(data.QuestProgress) == "table" then
		local quests = {}
		for questId, progress in pairs(data.QuestProgress) do
			table.insert(quests, { Id = tostring(questId), Signature = countsSignature(progress) })
		end
		for _, quest in ipairs(quests) do
			if not self:IsRunning() then
				return
			end
			if shouldTry("quest:" .. quest.Id, quest.Signature, cfg.QuestRetryDelay) then
				claim("quest:" .. quest.Id, quest.Signature, "ClaimQuest", quest.Id)
			end
		end
	end

	if cfg.AutoSeasonPass and type(data.SeasonPass) == "table" then
		local parts = {}
		for season, state in pairs(data.SeasonPass) do
			if type(state) == "table" then
				table.insert(parts, tostring(season) .. "=" .. tostring(state.xp) .. "/" .. PlayerData.Count(state.claimedFree))
			end
		end
		table.sort(parts)
		local signature = table.concat(parts, ",")
		if signature ~= "" and shouldTry("season", signature, cfg.ClaimRetryDelay) then
			claim("season", signature, "ClaimAllSeasonPass")
		end
	end

	if cfg.AutoMilestones then
		local ready = claimableMilestones(data)
		if ready and #ready > 0 then
			local signature = table.concat(ready, ",")
			if shouldTry("milestones", signature, cfg.ClaimRetryDelay) then
				claim("milestones", signature, "ClaimAllMilestones")
			end
		end
	end

	if cfg.AutoDiscoveries then
		local signature = string.format("%d/%d", PlayerData.Count(data.DiscoveredCharacters), PlayerData.Count(data.DiscoveredShinies))
		if shouldTry("discoveries", signature, cfg.ClaimRetryDelay) then
			claim("discoveries", signature, "ClaimAllDiscoveries")
		end
	end
end

-- Codes: the known list plus whatever CodeListGet returns; each code is tried once per session
local triedCodes = {}
function Rewards:_redeemCodes()
	local codes = {}
	for _, code in ipairs(self.Config.Codes) do
		table.insert(codes, code)
	end
	local ok, list = Remotes.Invoke("CodeListGet")
	if ok and type(list) == "table" then
		for key, value in pairs(list) do
			local code = type(value) == "string" and value or (type(key) == "string" and key) or (type(value) == "table" and (value.code or value.key or value.id))
			if type(code) == "string" then
				table.insert(codes, code)
			end
		end
	end
	for _, code in ipairs(codes) do
		local key = string.lower(code)
		if not triedCodes[key] and self:IsRunning() and self.Config.AutoCodes then
			triedCodes[key] = true
			Log.Add("Redeeming code %s", key)
			Remotes.Invoke("RedeemCode", key)
			task.wait(1)
		end
	end
end

function Rewards:_loop()
	local cfg = self.Config
	local lastBooster = -math.huge
	while self:IsRunning() do
		local data = PlayerData.Get()
		if data then
			pcall(self._claimAll, self, data)
			if cfg.AutoCodes and os.clock() - (self._codesAt or -math.huge) >= 600 then
				self._codesAt = os.clock()
				pcall(self._redeemCodes, self)
			end
			if cfg.AutoUseBoosters and os.clock() - lastBooster >= 5 then
				for _, id in ipairs(cfg.Boosters) do
					if cfg.AutoBoosters[id] and PlayerData.Item(id) > 0 then
						lastBooster = os.clock()
						Log.Add("Using %s", id)
						Remotes.Invoke("UseBooster", id)
					end
				end
			end
		end
		task.wait(cfg.Interval)
	end
end

function Rewards:Warp(id)
	task.spawn(Remotes.Invoke, "HubWarp_Request", id)
end

function Rewards:Start()
	if self._running then
		return
	end
	self._running = true
	task.spawn(self._loop, self)
end

function Rewards:Stop()
	self._running = false
end

return Rewards
