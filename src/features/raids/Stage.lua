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

-- Retry votes while the match is over. First vote right away, then a few quick re-votes,
-- then one every RetrySlowDelay (covers the 15 raids/hour limit: the vote keeps being
-- sent until the cooldown ends and the replay goes through). Never votes while a new
-- match is running (HUD timer moving) or right after a rewards popup.
function Stage.RunRetry(raids)
	local cfg = raids.Config
	local votes = 0
	local voteAt = 0
	local voteTimer = nil
	local popupGeneration = RewardsPopup.Generation
	local popupAt = -math.huge
	local limitLogged = false

	while raids:IsRunning() do
		if RewardsPopup.Generation ~= popupGeneration then
			popupGeneration = RewardsPopup.Generation
			popupAt = os.clock()
		end

		local allowed = raids.RetryAllowed and not raids.ChestPending and not raids.Busy
		if allowed and Packs.FindNearestEnemy() ~= nil then
			allowed = raids.DefeatAt ~= nil
		end

		if not allowed then
			votes = 0
			limitLogged = false
		elseif cfg.AutoRetry and raids:IsValidPlace() then
			local now = os.clock()
			local timer = MatchUI.GetTimerSeconds()
			local delay = votes < cfg.RetryQuickVotes and cfg.RetryRevoteDelay or cfg.RetrySlowDelay
			local timerMoved = votes > 0 and timer ~= nil and voteTimer ~= nil and timer ~= voteTimer
			local recentPopup = now - popupAt < cfg.RetryPopupGrace

			if votes == 0 or (now - voteAt >= delay and not timerMoved and not recentPopup) then
				votes += 1
				voteAt = now
				voteTimer = timer
				raids.LastRetryVoteAt = now
				if votes > cfg.RetryQuickVotes and not limitLogged then
					limitLogged = true
					Log.Add("Replay not starting (raid limit?), retrying every %ds", cfg.RetrySlowDelay)
				end
				Log.Add("Retry vote #%d sent (timer %s)", votes, tostring(timer))
				Stage.VoteRetry()
			end
		end
		task.wait(0.25)
	end
end

return Stage
