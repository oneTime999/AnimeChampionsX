local Import = ...
local Remotes = Import("src/core/Remotes")

local Summon = {
	Name = "Summon",
	Config = Import("src/features/summon/Config"),
	_running = false,
	_inFlight = false,
}

function Summon:Init(app)
	self.App = app
	self:Start()
end

function Summon:IsRunning()
	return self._running and self.App.Running
end

function Summon:Pull(bannerId, amount)
	return Remotes.Invoke("PullFromBanner", bannerId, amount, nil)
end

function Summon:_loop()
	local cfg = self.Config
	while self:IsRunning() do
		if cfg.AutoSummon and cfg.Banner and not self._inFlight then
			self._inFlight = true
			task.spawn(function()
				self:Pull(cfg.Banner, cfg.Amount)
				self._inFlight = false
			end)
		end
		task.wait(cfg.Interval)
	end
end

function Summon:Start()
	if self._running then
		return
	end
	self._running = true
	task.spawn(self._loop, self)
end

function Summon:Stop()
	self._running = false
	self.Config.AutoSummon = false
end

return Summon
