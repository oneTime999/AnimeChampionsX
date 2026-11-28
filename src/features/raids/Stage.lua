local Import = ...
local Remotes = Import("src/core/Remotes")
local MatchUI = Import("src/game/MatchUI")
local CardWatcher = Import("src/features/raids/CardWatcher")

local Stage = {}

function Stage.ReadyNext()
	Remotes.Fire("Raid_ReadyNextStage")
end

function Stage.VoteCards(priority)
	local pick = CardWatcher.Pick(priority)
	if pick then
		Remotes.Fire("Raid_VoteCard", pick)
		return
	end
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
			if cfg.AutoRetry and MatchUI.IsResultsOpen() ~= false then Stage.VoteRetry() end
			task.wait(cfg.StageCycleInterval)
		else
			task.wait(1)
		end
	end
end

return Stage
