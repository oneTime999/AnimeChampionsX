local Import = ...
local Remotes = Import("src/core/Remotes")
local CardScreen = Import("src/features/raids/CardScreen")
local Flow = Import("src/features/raids/Flow")
local Packs = Import("src/game/Packs")
local MatchUI = Import("src/game/MatchUI")
local RaidEvents = Import("src/game/RaidEvents")
local Log = Import("src/core/Log")

-- Between stages the game opens the card vote (RaidIntermission). The game's own order is
--   Raid_VoteCard(card) -> Raid_ReadyNextStage() -> TeleportTransition_Begin (next stage)
-- and in a solo run the stage changes as soon as Ready arrives, so Ready is only sent
-- after the card vote (and after the last gold drops were claimed).
local Stage = {}

local IDLE_RETRY = 10
local INTERMISSION_TIMEOUT = 30

function Stage.VoteCard(card)
	Log.Add("Card vote: %s", tostring(card))
	Remotes.Fire("Raid_VoteCard", card)
end

function Stage.ReadyNext()
	Log.Add("Ready for next stage")
	Remotes.Fire("Raid_ReadyNextStage")
end

-- Used only when the card screen cannot be read: votes every card from lowest to highest
-- priority, so the last valid vote is the best card that was offered
local function voteAll(priority)
	for i = #priority, 1, -1 do
		Remotes.Fire("Raid_VoteCard", priority[i])
	end
end

local function isOngoingStage()
	if RaidEvents.Outcome or RaidEvents.Status ~= "ongoing" then
		return false
	end
	local label = MatchUI.GetStageLabel()
	return label == nil or string.find(string.lower(label), "boss", 1, true) == nil
end

function Stage.Run(raids)
	local cfg = raids:ActiveConfig()
	local screen = nil
	local idleSince = nil
	local lastIdleAction = -math.huge
	local lastScan = -math.huge

	while raids:IsRunning() do
		cfg = raids:ActiveConfig()
		local now = os.clock()
		local active = Flow.IsRaidActive(raids)
		local offered = active and CardScreen.GetOffered() or nil

		-- the intermission lasts until the stage changes, even if the cards hide after the vote
		if screen and (
			not active
			or RaidEvents.Outcome
			or RaidEvents.TransitionAt > screen.OpenedAt
			or MatchUI.GetStageLabel() ~= screen.Label
			or now - screen.SeenAt > INTERMISSION_TIMEOUT
			or (not offered and Packs.FindNearestEnemy() ~= nil)
		) then
			screen = nil
		end

		if offered then
			idleSince = nil
			if not screen then
				screen = { OpenedAt = now, SeenAt = now, Label = MatchUI.GetStageLabel(), VotedAt = nil, VoteAt = -math.huge, ReadyAt = -math.huge }
				Log.Add("Card screen open: %s", table.concat(offered, ", "))
			end
			screen.SeenAt = now
			if cfg.AutoCard and now - screen.VoteAt >= cfg.ReadyRetryDelay then
				Stage.VoteCard(CardScreen.Choose(offered, cfg.CardPriority))
				screen.VotedAt = now
				screen.VoteAt = now
				screen.ReadyAt = -math.huge
			end
		end

		if screen then
			local canReady = cfg.AutoStage
				and now - screen.ReadyAt >= cfg.ReadyRetryDelay
				and (screen.VotedAt ~= nil or now - screen.OpenedAt >= cfg.ManualCardTime)
				and now - (screen.VotedAt or screen.OpenedAt) >= cfg.ReadyDelay
				and now - RaidEvents.LastDropAt >= cfg.DropClaimWait
			if canReady then
				screen.ReadyAt = now
				Stage.ReadyNext()
			end
		elseif (cfg.AutoCard or cfg.AutoStage) and now - lastScan >= 1 then
			-- Fallback when the card screen cannot be read: the stage is over (no enemies for
			-- a while, not the boss), so vote and ready blindly every few seconds
			lastScan = now
			local idle = active and isOngoingStage() and Packs.FindNearestEnemy() == nil
			if not idle then
				idleSince = nil
			else
				idleSince = idleSince or now
				local quietFor = now - math.max(idleSince, RaidEvents.TransitionAt, RaidEvents.RunStartedAt)
				if quietFor >= cfg.StageIdleFallback and now - lastIdleAction >= IDLE_RETRY then
					lastIdleAction = now
					Log.Add("No card screen and no enemies, using the stage fallback")
					if cfg.AutoCard then
						voteAll(cfg.CardPriority)
					end
					if cfg.AutoStage then
						task.wait(cfg.ReadyDelay)
						Stage.ReadyNext()
					end
				end
			end
		end

		task.wait(0.25)
	end
end

return Stage
