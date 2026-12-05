local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Input = Import("src/core/Input")
local Prompts = Import("src/game/Prompts")
local RewardsPopup = Import("src/game/RewardsPopup")
local Packs = Import("src/game/Packs")
local Inventory = Import("src/game/Inventory")
local MatchUI = Import("src/game/MatchUI")
local Log = Import("src/core/Log")

local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local NORMAL_ATTEMPTS = 5
local NORMAL_MAX_CALLS = 2
local POPUP_CLOSE_TIMEOUT = 10

local function getPrimary()
	local maps = Services.Workspace:FindFirstChild("Maps")
	return maps and maps:FindFirstChild("primary")
end

local function isVisible(model, root)
	local hasOtherParts = false
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part ~= root then
			hasOtherParts = true
			if part.Transparency < 0.95 then
				return true
			end
		end
	end
	return not hasOtherParts
end

-- A chest counts as present only when it is in the map, visible and its prompt is enabled
function Chest.IsPresent(chest)
	return chest ~= nil
		and chest.Model:IsDescendantOf(Services.Workspace)
		and chest.Prompt.Enabled
		and chest.Root.Position.Y > -200
		and isVisible(chest.Model, chest.Root)
end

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
	return { Model = chest, Root = root, Prompt = prompt, Name = name }
end

function Chest.Signature(chest)
	if not chest then
		return "missing"
	end
	local attributes = {}
	for key, value in pairs(chest.Model:GetAttributes()) do
		table.insert(attributes, key .. "=" .. tostring(value))
	end
	table.sort(attributes)
	return string.format(
		"enabled=%s visible=%s y=%.0f attrs={%s}",
		tostring(chest.Prompt.Enabled),
		tostring(isVisible(chest.Model, chest.Root)),
		chest.Root.Position.Y,
		table.concat(attributes, ",")
	)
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

function Chest.Id(chest)
	if not chest then
		return nil
	end
	local id = chest.Model:GetAttribute("ChestId")
	return id ~= nil and tostring(id) or chest.Model:GetDebugId()
end

-- true when the player can open a locked chest (free for this user, or owns its key item)
local function canOpen(cfg, chest)
	local model = chest.Model
	local keyId = model:GetAttribute("LockKeyItemId")
	if keyId == nil or keyId == "" then
		return true
	end
	local freeIds = tostring(model:GetAttribute("LockFreeUserIds") or "")
	if string.find(freeIds, tostring(Services.LocalPlayer.UserId), 1, true) then
		return true
	end
	local ok, items, status = pcall(Inventory.GetItems)
	if not ok or status ~= "ok" then
		return true
	end
	local count = Inventory.Find(items, tostring(keyId))
	if count == nil then
		count = Chest.RaidKeys(cfg) or 0
	end
	Log.Add("Rare chest needs %s, player has %s", tostring(keyId), tostring(count))
	return count > 0
end

-- Teleports to the chest first, waits for its prompt to be usable, then interacts
function Chest.Collect(chest, raids, attempts)
	local cfg = raids.Config
	local root, prompt, model = chest.Root, chest.Prompt, chest.Model
	local startGeneration = RewardsPopup.Generation
	local wasPresent = Chest.IsPresent(chest)

	local function isDone()
		local present = Chest.IsPresent(chest)
		if present then
			wasPresent = true
		end
		return RewardsPopup.Generation > startGeneration
			or not model:IsDescendantOf(Services.Workspace)
			or (wasPresent and not present)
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

		Log.Add("Interacting with %s", chest.Name)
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

		local wanted = MatchUI.IsTower() and cfg.AutoTowerClaim or (cfg.AutoChest or cfg.AutoBigChest)
		if wanted and raids:IsValidPlace() and RewardsPopup.IsOpen() then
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

