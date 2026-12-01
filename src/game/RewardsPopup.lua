local Import = ...
local Services = Import("src/core/Services")
local Log = Import("src/core/Log")

local RewardsPopup = {
	Generation = 0,
}

local SLOT_PATTERN = "^ResourceSlot_%d+"
local hooked = setmetatable({}, { __mode = "k" })
local initialized = false

local function isShown(gui, stop)
	local current = gui
	while current and current ~= stop do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		if current:IsA("CanvasGroup") and current.GroupTransparency >= 0.95 then
			return false
		end
		current = current.Parent
	end
	return true
end

function RewardsPopup.Get()
	local playerGui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	local resGui = playerGui and playerGui:FindFirstChild("ResourcesGet")
	if not resGui or (resGui:IsA("ScreenGui") and not resGui.Enabled) then
		return nil
	end
	return resGui
end

function RewardsPopup.IsOpen()
	local resGui = RewardsPopup.Get()
	if not resGui then
		return false
	end
	for _, desc in ipairs(resGui:GetDescendants()) do
		if desc.Name == "ResourceName" and desc:IsA("TextLabel") and desc.Text ~= "" and isShown(desc, resGui) then
			return true
		end
	end
	return false
end

local function hook(app, resGui)
	if hooked[resGui] then
		return
	end
	hooked[resGui] = true
	app:Connect(resGui.DescendantAdded, function(desc)
		if string.find(desc.Name, SLOT_PATTERN) then
			RewardsPopup.Generation += 1
			Log.Add("Rewards popup slot added (%s)", desc.Name)
		end
	end)
end

function RewardsPopup.Init(app)
	if initialized then
		return
	end
	initialized = true
	local playerGui = Services.LocalPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("ResourcesGet")
	if existing then
		hook(app, existing)
	end
	app:Connect(playerGui.ChildAdded, function(child)
		if child.Name == "ResourcesGet" then
			hook(app, child)
		end
	end)
end

function RewardsPopup.WaitClosed(timeout, isRunning)
	local deadline = os.clock() + timeout
	while RewardsPopup.IsOpen() and os.clock() < deadline and (not isRunning or isRunning()) do
		task.wait(0.25)
	end
end

return RewardsPopup
