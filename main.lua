--[[
	AnimeChampionsX - Loader
	Uso:
	loadstring(game:HttpGet("https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/main.lua"))()
]]

if getgenv and getgenv().AnimeChampionsX then
	pcall(function() getgenv().AnimeChampionsX:Unload() end)
end

local BASE_URL = "https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/"
local cache = {}

-- Importa um módulo do repositório (ex: Import("src/core/Services"))
local function Import(path)
	if cache[path] ~= nil then
		return cache[path]
	end
	local source = game:HttpGet(BASE_URL .. path .. ".lua")
	local chunk, err = loadstring(source, "=" .. path)
	if not chunk then
		error("[AnimeChampionsX] Erro ao compilar " .. path .. ": " .. tostring(err))
	end
	local result = chunk(Import)
	cache[path] = result == nil and true or result
	return cache[path]
end

local App = Import("src/core/App")
App:Init(Import)

-- Registro de features (adicione novas aqui)
App:Register("raids", Import("src/features/raids/init"))

-- Interface
Import("src/ui/Window"):Build(App, Import)

if getgenv then
	getgenv().AnimeChampionsX = App
end

return App
