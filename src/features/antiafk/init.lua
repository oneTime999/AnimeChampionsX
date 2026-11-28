local Import = ...
local Services = Import("src/core/Services")

local AntiAfk = {
	Name = "AntiAfk",
}

local function disableIdledConnections()
	if typeof(getconnections) ~= "function" then
		return
	end
	local ok, connections = pcall(getconnections, Services.LocalPlayer.Idled)
	if ok and type(connections) == "table" then
		for _, conn in ipairs(connections) do
			pcall(function()
				if conn.Disable then
					conn:Disable()
				elseif conn.Disconnect then
					conn:Disconnect()
				end
			end)
		end
	end
end

local function simulateInput()
	pcall(function()
		local VirtualUser = Services.VirtualUser
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end

function AntiAfk:Init(app)
	self.App = app
	disableIdledConnections()
	app:Connect(Services.LocalPlayer.Idled, simulateInput)
end

return AntiAfk
