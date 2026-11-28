local Import = ...
local Services = Import("src/core/Services")

local LOADER = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/oneTime999/AnimeChampionsX/main/main.lua"))()'

local Rejoin = {
	Name = "Rejoin",
	Enabled = true,
	ReExecute = true,
	RetryDelay = 5,
	_triggered = false,
}

local function queueScript()
	local queue = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if type(queue) == "function" then
		pcall(queue, LOADER)
	end
end

function Rejoin:Teleport()
	local TeleportService = Services.TeleportService
	local player = Services.LocalPlayer

	if self.ReExecute then
		queueScript()
	end

	if #Services.Players:GetPlayers() > 1 then
		local ok = pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, game.JobId, player)
		if ok then
			return
		end
	end
	pcall(TeleportService.Teleport, TeleportService, game.PlaceId, player)
end

function Rejoin:Trigger()
	if self._triggered or not self.Enabled then
		return
	end
	self._triggered = true

	task.spawn(function()
		while self.Enabled and self.App.Running do
			self:Teleport()
			task.wait(self.RetryDelay)
		end
		self._triggered = false
	end)
end

function Rejoin:Init(app)
	self.App = app

	pcall(function()
		local overlay = Services.CoreGui:WaitForChild("RobloxPromptGui", 10):WaitForChild("promptOverlay", 10)
		app:Connect(overlay.ChildAdded, function(child)
			if child.Name == "ErrorPrompt" then
				self:Trigger()
			end
		end)
	end)

	app:Connect(Services.GuiService.ErrorMessageChanged, function(message)
		if type(message) == "string" and message ~= "" then
			self:Trigger()
		end
	end)

	app:Connect(Services.TeleportService.TeleportInitFailed, function(player)
		if player == Services.LocalPlayer and self._triggered then
			task.wait(self.RetryDelay)
			self:Teleport()
		end
	end)
end

return Rejoin
