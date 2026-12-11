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
local LEAVE_GRACE = 5
local TRAVEL_RETRY = 30
local JOIN_GIVE_UP = 180
local JOIN_PAUSE = 1800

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

-- Leaves only after the chests are done (replay phase) and the webhook report was sent
function Cycle:_raidStep()
	local raids = self.App:Get("raids")
	local webhook = self.App:Get("webhook")
	if not raids or not raids:IsChristmas() or raids.MatchState ~= "retry" or (webhook and webhook.HasPending) then
		self._endedSince = nil
		return
	end
	local left = Cycle.ChristmasLeft()
	if left and left <= 0 then
		self._endedSince = self._endedSince or os.clock()
		if os.clock() - self._endedSince >= LEAVE_GRACE then
			self._endedSince = os.clock() + 60
			self._leaveTries = (self._leaveTries or 0) + 1
			Log.Add("Christmas limit used, going back to the lobby (try %d)", self._leaveTries)
			queueScript()
			-- the results screen's Return button; a plain teleport is refused from the raid server
			Remotes.Fire("MatchResults_LeaveRun")
			task.wait(3)
			Remotes.Fire("MatchResults_SetVote", "lobby", 1)
			task.wait(3)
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

	local now = os.clock()
	if left > 0 and now >= (self._joinBlockedUntil or 0) then
		self._joiningSince = self._joiningSince or now
		-- still in the lobby after a few minutes of joining (event over?): farm for a while
		if now - self._joiningSince >= JOIN_GIVE_UP then
			Log.Add("Could not join the Christmas raid, farming for 30 min")
			self._joinBlockedUntil = now + JOIN_PAUSE
			self._joiningSince = nil
		else
			self:_setFarm(nil)
			-- joins by itself: the Auto Join settings in the Raids tab are never touched
			if join and now - (self._joinAt or -math.huge) >= join.Config.Interval then
				self._joinAt = now
				pcall(join.Join, join, "christmas", join.Config.Tier)
			end
			return
		end
	end
	if left <= 0 then
		self._joiningSince = nil
	end

	local world = Services.LocalPlayer:GetAttribute("OverworldWorldId")
	if world ~= self.World and os.clock() - (self._travelAt or -math.huge) >= TRAVEL_RETRY then
		self._travelAt = os.clock()
		Log.Add("Travelling to %s to farm", self.World)
		Remotes.Invoke("Overworld_Travel", self.World)
	end
	if farm then
		self:_setFarm(next(farm.Config.Selected) and "selected" or "nearest")
	end
end

-- Farm mode changes made by the cycle are undone when the cycle is turned off
function Cycle:_setFarm(mode)
	local farm = self.App:Get("farm")
	if not farm then
		return
	end
	if self._savedMode == nil then
		self._savedMode = { farm.Config.Mode }
	end
	farm:SetMode(mode)
end

function Cycle:SetEnabled(enabled)
	self.Enabled = enabled
	if not enabled and self._savedMode then
		local farm = self.App:Get("farm")
		if farm then
			farm:SetMode(self._savedMode[1])
		end
		self._savedMode = nil
	end
	self._joiningSince = nil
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
