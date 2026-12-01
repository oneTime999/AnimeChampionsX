local Import = ...
local Remotes = Import("src/core/Remotes")
local CardScreen = Import("src/features/raids/CardScreen")
local Packs = Import("src/game/Packs")
local Log = Import("src/core/Log")

local Stage = {}

local FALLBACK_VOTE_INTERVAL = 3
local lastFallbackVote = -math.huge

function Stage.ReadyNext()
	Remotes.Fire("Raid_ReadyNextStage")
end

-- Votes for the highest-priority card. When the card screen is readable, only the best
-- card on screen is voted. Otherwise every card is voted from lowest to highest priority,
-- so the last valid vote is always the highest-priority card that was offered.
function Stage.VoteCards(priority)
	local idle = Packs.FindNearestEnemy() == nil
	local screenPick, screenOpen = CardScreen.Pick(priority, idle)
	if screenOpen then
		if screenPick then
			Remotes.Fire("Raid_VoteCard", screenPick)
		end
		return true
	end

	if os.clock() - lastFallbackVote >= FALLBACK_VOTE_INTERVAL then
		lastFallbackVote = os.clock()
		for i = #priority, 1, -1 do
			Remotes.Fire("Raid_VoteCard", priority[i])
		end
	end
	return false
end

function Stage.VoteRetry()
	Remotes.Fire("MatchResults_SetVote", "retry", 1)
end

function Stage.Run(raids)
	local cfg = raids.Config
	while raids:IsRunning() do
		if raids:IsValidPlace() then
			if cfg.AutoStage then Stage.ReadyNext() end
			if cfg.AutoCard then Stage.VoteCards(cfg.CardPriority) end
			task.wait(cfg.StageCycleInterval)
		else
			task.wait(1)
		end
	end
end

function Stage.RunRetry(raids)
	local cfg = raids.Config
	local lastVote = -math.huge
	while raids:IsRunning() do
		local allowed = raids.RetryAllowed and not raids.ChestPending and not raids.Busy
		if allowed and Packs.FindNearestEnemy() ~= nil then
			local defeatAt = raids.DefeatAt
			allowed = defeatAt ~= nil and os.clock() - defeatAt <= cfg.DefeatRetryWindow
		end
		if not allowed then
			lastVote = -math.huge
		elseif cfg.AutoRetry and raids:IsValidPlace() and (raids.RetryRequested or os.clock() - lastVote >= cfg.RetryInterval) then
			raids.RetryRequested = false
			lastVote = os.clock()
			raids.LastRetryVoteAt = lastVote
			Log.Add("Retry vote sent (state %s)", tostring(raids.MatchState))
			Stage.VoteRetry()
		end
		task.wait(0.25)
	end
end

return Stage
