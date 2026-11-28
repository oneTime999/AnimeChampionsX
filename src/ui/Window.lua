--[[
	Janela principal usando o Fluent modificado (PcdFnlBossUI).
]]
local Import = ...

local FLUENT_URL = "https://raw.githubusercontent.com/oneTime999/PcdFnlBossUI/main/main.lua"

local Window = {}

-- Abas registradas em ordem (adicione novas aqui)
local TABS = {
	"src/ui/tabs/Raids",
	"src/ui/tabs/Settings",
}

function Window:Build(app)
	local Fluent = loadstring(game:HttpGet(FLUENT_URL))()
	app.Fluent = Fluent

	local win = Fluent:CreateWindow({
		Title = "AnimeChampionsX",
		SubTitle = "by oneTime999",
		TabWidth = 160,
		Size = UDim2.fromOffset(560, 420),
		Acrylic = false,
		Theme = "Dark",
		MinimizeKey = Enum.KeyCode.LeftControl,
	})
	app.Window = win

	for _, path in ipairs(TABS) do
		local tab = Import(path)
		local ok, err = pcall(tab.Build, tab, win, app, Fluent)
		if not ok then
			warn("[AnimeChampionsX] Falha ao criar aba " .. path .. ": " .. tostring(err))
		end
	end

	win:SelectTab(1)

	Fluent:Notify({
		Title = "AnimeChampionsX",
		Content = "Carregado com sucesso!",
		Duration = 5,
	})

	if Fluent.SaveManager then
		pcall(function() Fluent.SaveManager:LoadAutoloadConfig() end)
	end

	return win
end

return Window
