local Import = ...
local Info = Import("src/core/Info")
local Store = Import("src/core/Store")

local FLUENT_URL = "https://raw.githubusercontent.com/oneTime999/PcdFnlBossUI/main/main.lua"

local Window = {}

local TABS = {
	"src/ui/tabs/Main",
	"src/ui/tabs/Summon",
	"src/ui/tabs/Raids",
	"src/ui/tabs/Cards",
	"src/ui/tabs/Tower",
	"src/ui/tabs/Webhook",
	"src/ui/tabs/Settings",
}

function Window:Build(app)
	local UserInputService = game:GetService("UserInputService")
	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local Fluent
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return loadstring(game:HttpGet(FLUENT_URL))()
		end)
		if ok and result then
			Fluent = result
			break
		end
		task.wait(attempt)
	end
	if not Fluent then
		return nil
	end
	app.Fluent = Fluent

	local win = Fluent:CreateWindow({
		Title = Info.Name,
		SubTitle = "v" .. Info.Version .. " | by " .. Info.Author,
		TabWidth = isMobile and 120 or 160,
		Size = isMobile and UDim2.fromOffset(470, 300) or UDim2.fromOffset(560, 420),
		Acrylic = false,
		Theme = "Dark",
		MinimizeKey = Enum.KeyCode.LeftControl,
	})
	app.Window = win

	for _, path in ipairs(TABS) do
		local tab = Import(path)
		if tab then
			pcall(tab.Build, tab, win, app, Fluent)
		end
	end

	win:SelectTab(1)

	Fluent:Notify({
		Title = Info.Name,
		Content = "Loaded successfully!",
		Duration = 5,
	})

	local options = Fluent.Options or {}
	Store.Apply(options, Store.Load())
	Store.Watch(app, options)

	return win
end

return Window
