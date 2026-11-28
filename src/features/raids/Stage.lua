local Import = ...
local Remotes = Import("src/core/Remotes")

local Stage = {}

function Stage.ReadyNext()
	Remotes.Fire("Raid_ReadyNextStage")
end

function Stage.VoteCards(cards)
	for _, cardId in ipairs(cards) do
		Remotes.Fire("Raid_VoteCard", cardId)
	end
end

function Stage.VoteRetry()
	Remotes.Fire("MatchResults_SetVote", "retry", 1)
end

function Stage.Run(raids)
	local cfg = raids.Config
	while raids:IsRunning() do
		if not raids:IsValidPlace() then
			task.wait(1)
			continue
		end
		if cfg.AutoStage then Stage.ReadyNext() end
		if cfg.AutoCard then Stage.VoteCards(cfg.CardSelections) end
		if cfg.AutoRetry then Stage.VoteRetry() end
		task.wait(cfg.StageCycleInterval)
	end
end

return Stage
