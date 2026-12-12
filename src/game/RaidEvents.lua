local Import = ...
local Services = Import("src/core/Services")
local Log = Import("src/core/Log")

-- Match state as the server reports it (ReplicatedStorage.Network), in the order seen in a raid:
--   MatchResults_Snapshot      every few seconds: runId, gamemodeId, status ("ongoing" / "victory"), chestWaiting
--   AwardDrops                 gold drops, claimed by the game about 2s later
--   TeleportTransition_Begin   next stage (after Raid_ReadyNextStage) or replay accepted
--   MatchResults_OutcomeBanner ("victory") when the boss dies
--   ResourcesGet_Show          reward popup; chests use popupId "chest:<ChestId>"
--   MatchResults_Open(true)    results window, after the chest popup is dismissed
--   MatchResults_VoteState     replay votes
--   Gamemode_RunReset(runId)   a new run started
local RaidEvents = {
	RunId = nil,
	GamemodeId = nil,
	ActivityId = nil,
	Status = nil,
	ChestWaiting = nil,
	Outcome = nil,
	EndedAt = -math.huge,
	RunStartedAt = -math.huge,
	SnapshotAt = -math.huge,
	TransitionAt = -math.huge,
	ResultsOpenAt = -math.huge,
	LastDropAt = -math.huge,
	VoteSeenAt = -math.huge,
	RefusedAt = -math.huge,
	LastPopupId = nil,
	Popups = {},
	Snapshots = {},
}

local finished = {}
local popupCount = 0
local snapshotOrder = {}
local MAX_SNAPSHOTS = 6

-- What the results screen shows of a run; the server repeats the same snapshot every few
-- seconds, so only a different summary counts as a change
local function summarySignature(data)
	local parts = { tostring(data.status), tostring(data.chestWaiting), tostring(data.rewardNote), tostring(data.clearTimeSeconds) }
	if type(data.rewards) == "table" then
		local rewards = {}
		for _, reward in pairs(data.rewards) do
			if type(reward) == "table" then
				table.insert(rewards, tostring(reward.itemId or reward.characterId or reward.kind) .. "=" .. tostring(reward.amount))
			end
		end
		table.sort(rewards)
		table.insert(parts, table.concat(rewards, ","))
	end
	if type(data.stats) == "table" then
		for _, key in ipairs({ "damageDealt", "damageTaken", "healingDone", "enemiesDefeated" }) do
			table.insert(parts, tostring(data.stats[key]))
		end
	end
	return table.concat(parts, "|")
end

-- Latest snapshot of each recent run: the run summary shown on the results screen
-- (rewards incl. chests, stats, clearTimeSeconds, rewardNote, members/champions).
-- At is the last time the summary changed.
local function storeSnapshot(runId, data)
	if not runId then
		return
	end
	local signature = summarySignature(data)
	local previous = RaidEvents.Snapshots[runId]
	if previous then
		previous.Data = data
		if previous.Signature == signature then
			return
		end
	else
		table.insert(snapshotOrder, runId)
		if #snapshotOrder > MAX_SNAPSHOTS then
			RaidEvents.Snapshots[table.remove(snapshotOrder, 1)] = nil
		end
	end
	RaidEvents.Snapshots[runId] = { Data = data, At = os.clock(), Signature = signature }
end

local initialized = false

local function describe(...)
	local parts = {}
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if type(value) == "table" then
			local fields = {}
			for key, item in pairs(value) do
				table.insert(fields, tostring(key) .. "=" .. (type(item) == "table" and "{...}" or tostring(item)))
			end
			table.insert(parts, "{" .. table.concat(fields, ", ") .. "}")
		else
			table.insert(parts, tostring(value))
		end
	end
	return table.concat(parts, " | ")
end

function RaidEvents.ParseOutcome(status)
	if status == nil then
		return nil
	end
	local text = string.lower(tostring(status))
	if text == "" or text == "ongoing" then
		return nil
	end
	for _, word in ipairs({ "vic", "win", "clear", "success", "complete" }) do
		if string.find(text, word, 1, true) then
			return "VICTORY"
		end
	end
	return "DEFEAT"
end

-- true for raids, false for other modes (Infinite Tower), nil before the first snapshot
function RaidEvents.IsRaid()
	if not RaidEvents.GamemodeId then
		return nil
	end
	return string.find(string.lower(RaidEvents.GamemodeId), "raid", 1, true) ~= nil
end

-- force: used by the fallbacks (guesses from the map/UI), ends the run even if an older end is
-- still stored. A guessed end is dropped as soon as the server says the run is still ongoing.
function RaidEvents.MarkEnded(outcome, source, force)
	if not outcome or (RaidEvents.Outcome and not force) then
		return false
	end
	RaidEvents.Outcome = outcome
	RaidEvents.EndedAt = os.clock()
	RaidEvents.Guessed = force == true
	if RaidEvents.RunId and not force then
		finished[RaidEvents.RunId] = true
	end
	Log.Add("Run %s ended: %s (%s)", tostring(RaidEvents.RunId), outcome, source)
	return true
end

