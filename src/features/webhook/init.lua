local Import = ...
local Services = Import("src/core/Services")
local Http = Import("src/core/Http")
local MatchUI = Import("src/game/MatchUI")
local Tracker = Import("src/features/webhook/Tracker")
local Embed = Import("src/features/webhook/Embed")
local Rewards = Import("src/features/webhook/Rewards")
local Tower = Import("src/features/webhook/Tower")
local Inventory = Import("src/game/Inventory")
local RewardsPopup = Import("src/game/RewardsPopup")
local Log = Import("src/core/Log")

local END_READ_DELAY = 0.6
local REARM_MIN_TIME = 10
local REARM_FALLBACK = 45

local Webhook = {
	Name = "Webhook",
	Config = Import("src/features/webhook/Config"),
	State = Tracker.NewState(),
	Phase = "playing",
	Pending = nil,
	_strongHint = nil,
	_weakHint = nil,
	_replayQueued = false,
	Armed = true,
	_endedAt = 0,
	_rearmAt = math.huge,
	_newMatchSeen = false,
	_newMatchAt = 0,
	_running = false,
}

function Webhook:IsValidPlace()
	return game.PlaceId == self.Config.PlaceId
end

function Webhook:IsRunning()
	return self._running and self.App.Running
end

function Webhook:Post(payload)
	return Http.PostJson(Http.WithQuery(self.Config.Url, "with_components=true"), payload)
end

function Webhook:ReadResources()
	local resources = {}
	local ok, items, status = pcall(Inventory.GetItems)
	if not ok then
		return resources, "error"
	end
	for _, entry in ipairs(self.Config.Resources) do
		local amount = Inventory.Find(items, entry.Key)
		if amount then
			table.insert(resources, { Label = entry.Label, Amount = amount })
		end
	end
	return resources, status
end

function Webhook:SendStatus()
	local cfg = self.Config
	if not cfg.Enabled or cfg.Url == "" or not Http.IsSupported() then
		return false
	end
	local resources = {}
	local ok, items = pcall(Inventory.GetItems)
	if ok then
		self._baseline = self._baseline or {}
		for _, entry in ipairs(cfg.StatusResources) do
			local amount = Inventory.Find(items, entry.Key)
			if amount then
				if not self._baseline[entry.Key] then
					self._baseline[entry.Key] = amount
				end
				table.insert(resources, { Label = entry.Label, Amount = amount, Gained = amount - self._baseline[entry.Key] })
			end
		end
	end
	return self:Post(Embed.Status(cfg, resources, Services.Workspace.DistributedGameTime))
end

local STATUS_FILE = "Slow Hub/status_last_sent.txt"

local function readLastSent()
	if type(readfile) ~= "function" or type(isfile) ~= "function" then
		return nil
	end
	local ok, value = pcall(function()
		return isfile(STATUS_FILE) and tonumber(readfile(STATUS_FILE)) or nil
	end)
	return ok and value or nil
end

local function writeLastSent(value)
	if type(writefile) ~= "function" then
		return
	end
	pcall(function()
		if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder("Slow Hub") then
			makefolder("Slow Hub")
		end
		writefile(STATUS_FILE, tostring(value))
	end)
end

function Webhook:_statusLoop()
	local cfg = self.Config
	local lastSent = readLastSent() or os.time()
	if not readLastSent() then
		writeLastSent(lastSent)
	end

	local lastBaselineTry = -math.huge
	while self.App.Running do
		local now = os.time()
		if now - lastSent >= cfg.StatusInterval then
			lastSent = now
			writeLastSent(now)
			if cfg.StatusEnabled then
				pcall(self.SendStatus, self)
			end
		end
		if not self._baseline and os.clock() - lastBaselineTry >= 30 then
			lastBaselineTry = os.clock()
			local ok, items = pcall(Inventory.GetItems)
			if ok and next(items) then
				self._baseline = {}
				for _, entry in ipairs(cfg.StatusResources) do
					self._baseline[entry.Key] = Inventory.Find(items, entry.Key)
				end
			end
		end
		task.wait(1)
	end
