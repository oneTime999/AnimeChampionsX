local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Input = Import("src/core/Input")
local Prompts = Import("src/game/Prompts")
local RewardsPopup = Import("src/game/RewardsPopup")

local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local FIRE_ATTEMPTS = 5
local RETRY_COOLDOWN = 8

local function promptOf(chest)
	local root = chest and chest:FindFirstChild("RootPart")
	local prompt = root and root:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt.Enabled then
		return root, prompt
	end
	return nil
end

-- Returns available chests in collection order: normal first, then rare
function Chest.FindAll()
	local list = {}
	local maps = Services.Workspace:FindFirstChild("Maps")
	local primary = maps and maps:FindFirstChild("primary")
	if not primary then
		return list
	end

	local normal, rare = {}, {}
	for _, child in ipairs(primary:GetChildren()) do
		if string.find(child.Name, "Chest") then
			local root, prompt = promptOf(child)
			if prompt then
				local isRare = string.find(child.Name, "Rare") ~= nil
				table.insert(isRare and rare or normal, { Root = root, Prompt = prompt, Rare = isRare, Name = child.Name })
			end
		end
	end
	for _, entry in ipairs(normal) do
		table.insert(list, entry)
	end
	for _, entry in ipairs(rare) do
		table.insert(list, entry)
	end
	return list
end

local function isDone(prompt)
	return RewardsPopup.IsOpen() or not prompt.Parent or not prompt.Enabled
end

local function wanted(cfg, entry)
	if entry.Rare then
		return cfg.AutoBigChest
	end
	return cfg.AutoChest
end

function Chest.Collect(entry, raids)
	local root, prompt = entry.Root, entry.Prompt
	local attemptsAllowed = entry.Rare and 1 or FIRE_ATTEMPTS
	for _ = 1, attemptsAllowed do
		if not raids:IsRunning() or not wanted(raids.Config, entry) or isDone(prompt) then
			return isDone(prompt)
		end

		Character.TeleportTo(root.Position, CHEST_OFFSET)
		local settle = os.clock() + 2
		while Character.DistanceTo(root.Position) > prompt.MaxActivationDistance and os.clock() < settle do
			task.wait(0.1)
		end
		task.wait(0.3)

		Prompts.Fire(prompt)

		local deadline = os.clock() + 3
		while not isDone(prompt) and os.clock() < deadline do
			task.wait(0.2)
		end
	end
	return isDone(prompt)
end

local function runDismiss(raids)
	local cfg = raids.Config
	local openSince, lastClick, clicks = nil, 0, 0

	while raids:IsRunning() do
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
	local attempts = setmetatable({}, { __mode = "k" })
	local collected = setmetatable({}, { __mode = "k" })
	local normalCollectedAt = -math.huge
	local rareTriedAt = -math.huge
	local RARE_WINDOW = 30
	local RARE_STANDALONE_COOLDOWN = 120

	local function rareAllowed()
		if cfg.AutoChest then
			return normalCollectedAt > rareTriedAt and os.clock() - normalCollectedAt <= RARE_WINDOW
		end
		return os.clock() - rareTriedAt >= RARE_STANDALONE_COOLDOWN
	end

	task.spawn(runDismiss, raids)

	while raids:IsRunning() do
		if (cfg.AutoChest or cfg.AutoBigChest) and raids:IsValidPlace() then
			for _, entry in ipairs(Chest.FindAll()) do
				local prompt = entry.Prompt
				local eligible = wanted(cfg, entry) and not collected[prompt]
				if entry.Rare then
					eligible = eligible and rareAllowed()
				else
					eligible = eligible and os.clock() - (attempts[prompt] or -math.huge) > RETRY_COOLDOWN
				end
				if eligible then
					raids.Busy = true
					local ok, done = pcall(Chest.Collect, entry, raids)
					raids.Busy = false
					attempts[prompt] = os.clock()
					if entry.Rare then
						rareTriedAt = os.clock()
					elseif ok and done then
						normalCollectedAt = os.clock()
					end
					if ok and done then
						if not entry.Rare then
							collected[prompt] = true
						end
						while RewardsPopup.IsOpen() and raids:IsRunning() do
							task.wait(0.3)
						end
					end
					break
				end
			end
		end
		task.wait(0.5)
	end
end

return Chest
