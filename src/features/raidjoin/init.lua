local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Remotes = Import("src/core/Remotes")

local RaidJoin = {
	Name = "RaidJoin",
	Config = Import("src/features/raidjoin/Config"),
	_running = false,
}

local function portalPosition()
	local maps = Services.Workspace:FindFirstChild("Maps")
	local city = maps and maps:FindFirstChild("champion_city")
	local geometry = city and city:FindFirstChild("Geometry")
	local model = geometry and geometry:FindFirstChild("Model")
	local raids = model and model:FindFirstChild("raids")
	local portal = raids and raids:FindFirstChild("Portal")
	if not portal then
		return nil
	end
	if portal:IsA("BasePart") then
		return portal.Position
	end
	local ok, pivot = pcall(portal.GetPivot, portal)
	return ok and pivot.Position or nil
end

function RaidJoin:IsValidPlace()
	return game.PlaceId == self.Config.PlaceId
end

function RaidJoin:IsRunning()
	return self._running and self.App.Running
end

-- map/tier default to the Auto Join settings (the Christmas Cycle passes its own map)
function RaidJoin:Join(map, tier)
	local cfg = self.Config
	map = map or cfg.Map
	tier = tier or cfg.Tier
	local position = portalPosition()
	if position then
		Character.TeleportTo(position, Vector3.new(0, 3, 0))
		task.wait(1)
	end
	Remotes.Fire("Lobby_SetChosenChallenge", map, tier)
	task.wait(0.5)
	Remotes.Fire("Lobby_SetReady", true, 1)
end

function RaidJoin:Init(app)
	self.App = app
	if not self:IsValidPlace() then
		return
	end
	self._running = true
	task.spawn(function()
		while self:IsRunning() do
			if self.Config.AutoJoin then
				pcall(self.Join, self)
			end
			task.wait(self.Config.Interval)
		end
	end)
end

function RaidJoin:Stop()
	self._running = false
end

return RaidJoin