end

function Webhook:SendTower(stats, rewards, lastFloor)
	local cfg = self.Config
	if not cfg.Enabled or not cfg.SendTower or cfg.Url == "" or not Http.IsSupported() then
		return false
	end
	return self:Post(Embed.Tower(cfg, stats, rewards, lastFloor))
end

function Webhook:SendTest()
	return self:Post(Embed.Test(self.Config))
end

function Webhook:Arm()
	self.Armed = true
	self._newMatchSeen = false
	self._rearmAt = math.huge
	Rewards.Clear()
	Tracker.ResetMatch(self.State)
	if self._newMatchAt > self._endedAt then
		self.State.StartClock = self._newMatchAt
	end
end

function Webhook:OnNewMatch()
	self._newMatchAt = os.clock()
	self:OnReplay()
	if not self.Armed and os.clock() - self._endedAt >= REARM_MIN_TIME then
		self._newMatchSeen = true
	end
end

function Webhook:CheckRearm()
	if self.Armed or self.Pending or self.Phase ~= "playing" then
		return
	end
	if self._newMatchSeen or os.clock() >= self._rearmAt then
		self:Arm()
	end
end

function Webhook:OnMatchEnd(hint, strong)
	if not self:IsRunning() or not self.Armed or MatchUI.IsTower() then
		return
	end

	if self.Phase == "ending" then
		if strong and hint then
			self._strongHint = hint
		elseif hint and not self._weakHint then
			self._weakHint = hint
		end
		return
	end
	if self.Phase ~= "playing" then
		return
	end

	self.Phase = "ending"
	self._replayQueued = false
	self._strongHint = strong and hint or nil
	self._weakHint = not strong and hint or nil

	task.delay(END_READ_DELAY, function()
		local results = Tracker.ReadResults()
		local outcome = self._strongHint or results.Outcome or self._weakHint
		if not outcome then
			self.Phase = "playing"
			return
		end

		local state = self.State
		if outcome == "VICTORY" then
			state.Wins += 1
		else
			state.Losses += 1
		end

		local pending = {
			Outcome = outcome,
			MapAndTier = results.MapAndTier,
			MapId = state.MapId,
			GamemodeId = state.GamemodeId,
			Duration = os.clock() - state.StartClock,
			EndedAt = os.clock(),
		}
		self.Pending = pending
		self.Phase = "pending"
		self.Armed = false
		self._endedAt = os.clock()

		if self._replayQueued then
			self._replayQueued = false
			self:OnReplay()
		end

		task.delay(self.Config.FallbackTimeout, function()
			if self.Pending == pending then
				self:Finalize(pending)
			end
		end)
	end)
end

function Webhook:OnReplay()
	if self.Phase == "ending" then
		self._replayQueued = true
		return
	end
	local pending = self.Pending
	if self.Phase ~= "pending" or not pending or MatchUI.IsResultsOpen() == true then
		return
	end
	self.Phase = "sending"

	task.delay(self.Config.SendDelay, function()
		self:Finalize(pending)
	end)
end

