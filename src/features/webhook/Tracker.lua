local Import = ...
local Services = Import("src/core/Services")

local LocalPlayer = Services.LocalPlayer
local Workspace = Services.Workspace

local Tracker = {}

function Tracker.NewState()
	return {
		StartClock = os.clock(),
		Sent = false,
		LastSendClock = 0,
		StageName = "Unknown",
		AreasText = "N/A",
		AreaCurrent = 0,
		AreaTotal = 0,
		EnemiesText = "0",
		TimerText = "0:00",
		WaveText = "N/A",
		Modifiers = {},
		GamemodeId = "N/A",
		MapId = "N/A",
		Wins = 0,
		Losses = 0,
	}
end

function Tracker.ResetMatch(state)
	state.Sent = false
	state.StartClock = os.clock()
end

local function getGui()
	return LocalPlayer:FindFirstChild("PlayerGui")
end

local function getPill(stats, name)
	local frame = stats:FindFirstChild(name)
	local pill = frame and frame:FindFirstChild("Pill")
	local info = pill and pill:FindFirstChild("Info")
	local value = info and info:FindFirstChild("Value")
	if value and value:IsA("TextLabel") then
		return value.Text, frame.Visible
	end
	return nil, false
end

function Tracker.UpdateHud(state)
	state.GamemodeId = tostring(Workspace:GetAttribute("GamemodeId") or state.GamemodeId)
	state.MapId = tostring(Workspace:GetAttribute("MapId") or state.MapId)

	local gui = getGui()
	local hud = gui and gui:FindFirstChild("HUD")
	local stageHud = hud and hud:FindFirstChild("StageGameplayHUD")
	local content = stageHud and stageHud:FindFirstChild("Content")
	local header = content and content:FindFirstChild("Header")
	if not header then
		return
	end

	local stageLabel = header:FindFirstChild("StageLabel")
	if stageLabel and stageLabel:IsA("TextLabel") and stageLabel.Text ~= "" then
		state.StageName = stageLabel.Text
	end

	local stats = header:FindFirstChild("Stats")
	if not stats then
		return
	end

	local areas = getPill(stats, "Areas")
	if areas and areas ~= "" then
		local cur, tot = string.match(areas, "(%d+)%s*/%s*(%d+)")
		cur, tot = tonumber(cur), tonumber(tot)
		if state.Sent and cur == 1 and state.AreaCurrent > 1 then
			Tracker.ResetMatch(state)
		end
		state.AreasText = areas
		state.AreaCurrent = cur or state.AreaCurrent
		state.AreaTotal = tot or state.AreaTotal
	end

	local enemies = getPill(stats, "Enemies")
	if enemies and enemies ~= "" then
		state.EnemiesText = enemies
	end

	local timer = getPill(stats, "Timer")
	if timer and timer ~= "" then
		state.TimerText = timer
	end

	local wave, waveVisible = getPill(stats, "Wave")
	local timerWave, timerWaveVisible = getPill(stats, "TimerWave")
	if waveVisible and wave then
		state.WaveText = wave
	elseif timerWaveVisible and timerWave then
		state.WaveText = timerWave
	else
		state.WaveText = "N/A"
	end

	local modifiers = stats:FindFirstChild("Modifiers")
	local chips = modifiers and modifiers:FindFirstChild("Chips")
	if chips then
		local active = {}
		for _, chip in ipairs(chips:GetChildren()) do
			if chip:IsA("Frame") and chip.Visible then
				table.insert(active, chip.Name)
			end
		end
		if #active > 0 then
			state.Modifiers = active
		end
	end
end

function Tracker.GetResultsRoot()
	local gui = getGui()
	local matchGui = gui and gui:FindFirstChild("MatchResults")
	return matchGui and matchGui:FindFirstChild("MatchResultsRoot")
end

function Tracker.ReadResults()
	local info = {
		Outcome = nil,
		HeaderTitle = "",
		MapAndTier = "",
		Rewards = {},
	}

	local root = Tracker.GetResultsRoot()
	if not root then
		return info
	end

	local matchFrame = root:FindFirstChild("MatchResults")
	local victory = root:FindFirstChild("VictoryBanner")
	local loss = root:FindFirstChild("LossBanner")

	pcall(function()
		local label = matchFrame.FadeGroup.Window.Header.WindowHeader_TitleLabel
		if label.Text ~= "" then
			info.HeaderTitle = label.Text
		end
	end)

	pcall(function()
		local title = victory.Text.ClipFrame.FadeGroup.Content.Title
		if title.Text ~= "" then
			info.MapAndTier = title.Text
		end
	end)
	if info.MapAndTier == "" then
		pcall(function()
			local title = loss.ClipFrame.FadeGroup.Content.Content.Title
			if title.Text ~= "" then
				info.MapAndTier = title.Text
			end
		end)
	end

	pcall(function()
		if victory.Text.ClipFrame.FadeGroup.GroupTransparency < 0.85 then
			info.Outcome = "VICTORY"
		elseif loss.ClipFrame.FadeGroup.GroupTransparency < 0.85 then
			info.Outcome = "DEFEAT"
		end
	end)

	if not info.Outcome and matchFrame and matchFrame.Visible then
		local lower = string.lower(info.HeaderTitle)
		if string.find(lower, "lost") or string.find(lower, "defeat") or string.find(lower, "fail") or string.find(lower, "time") then
			info.Outcome = "DEFEAT"
		elseif lower ~= "" then
			info.Outcome = "VICTORY"
		end
	end

	pcall(function()
		for _, desc in ipairs(matchFrame.FadeGroup.Window.Content:GetDescendants()) do
			if desc:IsA("TextLabel") and desc.Visible and desc.Text ~= "" then
				table.insert(info.Rewards, desc.Text)
			end
		end
	end)

	return info
end

function Tracker.ParseOutcome(data)
	local raw
	if type(data) == "table" then
		raw = string.lower(tostring(data.outcome or data.result or data.status or data.victory or ""))
		if raw == "true" then return "VICTORY" end
		if raw == "false" then return "DEFEAT" end
	else
		raw = string.lower(tostring(data))
	end
	if string.find(raw, "win") or string.find(raw, "vic") then
		return "VICTORY"
	elseif string.find(raw, "los") or string.find(raw, "def") then
		return "DEFEAT"
	end
	return nil
end

return Tracker
