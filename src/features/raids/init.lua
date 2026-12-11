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
	ChristmasConfig = nil,
	_running = false,
	Busy = false,
	ChestPending = false,
	LastRetryVoteAt = -math.huge,
	MatchState = "fighting",
	StateSince = 0,
}

function Raids:Init(app)
	self.App = app
	self.ChristmasConfig = setmetatable({
		AutoFarm = true,
		AutoCard = true,
		AutoStage = true,
		AutoChest = true,
		AutoBigChest = true,
		AutoRetry = true,
	}, { __index = self.Config })
	if self:IsValidPlace() then
		task.spawn(Resolver.Init)
		task.spawn(RaidEvents.Init, app)
		task.spawn(function()
			pcall(RewardsPopup.Init, app)
		end)
	end
	self:Start()
end

-- The Christmas raid has its own toggles; everything else falls back to the raid config
function Raids:ActiveConfig()
	if self:IsChristmas() then
		return self.ChristmasConfig
	end
	return self.Config
end

function Raids:IsChristmas()
	local activity = RaidEvents.ActivityId
	return type(activity) == "string" and string.sub(activity, 1, 9) == "christmas"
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

function Raids:Stop()
	self._running = false
end

return Raids
