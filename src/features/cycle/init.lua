local Import = ...
local Services = Import("src/core/Services")
local Remotes = Import("src/core/Remotes")
local Places = Import("src/core/Places")
local Allowance = Import("src/game/Allowance")
local RaidEvents = Import("src/game/RaidEvents")
local Log = Import("src/core/Log")

-- Christmas Cycle:
--   Christmas raid until the daily limit (25) is used -> teleport to the lobby
--   -> travel to the chosen world and farm the enemies selected in Main (or the nearest ones)
--   -> when the limit refills, Auto Join the Christmas raid again.
-- The script is queued on every teleport so it keeps running between places.
local Cycle = {
	Name = "Cycle",
	Enabled = false,
	World = "city",
	Worlds = { "alien", "pirate", "ninja", "city", "ant" },
	_running = false,
}

local LOADER = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/main.lua"))()'
local LEAVE_GRACE = 15
local TRAVEL_RETRY = 30

local function queueScript()
	local queue = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if type(queue) == "function" then
		pcall(queue, LOADER)
	end
end

function Cycle:Init(app)
	self.App = app
	app:Connect(Services.LocalPlayer.OnTeleport, function(state)
		if self.Enabled and state == Enum.TeleportState.Started then
			queueScript()
		end
	end)
	self._running = true
	task.spawn(self._loop, self)
end

function Cycle.ChristmasLeft()
	local used, limit = Allowance.Get("christmas")
	if not used then
		return nil
	end
	return limit - used
end

function Cycle:_raidStep()
	local raids = self.App:Get("raids")
	if not raids or not raids:IsChristmas() or raids.MatchState == "fighting" then
		self._endedSince = nil
		return
	end
	local left = Cycle.ChristmasLeft()
	if left and left <= 0 then
		self._endedSince = self._endedSince or os.clock()
		if os.clock() - self._endedSince >= LEAVE_GRACE then
			self._endedSince = os.clock() + 60
			Log.Add("Christmas limit used, going back to the lobby")
			queueScript()
			pcall(Services.TeleportService.Teleport, Services.TeleportService, Places.Lobby, Services.LocalPlayer)
		end
	end
end

function Cycle:_lobbyStep()
	local join = self.App:Get("raidjoin")
	local farm = self.App:Get("farm")
	local left = Cycle.ChristmasLeft()
	if left == nil then
		return
	end

	if left > 0 then
		if farm then
			farm:SetMode(nil)
		end
		-- joins by itself: the Auto Join settings in the Raids tab are never touched
		if join and os.clock() - (self._joinAt or -math.huge) >= join.Config.Interval then
			self._joinAt = os.clock()
			pcall(join.Join, join, "christmas", join.Config.Tier)
		end
		return
	end

	local world = Services.LocalPlayer:GetAttribute("OverworldWorldId")
	if world ~= self.World and os.clock() - (self._travelAt or -math.huge) >= TRAVEL_RETRY then
		self._travelAt = os.clock()
		Log.Add("Travelling to %s to farm", self.World)
		Remotes.Invoke("Overworld_Travel", self.World)
	end
	if farm then
		farm:SetMode(next(farm.Config.Selected) and "selected" or "nearest")
	end
end

function Cycle:_loop()
	while self._running and self.App.Running do
		if self.Enabled then
			if game.PlaceId == Places.Raid then
				pcall(self._raidStep, self)
			elseif game.PlaceId == Places.Lobby then
				pcall(self._lobbyStep, self)
			end
		end
		task.wait(3)
	end
end

function Cycle:Stop()
	self._running = false
end

return Cycle
