local Import = ...
local Services = Import("src/core/Services")
local Http = Import("src/core/Http")
local Tracker = Import("src/features/webhook/Tracker")
local Embed = Import("src/features/webhook/Embed")
local Rewards = Import("src/features/webhook/Rewards")

local Webhook = {
	Name = "Webhook",
	Config = Import("src/features/webhook/Config"),
	State = Tracker.NewState(),
	_running = false,
}

function Webhook:Init(app)
	self.App = app
	Tracker.OnReset = Rewards.Clear
	self:Start()
end

function Webhook:IsValidPlace()
	return game.PlaceId == self.Config.PlaceId
end

function Webhook:IsRunning()
	return self._running and self.App.Running
end

function Webhook:CanSend()
	local cfg = self.Config
	return cfg.Enabled and cfg.Url ~= "" and self:IsValidPlace() and Http.IsSupported()
end

function Webhook:SendMatch(forcedOutcome)
	local cfg, state = self.Config, self.State
	if not self:CanSend() or state.Sent or os.clock() - state.LastSendClock < cfg.MinInterval then
		return
	end

	pcall(Tracker.UpdateHud, state)
	local results = Tracker.ReadResults()
	results.Rewards = Rewards.Get()
	local outcome = forcedOutcome or results.Outcome
	if not outcome then
		return
	end
	state.Sent = true
	state.LastSendClock = os.clock()
	if outcome == "VICTORY" then
		state.Wins += 1
	else
		state.Losses += 1
	end

	if outcome == "VICTORY" and not cfg.SendOnVictory then return end
	if outcome == "DEFEAT" and not cfg.SendOnDefeat then return end

	Http.PostJson(Http.WithQuery(cfg.Url, "with_components=true"), Embed.Match(cfg, state, results, outcome))
end

function Webhook:SendTest()
	return Http.PostJson(Http.WithQuery(self.Config.Url, "with_components=true"), Embed.Test(self.Config))
end

function Webhook:_watchResults()
	local gui = Services.LocalPlayer:WaitForChild("PlayerGui")
	local matchGui = gui:WaitForChild("MatchResults", 30)
	local root = matchGui and matchGui:WaitForChild("MatchResultsRoot", 30)
	if not root or not self:IsRunning() then
		return
	end

	local function delayedSend(outcome)
		task.delay(1.5, function()
			if self:IsRunning() then
				self:SendMatch(outcome)
			end
		end)
	end

	local matchFrame = root:WaitForChild("MatchResults", 15)
	if matchFrame then
		self.App:Connect(matchFrame:GetPropertyChangedSignal("Visible"), function()
			if matchFrame.Visible then
				delayedSend(nil)
			elseif Tracker.ResetMatch(self.State) then
				Rewards.Clear()
			end
		end)
	end

	pcall(function()
		local fade = root:WaitForChild("VictoryBanner", 15).Text.ClipFrame.FadeGroup
		self.App:Connect(fade:GetPropertyChangedSignal("GroupTransparency"), function()
			if fade.GroupTransparency < 0.5 and not self.State.Sent then
				delayedSend("VICTORY")
			end
		end)
	end)

	pcall(function()
		local fade = root:WaitForChild("LossBanner", 15).ClipFrame.FadeGroup
		self.App:Connect(fade:GetPropertyChangedSignal("GroupTransparency"), function()
			if fade.GroupTransparency < 0.5 and not self.State.Sent then
				delayedSend("DEFEAT")
			end
		end)
	end)

	local network = Services.ReplicatedStorage:FindFirstChild("Network")
	local remote = network and network:FindFirstChild("MatchResults_OutcomeBanner")
	if remote and remote:IsA("RemoteEvent") then
		self.App:Connect(remote.OnClientEvent, function(data)
			delayedSend(Tracker.ParseOutcome(data))
		end)
	end
end

function Webhook:Start()
	if self._running or not self:IsValidPlace() then
		return
	end
	self._running = true

	task.spawn(function()
		while self:IsRunning() do
			pcall(Tracker.UpdateHud, self.State)
			task.wait(0.5)
		end
	end)

	task.spawn(function()
		pcall(Rewards.Init, self.App)
	end)

	task.spawn(function()
		pcall(self._watchResults, self)
	end)
end

function Webhook:Stop()
	self._running = false
end

return Webhook
