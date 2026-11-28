if getgenv and getgenv().AnimeChampionsX then
	pcall(function() getgenv().AnimeChampionsX:Unload() end)
end

local BASE_URL = "https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/"
local cache = {}

local function Import(path)
	if cache[path] ~= nil then
		return cache[path]
	end
	local source = game:HttpGet(BASE_URL .. path .. ".lua")
	local chunk = loadstring(source, "=" .. path)
	if not chunk then
		return nil
	end
	local result = chunk(Import)
	cache[path] = result == nil and true or result
	return cache[path]
end

local App = Import("src/core/App")
App:Init(Import)

App:Register("antiafk", Import("src/features/antiafk/init"))
App:Register("rejoin", Import("src/features/rejoin/init"))
App:Register("raids", Import("src/features/raids/init"))
App:Register("webhook", Import("src/features/webhook/init"))

Import("src/ui/Window"):Build(App, Import)

if getgenv then
	getgenv().AnimeChampionsX = App
end

return App
