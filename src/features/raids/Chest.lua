local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Input = Import("src/core/Input")
local Prompts = Import("src/game/Prompts")
local RewardsPopup = Import("src/game/RewardsPopup")
local Packs = Import("src/game/Packs")
local Inventory = Import("src/game/Inventory")
local MatchUI = Import("src/game/MatchUI")

local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local NORMAL_ATTEMPTS = 5
local NORMAL_MAX_CALLS = 2
local POPUP_CLOSE_TIMEOUT = 10

local function getPrimary()
	local maps = Services.Workspace:FindFirstChild("Maps")
	return maps and maps:FindFirstChild("primary")
end

-- Returns the chest model, its RootPart and its prompt (prompt may be disabled)
function Chest.Get(name)
	local primary = getPrimary()
	local chest = primary and primary:FindFirstChild(name)
	if not chest then
		return nil
	end
	local root = chest:FindFirstChild("RootPart") or chest:FindFirstChildWhichIsA("BasePart", true)
	local prompt = chest:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not root or not prompt then
		return nil
	end
	return { Model = chest, Root = root, Prompt = prompt }
end

-- number of keys, or nil when the inventory could not be read
function Chest.RaidKeys(cfg)
	local ok, items, status = pcall(Inventory.GetItems)
	if not ok or status ~= "ok" then
		return nil
	end
	for _, id in ipairs(cfg.RaidKeyIds) do
		local count = Inventory.Find(items, id)
		if count then
			return count
		end
	end
	return Inventory.FindContaining(items, "key") or 0
end

local function hasRaidKey(cfg)
	local keys = Chest.RaidKeys(cfg)
	return keys == nil or keys > 0
end

-- Teleports to the chest first, waits for its prompt to be usable, then interacts
function Chest.Collect(chest, raids, attempts)
	local cfg = raids.Config
	local root, prompt, model = chest.Root, chest.Prompt, chest.Model
	local startGeneration = RewardsPopup.Generation
	local wasEnabled = prompt.Enabled

	local function isDone()
		if prompt.Enabled then
			wasEnabled = true
		end
		return RewardsPopup.Generation > startGeneration
			or not model:IsDescendantOf(Services.Workspace)
			or (wasEnabled and not prompt.Enabled)
	end

	for _ = 1, attempts do
		if not raids:IsRunning() or isDone() then
			break
		end

		Character.TeleportTo(root.Position, CHEST_OFFSET)
		local settle = os.clock() + 2
		while Character.DistanceTo(root.Position) > 10 and os.clock() < settle do
			task.wait(0.1)
		end

		local enableDeadline = os.clock() + cfg.PromptEnableWait
		while not prompt.Enabled and os.clock() < enableDeadline and not isDone() do
			task.wait(0.1)
		end
		task.wait(0.3)

		Prompts.Fire(prompt, isDone)

		local deadline = os.clock() + 3
		while not isDone() and os.clock() < deadline do
			task.wait(0.2)
		end
	end
	return isDone()
end

local function runDismiss(raids)
	local cfg = raids.Config
	local openSince, lastClick, clicks = nil, 0, 0
	local lastGeneration = RewardsPopup.Generation

	while raids:IsRunning() do
		if RewardsPopup.Generation ~= lastGeneration then
			lastGeneration = RewardsPopup.Generation
			openSince, lastClick, clicks = nil, 0, 0
		end

		if (cfg.AutoChest or cfg.AutoBigChest) and raids:IsValidPlace() and RewardsPopup.IsOpen() then
			local now = os.clock()
			openSince = openSince or now
			if now - openSince >= cfg.DismissDelay and now - lastClick >= cfg.DismissRetry and clicks < cfg.DismissMaxClicks then
				clicks += 1
				lastClick = now
				Input.Click(Input.ScreenPoint(cfg.DismissClick.X, cfg.DismissClick.Y))
			end
		else
			openSince, lastClick, clicks = nil, 0, 0
		end
		task.wait(0.2)
	end
end

