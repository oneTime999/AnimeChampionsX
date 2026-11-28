local Import = ...

local FLUENT_URL = "https://raw.githubusercontent.com/oneTime999/PcdFnlBossUI/main/main.lua"

local Window = {}

local TABS = {
	"src/ui/tabs/Raids",
	"src/ui/tabs/Webhook",
	"src/ui/tabs/Settings",
}

function Window:Build(app)
	local Fluent = loadstring(game:HttpGet(FLUENT_URL))()
	app.Fluent = Fluent

	local win = Fluent:CreateWindow({
		Title = "AnimeChampionsX",
		SubTitle = "by onetime.999",
		TabWidth = 160,
		Size = UDim2.fromOffset(560, 420),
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
		Title = "AnimeChampionsX",
		Content = "Loaded successfully!",
		Duration = 5,
	})

	if Fluent.SaveManager then
		pcall(function() Fluent.SaveManager:LoadAutoloadConfig() end)
	end

	return win
end

return Window
