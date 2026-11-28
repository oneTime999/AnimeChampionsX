local env = getgenv and getgenv() or _G
local existing = env.SlowHub
if type(existing) == "table" and existing.Running ~= false then
	if existing.Fluent then
		pcall(function()
			existing.Fluent:Notify({ Title = "Slow Hub", Content = "Already running", Duration = 4 })
		end)
	end
	return existing
end
env.SlowHub = { Running = true, Loading = true }

local BASE_URL = "https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/"
local cache = {}

local function Import(path)
	if cache[path] ~= nil then
		return cache[path] or nil
	end
	local ok, source
	for attempt = 1, 3 do
		ok, source = pcall(game.HttpGet, game, BASE_URL .. path .. ".lua")
		if ok and type(source) == "string" and source ~= "" then
			break
		end
		ok = false
		task.wait(attempt)
	end
	local chunk = ok and loadstring(source, "=" .. path)
	if not chunk then
		cache[path] = false
		return nil
	end
	local success, result = pcall(chunk, Import)
	if not success then
		cache[path] = false
		return nil
	end
	cache[path] = result == nil and true or result
	return cache[path]
end

local App = Import("src/core/App")
if type(App) ~= "table" then
	env.SlowHub = nil
	return nil
end
env.SlowHub = App
App:Init(Import)

App:Register("antiafk", Import("src/features/antiafk/init"))
App:Register("rejoin", Import("src/features/rejoin/init"))
App:Register("farm", Import("src/features/farm/init"))
App:Register("summon", Import("src/features/summon/init"))
App:Register("raids", Import("src/features/raids/init"))
App:Register("webhook", Import("src/features/webhook/init"))

local Window = Import("src/ui/Window")
if Window then
	pcall(Window.Build, Window, App)
end

return App