local function startRun(runId, source)
	RaidEvents.RunId = runId
	RaidEvents.Outcome = nil
	RaidEvents.ChestWaiting = nil
	RaidEvents.RunStartedAt = os.clock()
	Log.Add("Run started %s (%s)", tostring(runId), source)
end

local handlers = {}

function handlers.MatchResults_Snapshot(data)
	if type(data) ~= "table" then
		return
	end
	local runId = data.runId ~= nil and tostring(data.runId) or nil
	storeSnapshot(runId, data)
	if runId and runId ~= RaidEvents.RunId and finished[runId] then
		return
	end

	local outcome = RaidEvents.ParseOutcome(data.status)
	if runId and runId ~= RaidEvents.RunId then
		if RaidEvents.RunId == nil then
			RaidEvents.RunId = runId
		elseif outcome then
			RaidEvents.RunId = runId
			RaidEvents.Outcome = nil
		else
			startRun(runId, "snapshot")
		end
	end

	RaidEvents.SnapshotAt = os.clock()
	RaidEvents.GamemodeId = data.gamemodeId ~= nil and tostring(data.gamemodeId) or RaidEvents.GamemodeId
	RaidEvents.ActivityId = data.activityId ~= nil and tostring(data.activityId) or RaidEvents.ActivityId
	RaidEvents.Status = data.status ~= nil and tostring(data.status) or nil
	RaidEvents.ChestWaiting = data.chestWaiting

	if outcome then
		if RaidEvents.Guessed then
			RaidEvents.Guessed = false
			if RaidEvents.Outcome ~= outcome then
				RaidEvents.Outcome = nil
			end
			if RaidEvents.RunId then
				finished[RaidEvents.RunId] = true
			end
		end
		RaidEvents.MarkEnded(outcome, "snapshot " .. tostring(data.status))
	elseif RaidEvents.Outcome and RaidEvents.Guessed and runId == RaidEvents.RunId then
		Log.Add("Guessed end dropped: run %s is still ongoing", tostring(runId))
		RaidEvents.Outcome = nil
		RaidEvents.Guessed = false
		RaidEvents.EndedAt = -math.huge
	end
	if RaidEvents.Outcome and RaidEvents.RunId then
		finished[RaidEvents.RunId] = true
	end
end

function handlers.MatchResults_OutcomeBanner(outcome)
	if RaidEvents.Guessed and RaidEvents.Outcome ~= RaidEvents.ParseOutcome(outcome) then
		RaidEvents.Outcome = nil
	end
	RaidEvents.Guessed = false
	RaidEvents.MarkEnded(RaidEvents.ParseOutcome(outcome), "banner " .. tostring(outcome))
end

function handlers.Gamemode_RunReset(runId)
	startRun(runId ~= nil and tostring(runId) or nil, "run reset")
end

function handlers.TeleportTransition_Begin(_, info)
	RaidEvents.TransitionAt = os.clock()
	Log.Add("Transition to %s", type(info) == "table" and tostring(info.activityId) or "?")
end

function handlers.MatchResults_Open(open)
	if open then
		RaidEvents.ResultsOpenAt = os.clock()
		Log.Add("Results window opened")
	end
end

function handlers.MatchResults_VoteState(state)
	if type(state) ~= "table" then
		return
	end
	local mine = nil
	if type(state.votes) == "table" then
		for _, vote in pairs(state.votes) do
			if type(vote) == "table" and tonumber(vote.userId) == Services.LocalPlayer.UserId then
				mine = vote
			end
		end
	end
	if mine then
		RaidEvents.VoteSeenAt = os.clock()
	end
	Log.Add("Vote state: phase=%s outcome=%s mine=%s", tostring(state.phase), tostring(state.outcome), mine and tostring(mine.option) or "none")
end

function handlers.ResourcesGet_Show(_, meta)
	local popupId = type(meta) == "table" and meta.popupId or nil
	if popupId == nil then
		return
	end
	popupId = tostring(popupId)
	popupCount += 1
	if popupCount > 50 then
		popupCount = 0
		table.clear(RaidEvents.Popups)
	end
	RaidEvents.Popups[popupId] = os.clock()
	RaidEvents.LastPopupId = popupId
	Log.Add("Rewards popup %s", popupId)
end

function handlers.AwardDrops()
	RaidEvents.LastDropAt = os.clock()
end

function handlers.Departure_Refused(...)
	RaidEvents.RefusedAt = os.clock()
	Log.Add("Departure refused: %s", describe(...))
end

function handlers.Lobby_Notice(...)
	Log.Add("Notice: %s", describe(...))
end

function RaidEvents.Init(app)
	if initialized then
		return
	end
	initialized = true
	local network = Services.ReplicatedStorage:WaitForChild("Network", 30)
	if not network then
		return
	end
	for name, handler in pairs(handlers) do
		task.spawn(function()
			local remote = network:WaitForChild(name, 30)
			if remote and remote:IsA("RemoteEvent") and app.Running then
				app:Connect(remote.OnClientEvent, function(...)
					pcall(handler, ...)
				end)
			end
		end)
	end
end

return RaidEvents
