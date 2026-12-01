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

local BUNDLE_URL = "https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/dist/SlowHub.lua"

local source
for attempt = 1, 4 do
	local ok, result = pcall(game.HttpGet, game, BUNDLE_URL)
	if ok and type(result) == "string" and #result > 0 then
		source = result
		break
	end
	task.wait(attempt)
end

local chunk = source and loadstring(source, "=SlowHub")
if not chunk then
	env.SlowHub = nil
	return nil
end

local ok, app = pcall(chunk, env)
if not ok then
	local current = env.SlowHub
	if type(current) == "table" and type(current.Unload) == "function" then
		pcall(current.Unload, current)
	end
	env.SlowHub = nil
	return nil
end

return app
