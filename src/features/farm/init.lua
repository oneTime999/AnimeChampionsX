local Import = ...
local Character = Import("src/core/Character")
local Packs = Import("src/game/Packs")
local Orders = Import("src/game/Orders")
local Resolver = Import("src/game/EntityResolver")

local Farm = {
	Name = "Farm",
	Config = Import("src/features/farm/Config"),
	_running = false,
}

function Farm:Init(app)
	self.App = app
	if self:IsValidPlace() then
		task.spawn(Resolver.Init)
	end
	self:Start()
end

function Farm:IsValidPlace()
	return game.PlaceId ~= self.Config.RaidPlaceId
end

function Farm:IsRunning()
	return self._running and self.App.Running
end

function Farm:SetMode(mode)
	self.Config.Mode = mode
end

function Farm:SetSelected(list)
	local set = {}
	for _, name in ipairs(list) do
		set[name] = true
	end
	self.Config.Selected = set
end

function Farm:GetFilter()
	local cfg = self.Config
	if cfg.Mode == "selected" then
		return next(cfg.Selected) and cfg.Selected or nil
	end
	return nil
end

function Farm:IsActive()
	local mode = self.Config.Mode
	if mode == "nearest" then
		return true
	end
	return mode == "selected" and next(self.Config.Selected) ~= nil
end

function Farm:_loop()
	local cfg = self.Config
	while self:IsRunning() do
		if not self:IsValidPlace() or not self:IsActive() then
			task.wait(0.3)
			continue
		end

		local mode = cfg.Mode
		local packId, pos = Packs.FindNearestEnemy({
			MaxDistance = cfg.MaxDistance,
			Filter = self:GetFilter(),
		})
		if not packId then
			task.wait(0.5)
			continue
		end

		if cfg.Teleport then
			Character.TeleportTo(pos, cfg.PositionOffset)
			task.wait(0.25)
		end

		while self:IsRunning() and cfg.Mode == mode and self:IsActive() and Packs.IsActive(packId) do
			local filter = self:GetFilter()
			if filter and not filter[Packs.GetName(packId) or ""] then
				break
			end

			local current = Packs.GetCentroid(packId)
			if current and cfg.Teleport and Character.DistanceTo(current) > cfg.RepositionDistance then
				Character.TeleportTo(current, cfg.PositionOffset)
			end

			Orders.Engage(packId)
			task.wait(cfg.OrderInterval)
		end

		task.wait(0.25)
	end
end

function Farm:Start()
	if self._running then
		return
	end
	self._running = true
	task.spawn(self._loop, self)
end

function Farm:Stop()
	self._running = false
end

return Farm
