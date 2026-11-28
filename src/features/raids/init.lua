local Import = ...
local Resolver = Import("src/game/EntityResolver")
local Combat = Import("src/features/raids/Combat")
local Stage = Import("src/features/raids/Stage")

local Raids = {
	Name = "Raids",
	Config = Import("src/features/raids/Config"),
	Status = "Idle",
	_running = false,
	_listeners = {},
}

function Raids:Init(app)
	self.App = app
	if self:IsValidPlace() then
		Resolver.Init()
	end
	self:Start()
end

function Raids:IsValidPlace()
	return game.PlaceId == self.Config.PlaceId
end

function Raids:IsRunning()
	return self._running and self.App.Running
end

function Raids:SetStatus(text)
	self.Status = text
	for _, fn in ipairs(self._listeners) do
		task.spawn(fn, text)
	end
end

function Raids:OnStatus(fn)
	table.insert(self._listeners, fn)
end

function Raids:ResolverReady()
	return Resolver.IsReady()
end

function Raids:Start()
	if self._running then return end
	self._running = true
	task.spawn(Combat.Run, self)
	task.spawn(Stage.Run, self)
end

function Raids:Stop()
	self._running = false
	self.Config.AutoFarm = false
	self:SetStatus("Paused")
end

return Raids
