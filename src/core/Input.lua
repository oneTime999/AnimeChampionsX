local Import = ...
local Services = Import("src/core/Services")

local Input = {}

function Input.ScreenPoint(scaleX, scaleY)
	local camera = Services.Workspace.CurrentCamera
	local size = camera and camera.ViewportSize or Vector2.new(800, 600)
	return Vector2.new(math.floor(size.X * scaleX), math.floor(size.Y * scaleY))
end

function Input.ScreenCenter()
	return Input.ScreenPoint(0.5, 0.5)
end

function Input.Click(position)
	position = position or Input.ScreenCenter()

	local ok = pcall(function()
		local vim = Services.VirtualInputManager
		vim:SendMouseButtonEvent(position.X, position.Y, 0, true, game, 1)
		task.wait(0.05)
		vim:SendMouseButtonEvent(position.X, position.Y, 0, false, game, 1)
	end)

	if not ok then
		pcall(function()
			local virtualUser = Services.VirtualUser
			virtualUser:CaptureController()
			virtualUser:ClickButton1(position)
		end)
	end
end

return Input