-- Match flow: fighting -> ending (chests) -> retry -> fighting
function Chest.Run(raids)
	local cfg = raids.Config
	local state = "fighting"
	local endAt = 0
	local noEnemySince = nil
	local sawEnemies = false
	local run = {}
	local retryTimer = nil
	local retryLabel = nil
	local retryEnteredAt = 0
	local retryTarget = nil
	local targetGoneAt = nil
	local enemiesClearedInRetry = false
	local normalClearedSinceRetry = false
	local fightStartedAt = os.clock()
	local resultsOpenSince = nil
	local outcome = nil

	local function isRunning()
		return raids:IsRunning()
	end

	local function setState(newState)
		state = newState
		raids.StateSince = os.clock()
		raids.MatchState = newState
		raids.ChestPending = newState == "ending"
		raids.RetryAllowed = false
	end

	local function startEnding()
		setState("ending")
		endAt = os.clock()
		run = { NormalCalls = 0, NormalDone = false, RareDone = false }
	end

	local function collect(chest, attempts)
		raids.Busy = true
		local ok, done = pcall(Chest.Collect, chest, raids, attempts)
		RewardsPopup.WaitClosed(POPUP_CLOSE_TIMEOUT, isRunning)
		raids.Busy = false
		return ok and done
	end

	pcall(RewardsPopup.Init, raids.App)
	task.spawn(function()
		pcall(MatchUI.Watch, raids.App)
	end)
	task.spawn(runDismiss, raids)
	setState("fighting")

	while raids:IsRunning() do
		if not raids:IsValidPlace() then
			task.wait(1)
			continue
		end

		local now = os.clock()
		local enemies = Packs.FindNearestEnemy() ~= nil
		local normal = Chest.Get(cfg.NormalChestName)
		local rare = Chest.Get(cfg.RareChestName)
		local normalAvailable = normal ~= nil and normal.Prompt.Enabled
		local rareAvailable = rare ~= nil and rare.Prompt.Enabled
		local timer = MatchUI.GetTimerSeconds()

		if state == "fighting" then
			if enemies then
				sawEnemies = true
				noEnemySince = nil
			else
				noEnemySince = noEnemySince or now
			end

			if MatchUI.IsResultsOpen() == true then
				resultsOpenSince = resultsOpenSince or now
			else
				resultsOpenSince = nil
			end

			local inGrace = now - fightStartedAt < cfg.FightGrace
			local lastEnd = MatchUI.LastEnd
			local signaled = not inGrace and lastEnd ~= nil and lastEnd.At > fightStartedAt + cfg.FightGrace
			local timedOut = sawEnemies and noEnemySince ~= nil and now - noEnemySince >= cfg.EndFallbackTime
			local resultsShown = not inGrace and (MatchUI.HasOutcomeBanner() or (resultsOpenSince ~= nil and now - resultsOpenSince >= 1))
			local timeUp = not inGrace and timer == 0 and sawEnemies
			local chestReady = normalAvailable and not enemies

			if chestReady or signaled or resultsShown or timedOut or timeUp then
				outcome = (signaled and lastEnd.Outcome) or (MatchUI.IsDefeatShown() and "DEFEAT") or nil
				startEnding()
			end

		elseif state == "ending" then
			if not outcome and MatchUI.IsDefeatShown() then
				outcome = "DEFEAT"
			end
			local defeated = outcome == "DEFEAT"
			if defeated then
				raids.DefeatAt = now
			end
			local needNormal = cfg.AutoChest and not run.NormalDone and not defeated

			if needNormal and normal and (normalAvailable or run.NormalCalls == 0) then
				run.NormalCalls += 1
				local done = collect(normal, NORMAL_ATTEMPTS)
				if done or run.NormalCalls >= NORMAL_MAX_CALLS then
					run.NormalDone = true
				end
			elseif needNormal and now - endAt < cfg.ChestAppearWait then
				-- waiting for the normal chest to spawn
			elseif not defeated and cfg.AutoBigChest and not run.RareDone and rareAvailable and hasRaidKey(cfg) then
				run.RareDone = true
				collect(rare, 1)
			else
				sawEnemies = false
				noEnemySince = nil
				retryTimer = timer
				retryLabel = MatchUI.GetStageLabel()
				retryEnteredAt = now
				retryTarget = (run.RareDone and "rare") or (run.NormalCalls > 0 and "normal") or nil
				targetGoneAt = nil
				enemiesClearedInRetry = not enemies
				normalClearedSinceRetry = not normalAvailable
				setState("retry")
			end

		elseif state == "retry" then
			local targetAvailable = (retryTarget == "rare" and rareAvailable) or (retryTarget == "normal" and normalAvailable)
			if retryTarget and targetAvailable then
				targetGoneAt = nil
			elseif retryTarget and not targetGoneAt then
				targetGoneAt = now
			end
			if not retryTarget then
				raids.RetryAllowed = true
			elseif targetGoneAt then
				raids.RetryAllowed = now - targetGoneAt >= cfg.RetryAfterChestDelay
			else
				raids.RetryAllowed = now - retryEnteredAt >= cfg.ChestGoneTimeout
			end
			if not normalAvailable then
				normalClearedSinceRetry = true
			end
			if not enemies then
				enemiesClearedInRetry = true
			end

			local label = MatchUI.GetStageLabel()
			local timerReset = timer ~= nil and retryTimer ~= nil and timer > retryTimer + 5
			local labelChanged = label ~= nil and retryLabel ~= nil and label ~= retryLabel
			local enemiesReturned = enemies and enemiesClearedInRetry and not normalAvailable
			local stuck = now - retryEnteredAt >= cfg.RetryStateTimeout

			if timerReset or labelChanged or enemiesReturned or stuck then
				sawEnemies = enemies
				fightStartedAt = now
				resultsOpenSince = nil
				outcome = nil
				raids.DefeatAt = nil
				setState("fighting")
			elseif normalAvailable and normalClearedSinceRetry then
				startEnding()
			end
			if timer then
				retryTimer = math.min(retryTimer or timer, timer)
			end
			retryLabel = retryLabel or label
		end

		task.wait(0.3)
	end

	raids.ChestPending = false
	raids.RetryAllowed = false
	raids.Busy = false
end

function Chest.Describe(cfg, raids)
	local lines = {}
	if raids then
		local enemies = Packs.FindNearestEnemy() ~= nil
		table.insert(lines, string.format("State: %s (%ds)", tostring(raids.MatchState), math.floor(os.clock() - (raids.StateSince or os.clock()))))
		table.insert(lines, "Enemies alive: " .. tostring(enemies))
		table.insert(lines, "Retry allowed: " .. tostring(raids.RetryAllowed))
		table.insert(lines, "Stage: " .. tostring(MatchUI.GetStageLabel()) .. " | Timer: " .. tostring(MatchUI.GetTimerSeconds()))
	end
	for _, name in ipairs({ cfg.NormalChestName, cfg.RareChestName }) do
		local chest = Chest.Get(name)
		local state = not chest and "not spawned" or (chest.Prompt.Enabled and "enabled" or "disabled")
		table.insert(lines, name .. ": " .. state)
	end
	local keys = Chest.RaidKeys(cfg)
	table.insert(lines, "Raid Keys: " .. (keys == nil and "inventory not loaded" or tostring(keys)))
	return table.concat(lines, "\n")
end

return Chest