-- Match flow:
--   fighting -> ending : the normal chest appears (victory) or a defeat is confirmed
--   ending   -> retry  : normal chest collected, then the rare chest if a Raid Key is owned
--   retry    -> fighting: a new match starts (enemies come back or the HUD timer resets)
-- Retry is only allowed in the retry state, 10s after the last chest disappears.
function Chest.Run(raids)
	local cfg = raids.Config
	local state = "fighting"
	local fightStartedAt = os.clock()
	local sawEnemies = false
	local noEnemySince = nil
	local handled = {}
	local outcome = nil
	local run = {}
	local retryEnteredAt = 0
	local retryTarget = nil
	local targetGoneAt = nil
	local retryTimer = nil
	local enemiesClearedInRetry = false
	local lastEnemies = nil
	local signatures = {}

	local function isRunning()
		return raids:IsRunning()
	end

	local function setState(newState, reason)
		Log.Add("State %s -> %s (%s)", state, newState, reason)
		state = newState
		raids.StateSince = os.clock()
		raids.MatchState = newState
		raids.ChestPending = newState == "ending"
		raids.RetryAllowed = false
	end

	local function startEnding(result, reason)
		outcome = result
		run = { NormalCalls = 0, NormalDone = false, RareDone = false }
		setState("ending", reason)
		if result == "DEFEAT" then
			raids.DefeatAt = os.clock()
		end
	end

	local function enterRetry(target, enemies, timer)
		retryEnteredAt = os.clock()
		retryTarget = target
		targetGoneAt = nil
		retryTimer = timer
		enemiesClearedInRetry = not enemies
		setState("retry", "chests done, waiting on " .. tostring(target))
	end

	local function startFighting(reason, enemies)
		fightStartedAt = os.clock()
		sawEnemies = enemies
		noEnemySince = nil
		outcome = nil
		raids.DefeatAt = nil
		setState("fighting", reason)
	end

	local function collect(chest, attempts)
		raids.Busy = true
		local ok, done = pcall(Chest.Collect, chest, raids, attempts)
		RewardsPopup.WaitClosed(POPUP_CLOSE_TIMEOUT, isRunning)
		raids.Busy = false
		Log.Add("%s collect finished: ok=%s done=%s", chest.Name, tostring(ok), tostring(done))
		return ok and done
	end

	pcall(RewardsPopup.Init, raids.App)
	task.spawn(function()
		pcall(MatchUI.Watch, raids.App)
	end)
	task.spawn(runDismiss, raids)
	setState("fighting", "start")

	while raids:IsRunning() do
		if not raids:IsValidPlace() or MatchUI.IsTower() then
			if state ~= "fighting" then
				startFighting("tower mode", false)
			end
			raids.ChestPending = false
			raids.RetryAllowed = false
			task.wait(1)
			continue
		end

		local now = os.clock()
		local enemies = Packs.FindNearestEnemy() ~= nil
		local normal = Chest.Get(cfg.NormalChestName)
		local rare = Chest.Get(cfg.RareChestName)
		local normalPresent = Chest.IsPresent(normal)
		local rarePresent = Chest.IsPresent(rare)
		local normalId = Chest.Id(normal)
		local rareId = Chest.Id(rare)
		local normalNew = normalPresent and not handled[normalId]
		local rareNew = rarePresent and not handled[rareId]
		local timer = MatchUI.GetTimerSeconds()

		if enemies ~= lastEnemies then
			lastEnemies = enemies
			Log.Add("Enemies alive: %s (timer %s, stage %s)", tostring(enemies), tostring(timer), tostring(MatchUI.GetStageLabel()))
		end
		for name, chest in pairs({ normal = normal, rare = rare }) do
			local signature = Chest.Signature(chest)
			if signatures[name] ~= signature then
				signatures[name] = signature
				Log.Add("Chest %s: %s", name, signature)
			end
		end

		if state == "fighting" then
			if enemies then
				sawEnemies = true
				noEnemySince = nil
			else
				noEnemySince = noEnemySince or now
			end

			local inGrace = now - fightStartedAt < cfg.FightGrace
			local lastEnd = MatchUI.LastEnd
			local freshSignal = not inGrace and lastEnd ~= nil and lastEnd.At > fightStartedAt + cfg.FightGrace

			if not inGrace and (MatchUI.IsDefeatShown() or (freshSignal and lastEnd.Outcome == "DEFEAT") or (timer == 0 and sawEnemies)) then
				startEnding("DEFEAT", "defeat detected")
			elseif normalNew and not enemies then
				startEnding("VICTORY", "new normal chest " .. tostring(normalId))
			elseif freshSignal and lastEnd.Outcome ~= "DEFEAT" and not enemies then
				startEnding("VICTORY", "victory signal")
			elseif sawEnemies and noEnemySince and now - noEnemySince >= cfg.EndFallbackTime then
				startEnding("VICTORY", "no enemies for a long time")
			end

		elseif state == "ending" then
			if outcome == "DEFEAT" then
				enterRetry(nil, enemies, timer)
			elseif cfg.AutoChest and not run.NormalDone and normalNew then
				run.NormalCalls += 1
				run.NormalId = normalId
				local done = collect(normal, NORMAL_ATTEMPTS)
				if done or run.NormalCalls >= NORMAL_MAX_CALLS then
					run.NormalDone = true
					handled[normalId] = true
				end
			elseif cfg.AutoChest and not run.NormalDone and run.NormalCalls == 0 and now - raids.StateSince < cfg.ChestAppearWait then
				-- the end was detected by a signal: give the normal chest a moment to appear
			elseif cfg.AutoBigChest and not run.RareDone and rareNew and canOpen(cfg, rare) then
				run.RareDone = true
				run.RareId = rareId
				handled[rareId] = true
				collect(rare, 1)
			else
				if normalPresent then
					handled[normalId] = true
				end
				if rarePresent then
					handled[rareId] = true
				end
				local target = (run.RareDone and "rare") or (run.NormalCalls > 0 and "normal") or nil
				enterRetry(target, enemies, timer)
			end

		elseif state == "retry" then
			local targetPresent = (retryTarget == "rare" and rarePresent and rareId == run.RareId)
				or (retryTarget == "normal" and normalPresent and normalId == run.NormalId)
			if retryTarget and targetPresent then
				targetGoneAt = nil
			elseif retryTarget and not targetGoneAt then
				targetGoneAt = now
				Log.Add("%s chest gone, retry in %ds", retryTarget, cfg.RetryAfterChestDelay)
			end

			local allowed
			if not retryTarget then
				allowed = true
			elseif targetGoneAt then
				allowed = now - targetGoneAt >= cfg.RetryAfterChestDelay
			else
				allowed = now - retryEnteredAt >= cfg.ChestGoneTimeout
			end
			if allowed ~= raids.RetryAllowed then
				Log.Add("Retry allowed: %s", tostring(allowed))
			end
			raids.RetryAllowed = allowed

			if not enemies then
				enemiesClearedInRetry = true
			end

			local timerReset = timer ~= nil and retryTimer ~= nil and timer > retryTimer + 5
			if enemies and enemiesClearedInRetry then
				startFighting("enemies came back", enemies)
			elseif timerReset then
				startFighting("HUD timer reset", enemies)
			elseif now - retryEnteredAt >= cfg.RetryStateTimeout and enemies and not raids.DefeatAt then
				startFighting("retry state timeout", enemies)
			elseif normalNew and not enemies then
				startEnding("VICTORY", "new normal chest " .. tostring(normalId))
			end
			if timer then
				retryTimer = math.min(retryTimer or timer, timer)
			end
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
		local state = not chest and "not spawned" or ((Chest.IsPresent(chest) and "present " or "hidden ") .. Chest.Signature(chest))
		table.insert(lines, name .. ": " .. state)
	end
	local keys = Chest.RaidKeys(cfg)
	table.insert(lines, "Raid Keys: " .. (keys == nil and "inventory not loaded" or tostring(keys)))
	return table.concat(lines, "\n")
end

return Chest
