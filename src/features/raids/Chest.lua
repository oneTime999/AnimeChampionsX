local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Input = Import("src/core/Input")
local Prompts = Import("src/game/Prompts")

local Chest = {}

local CHEST_OFFSET = Vector3.new(0, 3, 0)
local RETRY_COOLDOWN = 5
local POPUP_TIMEOUT = 4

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

local function hasRewardsPopup()
	local gui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	local resGui = gui and gui:FindFirstChild("ResourcesGet")
	if not resGui then
		return false
	end
	for _, desc in ipairs(resGui:GetDescendants()) do
		if desc.Name == "ResourceName" and desc:IsA("TextLabel") and desc.Text ~= "" then
			return true
		end
	end
	return false
end

function Chest.Collect(root, prompt, clickScale)
	Character.TeleportTo(root.Position, CHEST_OFFSET)
	task.wait(0.3)
	Prompts.Fire(prompt)

	local deadline = os.clock() + POPUP_TIMEOUT
	while not hasRewardsPopup() and os.clock() < deadline do
		task.wait(0.1)
	end
	task.wait(0.5)
	Input.Click(Input.ScreenPoint(clickScale.X, clickScale.Y))
end

function Chest.Run(raids)
	local cfg = raids.Config
	local attempts = setmetatable({}, { __mode = "k" })

	while raids:IsRunning() do
		if cfg.AutoChest and raids:IsValidPlace() then
			local root, prompt = Chest.Find()
			if prompt and os.clock() - (attempts[prompt] or -math.huge) > RETRY_COOLDOWN then
				attempts[prompt] = os.clock()
				Chest.Collect(root, prompt, cfg.DismissClick)
			end
		end
		task.wait(0.5)
	end
end

return Chest
