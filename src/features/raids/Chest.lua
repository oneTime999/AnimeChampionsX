local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Input = Import("src/core/Input")
local Prompts = Import("src/game/Prompts")
local RewardsPopup = Import("src/game/RewardsPopup")
local Packs = Import("src/game/Packs")

local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local NORMAL_ATTEMPTS = 5
local NORMAL_MAX_CALLS = 2
local MATCH_OVER_DELAY = 1.5
local POPUP_CLOSE_TIMEOUT = 10
local PENDING_TIMEOUT = 45

local function promptOf(chest)
	local root = chest and chest:FindFirstChild("RootPart")
	local prompt = root and root:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt.Enabled then
		return root, prompt
	end
	return nil
end

-- Returns the first available normal chest and the first available rare chest
function Chest.Find()
	local maps = Services.Workspace:FindFirstChild("Maps")
	local primary = maps and maps:FindFirstChild("primary")
	if not primary then
		return nil, nil
	end

	local normal, rare
	for _, child in ipairs(primary:GetChildren()) do
		if string.find(child.Name, "Chest") then
			local root, prompt = promptOf(child)
			if prompt then
				local entry = { Root = root, Prompt = prompt, Name = child.Name }
				if string.find(child.Name, "Rare") then
					rare = rare or entry
				else
					normal = normal or entry
				end
			end
		end
	end
	return normal, rare
end

function Chest.Collect(entry, raids, attempts)
	local root, prompt = entry.Root, entry.Prompt
	local startGeneration = RewardsPopup.Generation

	local function isDone()
		return RewardsPopup.Generation > startGeneration or not prompt.Parent or not prompt.Enabled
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

local function newRun()
	return { NormalCalls = 0, NormalDone = false, RareTried = false }
end

function Chest.Run(raids)
	local cfg = raids.Config
	local run = newRun()
	local lastEnemyAt = os.clock()
	local pendingSince = nil
	local noChestSince = nil

	local function setPending(value)
		if value then
			pendingSince = pendingSince or os.clock()
		else
			pendingSince = nil
		end
		raids.ChestPending = value
	end

	pcall(RewardsPopup.Init, raids.App)
	task.spawn(runDismiss, raids)

	local isRunning = function()
		return raids:IsRunning()
	end

	while raids:IsRunning() do
		if not (cfg.AutoChest or cfg.AutoBigChest) or not raids:IsValidPlace() then
			setPending(false)
			task.wait(0.5)
			continue
		end

		if Packs.FindNearestEnemy() then
			lastEnemyAt = os.clock()
			if run.NormalCalls > 0 or run.RareTried then
				run = newRun()
			end
			setPending(false)
			task.wait(0.5)
			continue
		end

		if os.clock() - lastEnemyAt < MATCH_OVER_DELAY then
			task.wait(0.25)
			continue
		end

		local normal, rare = Chest.Find()

		if not normal and not rare then
			noChestSince = noChestSince or os.clock()
			if os.clock() - noChestSince > 3 and (run.NormalCalls > 0 or run.RareTried) then
				run = newRun()
			end
			setPending(false)
			task.wait(0.5)
			continue
		end
		noChestSince = nil

		local needNormal = cfg.AutoChest and normal ~= nil and not run.NormalDone and run.NormalCalls < NORMAL_MAX_CALLS
		local needRare = cfg.AutoBigChest and rare ~= nil and not run.RareTried

		if not needNormal and not needRare then
			setPending(false)
			task.wait(0.5)
			continue
		end

		setPending(true)
		if os.clock() - pendingSince > PENDING_TIMEOUT then
			run.NormalDone, run.RareTried = true, true
			setPending(false)
			continue
		end

		raids.Busy = true
		if needNormal then
			run.NormalCalls += 1
			local ok, done = pcall(Chest.Collect, normal, raids, NORMAL_ATTEMPTS)
			if ok and done then
				run.NormalDone = true
			end
		else
			run.RareTried = true
			pcall(Chest.Collect, rare, raids, 1)
		end
		RewardsPopup.WaitClosed(POPUP_CLOSE_TIMEOUT, isRunning)
		raids.Busy = false

		task.wait(0.3)
	end

	setPending(false)
	raids.Busy = false
end

function Chest.Describe()
	local maps = Services.Workspace:FindFirstChild("Maps")
	local primary = maps and maps:FindFirstChild("primary")
	if not primary then
		return "Maps.primary not found"
	end
	local lines = {}
	for _, child in ipairs(primary:GetChildren()) do
		if string.find(child.Name, "Chest") then
			local root = child:FindFirstChild("RootPart")
			local prompt = root and root:FindFirstChildOfClass("ProximityPrompt")
			local state = not root and "no RootPart" or not prompt and "no prompt" or (prompt.Enabled and "enabled" or "disabled")
			table.insert(lines, child.Name .. ": " .. state)
		end
	end
	return #lines > 0 and table.concat(lines, "\n") or "No chests found"
end

return Chest
