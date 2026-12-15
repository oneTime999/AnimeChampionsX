local Import = ...
local Services = Import("src/core/Services")
local Remotes = Import("src/core/Remotes")
local Allowance = Import("src/game/Allowance")
local Packs = Import("src/game/Packs")
local MatchUI = Import("src/game/MatchUI")
local RaidEvents = Import("src/game/RaidEvents")
local Chest = Import("src/features/raids/Chest")
local Team = Import("src/features/raids/Team")
local Log = Import("src/core/Log")

-- Raid end flow, driven by the server events (RaidEvents):
--   fighting -> ending : the run ends (victory: chests to open)
--   ending   -> retry  : normal chest opened, then the rare one if a key is owned
--   retry    -> fighting: replay voted and a new run started
local Flow = {}

local NORMAL_ATTEMPTS = 3
local NORMAL_TRIES = 2
local RARE_ATTEMPTS = 2
local POPUP_CLOSE_TIMEOUT = 10
local DEFEAT_UI_GRACE = 20
local SCAN_INTERVAL = 1

-- Seconds until the raid limit refills, or nil when it is not reached
function Flow.LimitWait()
	local used, limit, refill = Allowance.Get(Allowance.MapOf(RaidEvents.ActivityId))
	if used and used >= limit then
		return math.max(0, refill)
	end
	return nil
end

function Flow.IsRaidActive(raids)
	if not raids:IsValidPlace() or MatchUI.IsTower() then
		return false
	end
	return RaidEvents.IsRaid() ~= false
end

