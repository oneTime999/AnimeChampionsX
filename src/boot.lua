local Import, env = ...

local App = Import("src/core/App")
if type(App) ~= "table" then
	env.SlowHub = nil
	return nil
end
env.SlowHub = App
App:Init(Import)
pcall(function()
	Import("src/core/Log").Start(App)
end)

App:Register("performance", Import("src/features/performance/init"))
App:Register("antiafk", Import("src/features/antiafk/init"))
App:Register("rejoin", Import("src/features/rejoin/init"))
App:Register("farm", Import("src/features/farm/init"))
App:Register("summon", Import("src/features/summon/init"))
App:Register("reroll", Import("src/features/reroll/init"))
App:Register("rewards", Import("src/features/rewards/init"))
App:Register("merchant", Import("src/features/merchant/init"))
App:Register("dismantle", Import("src/features/dismantle/init"))
App:Register("cycle", Import("src/features/cycle/init"))
App:Register("raidjoin", Import("src/features/raidjoin/init"))
App:Register("raids", Import("src/features/raids/init"))
App:Register("webhook", Import("src/features/webhook/init"))

local Window = Import("src/ui/Window")
if Window then
	task.spawn(function()
		pcall(Window.Build, Window, App)
	end)
end

return App
