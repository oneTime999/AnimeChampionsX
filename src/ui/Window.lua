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

local LAST_VERSION_FILE = Info.Name .. "/last_version.txt"

local function readLastVersion()
	local ok, value = pcall(function()
		return isfile(LAST_VERSION_FILE) and readfile(LAST_VERSION_FILE) or nil
	end)
	return ok and value or nil
end

local function writeLastVersion()
	pcall(function()
		if not isfolder(Info.Name) then
			makefolder(Info.Name)
		end
		writefile(LAST_VERSION_FILE, Info.Version)
	end)
end

local function playOpenAnimation(win)
	local root = win and win.Root
	if not root then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.94
	scale.Parent = root
	game:GetService("TweenService")
		:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

function Window:Build(app)
	local isBeta = Info.IsBeta()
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
		Title = isBeta and 'Slow <font color="#8B7CF6">Hub</font>' or Info.Name,
		SubTitle = isBeta and ("Anime Champions X  ·  v" .. Info.Version) or ("v" .. Info.Version .. " | by " .. Info.Author),
		Logo = isBeta and "rbxassetid://113561419067782" or nil,
		AccentTabs = isBeta,
		TabWidth = isMobile and 120 or 160,
		Size = isMobile and UDim2.fromOffset(470, 300) or UDim2.fromOffset(560, 420),
		Acrylic = false,
		Theme = isBeta and "Slow" or "Dark",
		MinimizeKey = Enum.KeyCode.LeftControl,
	})
	app.Window = win
	app.IsBeta = isBeta

	if isBeta then
		pcall(playOpenAnimation, win)
	end

	local tabs = table.clone(TABS)
	if isBeta then
		table.insert(tabs, #tabs, "src/ui/tabs/Updates")
	end

	for _, path in ipairs(tabs) do
		local tab = Import(path)
		if tab then
			pcall(tab.Build, tab, win, app, Fluent)
		end
	end

	win:SelectTab(1)

	local updated = isBeta and readLastVersion() ~= Info.Version
	Fluent:Notify({
		Title = Info.Name,
		Content = updated and ("Updated to v" .. Info.Version) or "Loaded successfully!",
		SubContent = updated and "See what's new in the Updates tab" or nil,
		Duration = 5,
	})
	if isBeta then
		writeLastVersion()
	end

	local options = Fluent.Options or {}
	Store.Apply(options, Store.Load())
	Store.Watch(app, options)

	return win
end

return Window