function Webhook:Finalize(pending)
	if self.Pending ~= pending then
		return
	end
	self.Pending = nil

	local raids = self.App:Get("raids")
	local chestDeadline = os.clock() + 30
	while raids and raids.ChestPending and os.clock() < chestDeadline and self:IsRunning() do
		task.wait(0.25)
	end

	-- Match rewards (Gems, Raid Medals...) are only granted after the retry vote,
	-- so wait for the retry and the rewards popup that follows it
	if raids and raids.Config.AutoRetry then
		local retryDeadline = os.clock() + 40
		while self:IsRunning() and os.clock() < retryDeadline and raids.LastRetryVoteAt < pending.EndedAt and raids.MatchState ~= "fighting" do
			task.wait(0.25)
		end
		local generation = RewardsPopup.Generation
		local popupDeadline = os.clock() + 8
		while self:IsRunning() and os.clock() < popupDeadline and RewardsPopup.Generation == generation and raids.MatchState ~= "fighting" do
			task.wait(0.25)
		end
		task.wait(self.Config.SendDelay)
	end

	local deadline = os.clock() + self.Config.RewardsWait
	while Rewards.Count() == 0 and os.clock() < deadline and self:IsRunning() do
		task.wait(0.2)
	end

	local rewards = Rewards.Get()
	Rewards.Clear()
	local names = {}
	for _, reward in ipairs(rewards) do
		table.insert(names, tostring(reward.Name) .. " " .. tostring(reward.Count))
	end
	Log.Add("Webhook rewards: %s", #names > 0 and table.concat(names, ", ") or "none")
	self._rearmAt = os.clock() + REARM_FALLBACK
	self.Phase = "playing"

	if raids and raids.RequestRetry then
		raids:RequestRetry()
	end

	local cfg = self.Config
	if not cfg.Enabled or cfg.Url == "" or not Http.IsSupported() then
		return
	end
	if pending.Outcome == "VICTORY" and not cfg.SendOnVictory then return end
	if pending.Outcome == "DEFEAT" and not cfg.SendOnDefeat then return end

	self:Post(Embed.Match(cfg, pending, rewards, self.State, self:ReadResources()))
end

function Webhook:_watchResults()
	local gui = Services.LocalPlayer:WaitForChild("PlayerGui")
	local matchGui = gui:WaitForChild("MatchResults")
	local root = matchGui and matchGui:WaitForChild("MatchResultsRoot")
	if not root or not self:IsRunning() then
		return
	end

	local matchFrame = root:WaitForChild("MatchResults", 15)
	if matchFrame then
		self.App:Connect(matchFrame:GetPropertyChangedSignal("Visible"), function()
			if matchFrame.Visible then
				self:OnMatchEnd(nil, false)
			else
				self:OnReplay()
			end
		end)
	end

	pcall(function()
		local fade = root:WaitForChild("VictoryBanner", 15).Text.ClipFrame.FadeGroup
		self.App:Connect(fade:GetPropertyChangedSignal("GroupTransparency"), function()
			if fade.GroupTransparency < 0.5 then
				self:OnMatchEnd("VICTORY", true)
			end
		end)
	end)

	pcall(function()
		local fade = root:WaitForChild("LossBanner", 15).ClipFrame.FadeGroup
		self.App:Connect(fade:GetPropertyChangedSignal("GroupTransparency"), function()
			if fade.GroupTransparency < 0.5 then
				self:OnMatchEnd("DEFEAT", true)
			end
		end)
	end)

	local network = Services.ReplicatedStorage:FindFirstChild("Network")
	local remote = network and network:FindFirstChild("MatchResults_OutcomeBanner")
	if remote and remote:IsA("RemoteEvent") then
		self.App:Connect(remote.OnClientEvent, function(data)
			self:OnMatchEnd(Tracker.ParseOutcome(data), false)
		end)
	end
end

function Webhook:Init(app)
	self.App = app
	task.spawn(self._statusLoop, self)
	if not self:IsValidPlace() then
		return
	end
	self._running = true
	task.spawn(function()
		pcall(Tower.Run, self)
	end)

	Tracker.OnNewMatch = function()
		self:OnNewMatch()
	end
	Rewards.OnSlotFilled = function()
		self:OnReplay()
	end

	task.spawn(function()
		while self:IsRunning() do
			pcall(Tracker.UpdateHud, self.State)
			self:CheckRearm()
			task.wait(0.5)
		end
	end)

	task.spawn(function()
		pcall(Rewards.Init, app)
	end)

	task.spawn(function()
		pcall(self._watchResults, self)
	end)
end

function Webhook:Stop()
	self._running = false
	self.Pending = nil
end

return Webhook
