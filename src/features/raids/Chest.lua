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

function Chest.Find()
	local maps = Services.Workspace:FindFirstChild("Maps")
	local primary = maps and maps:FindFirstChild("primary")
	if not primary then
		return nil
	end

	local chest = primary:FindFirstChild("World1Chest")
	if not chest then
		for _, child in ipairs(primary:GetChildren()) do
			if string.find(child.Name, "Chest$") then
				chest = child
				break
			end
		end
	end

	local root = chest and chest:FindFirstChild("RootPart")
	local prompt = root and root:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt.Enabled then
		return root, prompt
	end
	return nil
end

local function isDone(prompt)
	return RewardsPopup.IsOpen() or not prompt.Parent or not prompt.Enabled
end

function Chest.Collect(root, prompt, raids)
	for _ = 1, FIRE_ATTEMPTS do
		if not raids:IsRunning() or isDone(prompt) then
			return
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
end

local function runDismiss(raids)
	local cfg = raids.Config
	local openSince, lastClick, clicks = nil, 0, 0

	while raids:IsRunning() do
		if cfg.AutoChest and raids:IsValidPlace() and RewardsPopup.IsOpen() then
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

	task.spawn(runDismiss, raids)

	while raids:IsRunning() do
		if cfg.AutoChest and raids:IsValidPlace() then
			local root, prompt = Chest.Find()
			if prompt and os.clock() - (attempts[prompt] or -math.huge) > RETRY_COOLDOWN then
				raids.Busy = true
				pcall(Chest.Collect, root, prompt, raids)
				raids.Busy = false
				attempts[prompt] = os.clock()
			end
		end
		task.wait(0.5)
	end
end

return Chest
