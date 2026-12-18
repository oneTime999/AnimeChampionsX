local Import = ...
local Remotes = Import("src/core/Remotes")
local PlayerData = Import("src/game/PlayerData")

local Summon = {
	Name = "Summon",
	Config = Import("src/features/summon/Config"),
	_running = false,
	_inFlight = false,
	_startedAt = 0,
}

function Summon:Init(app)
	self.App = app
	self:Start()
end

function Summon:IsRunning()
	return self._running and self.App.Running
end

-- Holiday pulls include a fourth argument selecting the event currency.
function Summon:Pull(bannerId, amount)
	local cfg = self.Config
	local booster = nil
	if cfg.UseLuckBooster then
		for _, id in ipairs(cfg.LuckBoosters) do
			if cfg.SelectedBoosters[id] and PlayerData.Item(id) > 0 then
				booster = id
				break
			end
		end
	end

	if bannerId == "holiday" then
		local currency = cfg.Currency == "candy_cane" and "candy_cane" or "gems"
		return Remotes.Invoke("PullFromBanner", bannerId, amount, booster, currency)
	end

	-- Keep the original argument list for regular banners.
	return Remotes.Invoke("PullFromBanner", bannerId, amount, booster)
end

function Summon:_loop()
	local cfg = self.Config
	while self:IsRunning() do
		if self._inFlight and os.clock() - self._startedAt > 30 then
			self._inFlight = false
		end
		if cfg.AutoSummon and cfg.Banner and not self._inFlight then
			self._inFlight = true
			self._startedAt = os.clock()
			local token = self._startedAt
			task.spawn(function()
				self:Pull(cfg.Banner, cfg.Amount)
				if self._startedAt == token then
					self._inFlight = false
				end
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