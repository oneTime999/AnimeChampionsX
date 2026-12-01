local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Input = Import("src/core/Input")
local Prompts = Import("src/game/Prompts")
local RewardsPopup = Import("src/game/RewardsPopup")
local Packs = Import("src/game/Packs")
local Inventory = Import("src/game/Inventory")

local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local NORMAL_ATTEMPTS = 5
local NORMAL_MAX_CALLS = 2
local POPUP_CLOSE_TIMEOUT = 10

local function getPrimary()
	local maps = Services.Workspace:FindFirstChild("Maps")
	return maps and maps:FindFirstChild("primary")
end

-- Returns root, prompt for a chest by exact name, or nil when missing or disabled
function Chest.Get(name)
	local primary = getPrimary()
	local chest = primary and primary:FindFirstChild(name)
	local root = chest and chest:FindFirstChild("RootPart")
	local prompt = root and root:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt.Enabled then
		return root, prompt
	end
	return nil
end

-- true = has a key, false = confirmed no key, nil = inventory could not be read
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

function Chest.Collect(root, prompt, raids, attempts)
	local startGeneration = RewardsPopup.Generation

	local function isDone()
		return RewardsPopup.Generation > startGeneration
			or not prompt:IsDescendantOf(Services.Workspace)
			or not prompt.Enabled
	end

	for _ = 1, attempts do
		if not raids:IsRunning() or isDone() then
			break
		end

		Character.TeleportTo(root.Position, CHEST_OFFSET)
		local settle = os.clock() + 2
		while Character.DistanceTo(root.Position) > math.max(prompt.MaxActivationDistance, 10) and os.clock() < settle do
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

function Chest.Run(raids)
	local cfg = raids.Config
	local normalCalls = setmetatable({}, { __mode = "k" })
	local rareTried = setmetatable({}, { __mode = "k" })
	local fighting = false
	local endStartedAt = nil
	local chestSeenThisEnd = false

	local function isRunning()
		return raids:IsRunning()
	end

	local function setPending(value)
		raids.ChestPending = value
	end

	local function collect(root, prompt, attempts)
		setPending(true)
		raids.Busy = true
		local ok, done = pcall(Chest.Collect, root, prompt, raids, attempts)
		RewardsPopup.WaitClosed(POPUP_CLOSE_TIMEOUT, isRunning)
		raids.Busy = false
		return ok and done
	end

	pcall(RewardsPopup.Init, raids.App)
	task.spawn(runDismiss, raids)

	while raids:IsRunning() do
		if not (cfg.AutoChest or cfg.AutoBigChest) or not raids:IsValidPlace() then
			setPending(false)
			task.wait(0.5)
			continue
		end

		if Packs.FindNearestEnemy() then
			fighting = true
			endStartedAt = nil
			chestSeenThisEnd = false
			setPending(false)
			task.wait(0.5)
			continue
		end

		if fighting then
			fighting = false
			endStartedAt = os.clock()
			chestSeenThisEnd = false
		end

		-- 1. Normal chest
		local normalRoot, normalPrompt = Chest.Get(cfg.NormalChestName)
		if normalPrompt then
			chestSeenThisEnd = true
		end
		if cfg.AutoChest and normalPrompt and (normalCalls[normalPrompt] or 0) < NORMAL_MAX_CALLS then
			normalCalls[normalPrompt] = (normalCalls[normalPrompt] or 0) + 1
			collect(normalRoot, normalPrompt, NORMAL_ATTEMPTS)
			task.wait(0.3)
			continue
		end

		-- 2. Rare chest: only after the normal one, only if enabled and the player has a Raid Key
		local rareRoot, rarePrompt = Chest.Get(cfg.RareChestName)
		if rarePrompt then
			chestSeenThisEnd = true
		end
		if cfg.AutoBigChest and rarePrompt and not rareTried[rarePrompt] and hasRaidKey(cfg) then
			rareTried[rarePrompt] = true
			collect(rareRoot, rarePrompt, 1)
			task.wait(0.3)
			continue
		end

		-- 3. Nothing left: hold retry briefly while the chest is expected to appear
		local waitingForChest = endStartedAt ~= nil
			and not chestSeenThisEnd
			and cfg.AutoChest
			and os.clock() - endStartedAt < cfg.ChestAppearWait
		setPending(waitingForChest)
		task.wait(0.3)
	end

	setPending(false)
	raids.Busy = false
end

function Chest.Describe(cfg)
	local lines = {}
	for _, name in ipairs({ cfg.NormalChestName, cfg.RareChestName }) do
		local primary = getPrimary()
		local chest = primary and primary:FindFirstChild(name)
		local root = chest and chest:FindFirstChild("RootPart")
		local prompt = root and root:FindFirstChildOfClass("ProximityPrompt")
		local state = not chest and "not spawned" or not prompt and "no prompt" or (prompt.Enabled and "enabled" or "disabled")
		table.insert(lines, name .. ": " .. state)
	end
	local keys = Chest.RaidKeys(cfg)
	table.insert(lines, "Raid Keys: " .. (keys == nil and "inventory not loaded" or tostring(keys)))
	return table.concat(lines, "\n")
end

return Chest
