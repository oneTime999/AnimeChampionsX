local Import = ...
local Resolver = Import("src/game/EntityResolver")
local RaidEvents = Import("src/game/RaidEvents")
local RewardsPopup = Import("src/game/RewardsPopup")
local Combat = Import("src/features/raids/Combat")
local Stage = Import("src/features/raids/Stage")
local Flow = Import("src/features/raids/Flow")
local Dismiss = Import("src/features/raids/Dismiss")

local Raids = {
	Name = "Raids",
	Config = Import("src/features/raids/Config"),
	_running = false,
	Busy = false,
	ChestPending = false,
	LastRetryVoteAt = -math.huge,
	MatchState = "fighting",
	StateSince = 0,
}

function Raids:Init(app)
	self.App = app
	if self:IsValidPlace() then
		task.spawn(Resolver.Init)
		task.spawn(RaidEvents.Init, app)
		task.spawn(function()
			pcall(RewardsPopup.Init, app)
		end)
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
	task.spawn(Flow.Run, self)
	task.spawn(Dismiss.Run, self)
end

-- Kept for the webhook: the retry is decided by the raid flow itself
function Raids:RequestRetry() end

function Raids:Stop()
	self._running = false
end

return Raids
