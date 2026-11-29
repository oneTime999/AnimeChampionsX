local Import = ...
local Remotes = Import("src/core/Remotes")
local CardWatcher = Import("src/features/raids/CardWatcher")

local Stage = {}

local FALLBACK_VOTE_INTERVAL = 3
local lastFallbackVote = -math.huge

function Stage.ReadyNext()
	Remotes.Fire("Raid_ReadyNextStage")
end

function Stage.VoteCards(priority)
	local pick = CardWatcher.Pick(priority)
	if pick then
		Remotes.Fire("Raid_VoteCard", pick)
		return
	end
	if os.clock() - lastFallbackVote < FALLBACK_VOTE_INTERVAL then
		return
	end
	lastFallbackVote = os.clock()
	for i = #priority, 1, -1 do
		Remotes.Fire("Raid_VoteCard", priority[i])
	end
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
		if cfg.AutoRetry and raids:IsValidPlace() and (raids.RetryRequested or os.clock() - lastVote >= cfg.RetryInterval) then
			raids.RetryRequested = false
			lastVote = os.clock()
			Stage.VoteRetry()
		end
		task.wait(0.25)
	end
end

return Stage
