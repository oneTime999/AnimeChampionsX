local Import = ...
local Remotes = Import("src/core/Remotes")
local CardScreen = Import("src/features/raids/CardScreen")
local Packs = Import("src/game/Packs")
local Log = Import("src/core/Log")
local MatchUI = Import("src/game/MatchUI")
local RewardsPopup = Import("src/game/RewardsPopup")

local Stage = {}

local FALLBACK_VOTE_INTERVAL = 3
local lastFallbackVote = -math.huge
local lastScreenPick = nil

function Stage.ReadyNext()
	Remotes.Fire("Raid_ReadyNextStage")
end

-- Votes for the highest-priority card. When the card screen is readable, only the best
-- card on screen is voted. Otherwise every card is voted from lowest to highest priority,
-- so the last valid vote is always the highest-priority card that was offered.
function Stage.VoteCards(priority)
	local screenPick, screenOpen = CardScreen.Pick(priority)
	if screenOpen then
		if screenPick ~= lastScreenPick then
			lastScreenPick = screenPick
			Log.Add("Card vote: %s", tostring(screenPick))
		end
		if screenPick then
			Remotes.Fire("Raid_VoteCard", screenPick)
		end
		return true
	end
	lastScreenPick = nil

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

-- Sends one retry vote per match end. A second vote is only sent if, after RetryRevoteDelay,
-- nothing has reacted to the first one (no rewards popup, HUD timer still frozen), so a vote
-- can never land in the next match and skip its chests.
function Stage.RunRetry(raids)
	local cfg = raids.Config
	local voted = false
	local voteAt = 0
	local voteTimer = nil
	local voteGeneration = 0

	while raids:IsRunning() do
		local allowed = raids.RetryAllowed and not raids.ChestPending and not raids.Busy
		if allowed and Packs.FindNearestEnemy() ~= nil then
			local defeatAt = raids.DefeatAt
			allowed = defeatAt ~= nil and os.clock() - defeatAt <= cfg.DefeatRetryWindow
		end

		if not allowed then
			voted = false
		elseif cfg.AutoRetry and raids:IsValidPlace() then
			local now = os.clock()
			local timer = MatchUI.GetTimerSeconds()
			local send = false

			if not voted then
				send = true
			elseif now - voteAt >= cfg.RetryRevoteDelay then
				local popupSeen = RewardsPopup.Generation ~= voteGeneration
				local timerMoved = timer ~= nil and voteTimer ~= nil and timer ~= voteTimer
				if not popupSeen and not timerMoved then
					send = true
				end
			end

			if send then
				voted = true
				voteAt = now
				voteTimer = timer
				voteGeneration = RewardsPopup.Generation
				raids.LastRetryVoteAt = now
				Log.Add("Retry vote sent (timer %s)", tostring(timer))
				Stage.VoteRetry()
			end
		end
		task.wait(0.25)
	end
end

return Stage
