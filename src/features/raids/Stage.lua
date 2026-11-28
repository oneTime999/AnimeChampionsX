local Import = ...
local Remotes = Import("src/core/Remotes")
local MatchUI = Import("src/game/MatchUI")

local Stage = {}

function Stage.ReadyNext()
	Remotes.Fire("Raid_ReadyNextStage")
end

function Stage.VoteCards(priority)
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
			local resultsOpen = MatchUI.IsResultsOpen()
			if resultsOpen then
				if cfg.AutoRetry then Stage.VoteRetry() end
			else
				if cfg.AutoStage then Stage.ReadyNext() end
				if cfg.AutoCard then Stage.VoteCards(cfg.CardPriority) end
				if cfg.AutoRetry and resultsOpen == nil then Stage.VoteRetry() end
			end
			task.wait(cfg.StageCycleInterval)
		else
			task.wait(1)
		end
	end
end

return Stage
