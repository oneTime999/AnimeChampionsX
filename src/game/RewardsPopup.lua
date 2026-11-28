local Import = ...
local Services = Import("src/core/Services")

local RewardsPopup = {}

local function isShown(gui, stop)
	local current = gui
	while current and current ~= stop do
		if current:IsA("GuiObject") and not current.Visible then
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

return RewardsPopup