function Flow.Run(raids)
	local cfg = raids:ActiveConfig()
	local state = "fighting"
	local stateSince = os.clock()
	local handledEndAt = -math.huge
	local handled = {}
	local run = nil
	local lastScan = -math.huge
	local enemies = true

	local function isRunning()
		return raids:IsRunning()
	end

	local function setState(newState, reason)
		Log.Add("Raid state %s -> %s (%s)", state, newState, reason)
		state = newState
		stateSince = os.clock()
		raids.MatchState = newState
		raids.StateSince = stateSince
		raids.ChestPending = newState == "ending"
	end

	local function beginEnd(outcome, reason)
		handledEndAt = RaidEvents.EndedAt
		run = {
			Outcome = outcome,
			At = os.clock(),
			Votes = 0,
			VoteAt = -math.huge,
			NormalTries = 0,
			ChestOpened = false,
			ChestAt = nil,
			Cleared = false,
			RefusedLogged = false,
			LimitLogged = false,
		}
		if outcome == "VICTORY" and (cfg.AutoChest or cfg.AutoBigChest) then
			setState("ending", reason)
		else
			setState("retry", reason)
		end
	end

	local function collect(chest, attempts)
		raids.Busy = true
		if cfg.TeamSwap and not run.DropTeamTried then
			run.DropTeamTried = true
			Team.Switch(cfg.DropTeam, "drop team for the chests")
		end
		local ok, opened = pcall(Chest.Open, chest, raids, attempts)
		opened = ok and opened
		if opened then
			Chest.EnsureDismissed(chest, POPUP_CLOSE_TIMEOUT, isRunning)
			run.ChestOpened = true
			run.ChestAt = os.clock()
		end
		raids.Busy = false
		return opened
	end

	-- whether to keep waiting for a chest that has not appeared yet
	local function waitingForChests(now)
		if RaidEvents.ChestWaiting == false and now - run.At > 2 then
			return false
		end
		if cfg.AutoChest and not run.NormalDone then
			return now - run.At < cfg.ChestAppearWait
		end
		if cfg.AutoBigChest and not run.RareDone then
			-- waited for even without a key: it can be the daily free chest (Chest.CanOpen decides)
			local since = run.NormalDoneAt or run.At
			local wait = cfg.AutoChest and cfg.RareChestWait or cfg.ChestAppearWait
			return now - since < wait
		end
		return false
	end

	local function retryReadyAt()
		local readyAt
		if run.Outcome == "DEFEAT" then
			readyAt = run.At + cfg.DefeatRetryDelay
		elseif run.ChestOpened then
			readyAt = run.ChestAt + cfg.RetryAfterChestDelay
		else
			readyAt = run.At + cfg.RetryDelay
		end
		readyAt = math.max(readyAt, RaidEvents.LastDropAt + cfg.DropClaimWait)
		if run.Votes > 0 then
			local delay = run.Votes < cfg.RetryQuickVotes and cfg.RetryRevoteDelay or cfg.RetrySlowDelay
			if RaidEvents.RefusedAt > run.VoteAt then
				delay = cfg.RetrySlowDelay
				if not run.RefusedLogged then
					run.RefusedLogged = true
					Log.Add("Replay refused (raid limit?), voting again every %ds", cfg.RetrySlowDelay)
				end
			elseif RaidEvents.TransitionAt > run.VoteAt then
				delay = math.max(delay, cfg.RetryRevoteDelay)
			end
			readyAt = math.max(readyAt, run.VoteAt + delay)

			-- replay refused or not starting and the hourly limit is used up: wait for the next hour
			if RaidEvents.RefusedAt > run.VoteAt or run.Votes >= cfg.RetryQuickVotes then
				local wait = Flow.LimitWait()
				if wait then
					if not run.LimitLogged then
						run.LimitLogged = true
						Log.Add("Raid limit reached, next replay in %ds", math.floor(wait))
					end
					readyAt = math.max(readyAt, os.clock() + wait + 3)
				end
			end
		end
		return readyAt
	end

	raids.MatchState = state
	raids.StateSince = stateSince

	while raids:IsRunning() do
		cfg = raids:ActiveConfig()
		if not Flow.IsRaidActive(raids) then
			if state ~= "fighting" then
				setState("fighting", "not in a raid")
			end
			raids.ChestPending = false
			task.wait(1)
			continue
		end

		local now = os.clock()
		local scan = now - lastScan >= SCAN_INTERVAL
		if scan then
			lastScan = now
			enemies = Packs.FindNearestEnemy() ~= nil
		end

		if state ~= "fighting" and not RaidEvents.Outcome and RaidEvents.EndedAt < run.At and RaidEvents.RunStartedAt <= run.At then
			setState("fighting", "run is still ongoing")
		elseif state ~= "fighting" and RaidEvents.RunStartedAt > run.At then
			setState("fighting", "new run")
		elseif state == "retry" and run.Votes > 0 and RaidEvents.TransitionAt > run.VoteAt and now - RaidEvents.TransitionAt > 5 then
			setState("fighting", "replay started")
		end

		if state == "fighting" then
			-- the run restarted before the retry step: the drop team must not stay equipped
			if run and run.DropTeamTried and not run.AttackTeamTried then
				run.AttackTeamTried = true
				Team.Switch(cfg.AttackTeam, "attack team")
			end
			if RaidEvents.Outcome and RaidEvents.EndedAt > handledEndAt then
				beginEnd(RaidEvents.Outcome, "run ended: " .. RaidEvents.Outcome)
			elseif scan and now - stateSince > DEFEAT_UI_GRACE and now - RaidEvents.SnapshotAt > 15 then
				-- fallbacks for when the server events were missed
				local normal = cfg.AutoChest and Chest.FindNew(cfg, handled)
				if normal and not enemies then
					RaidEvents.MarkEnded("VICTORY", "chest appeared", true)
				elseif MatchUI.IsDefeatShown() and now - RaidEvents.RunStartedAt > DEFEAT_UI_GRACE then
					RaidEvents.MarkEnded("DEFEAT", "loss banner", true)
				end
			end

		elseif state == "ending" then
			local normal, rare = Chest.FindNew(cfg, handled)
			if cfg.AutoChest and not run.NormalDone and normal then
				run.NormalTries += 1
				local opened = collect(normal, NORMAL_ATTEMPTS)
				if opened or run.NormalTries >= NORMAL_TRIES then
					handled[Chest.Key(normal)] = true
					run.NormalDone = true
					run.NormalDoneAt = os.clock()
				end
			elseif cfg.AutoBigChest and not run.RareDone and rare
				and (not cfg.AutoChest or run.NormalDone or now - run.At >= cfg.ChestAppearWait) then
				run.RareDone = true
				handled[Chest.Key(rare)] = true
				if Chest.CanOpen(cfg, rare) then
					collect(rare, RARE_ATTEMPTS)
				end
			elseif not waitingForChests(now) then
				if normal then
					handled[Chest.Key(normal)] = true
				end
				if rare then
					handled[Chest.Key(rare)] = true
				end
				setState("retry", run.ChestOpened and "chests opened" or "no chest to open")
			end

		elseif state == "retry" then
			-- back to the attack team as soon as the chests are done (before any replay or leaving)
			if (cfg.TeamSwap or run.DropTeamTried) and not run.AttackTeamTried then
				run.AttackTeamTried = true
				Team.Switch(cfg.AttackTeam, "attack team")
			end
			if scan then
				if not enemies then
					run.Cleared = true
				elseif run.Cleared and now - run.At > 10 then
					setState("fighting", "enemies came back")
				end
			end
			if state == "retry" and cfg.AutoRetry and now >= retryReadyAt() then
				run.Votes += 1
				run.VoteAt = now
				raids.LastRetryVoteAt = now
				Log.Add("Retry vote #%d", run.Votes)
				Remotes.Fire("MatchResults_SetVote", "retry", 1)
			end
		end

		task.wait(0.25)
	end

	raids.ChestPending = false
	raids.Busy = false
end

return Flow
