local Import = ...
local Resolver = Import("src/game/EntityResolver")
local Combat = Import("src/features/raids/Combat")
local Stage = Import("src/features/raids/Stage")
local Chest = Import("src/features/raids/Chest")
local CardWatcher = Import("src/features/raids/CardWatcher")

local Raids = {
	Name = "Raids",
	Config = Import("src/features/raids/Config"),
	_running = false,
	RetryRequested = false,
	Busy = false,
	ChestPending = false,
	RetryAllowed = false,
}

function Raids:Init(app)
	self.App = app
	if self:IsValidPlace() then
		task.spawn(Resolver.Init)
		task.spawn(CardWatcher.Init, app)
	end
	self:Start()
end

function Raids:IsValidPlace()
	return game.PlaceId == self.Config.PlaceId
end

function Raids:IsRunning()
	return self._running and self.App.Running
end

function Raids:Start()
	if self._running then return end
	self._running = true
	task.spawn(Combat.Run, self)
	task.spawn(Stage.Run, self)
	task.spawn(Stage.RunRetry, self)
	task.spawn(Chest.Run, self)
end

function Raids:RequestRetry()
	self.RetryRequested = true
end

function Raids:Stop()
	self._running = false
end

return Raids
