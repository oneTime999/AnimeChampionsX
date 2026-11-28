local Import = ...
local Services = Import("src/core/Services")
local MatchUI = Import("src/game/MatchUI")

local Workspace = Services.Workspace

local Tracker = {
	OnNewMatch = nil,
}

function Tracker.NewState()
	return {
		StartClock = os.clock(),
		AreaCurrent = 0,
		TimerSeconds = nil,
		GamemodeId = "N/A",
		MapId = "N/A",
		Wins = 0,
		Losses = 0,
	}
end

function Tracker.ResetMatch(state)
	state.StartClock = os.clock()
end

local function getPillText(stats, name)
	local frame = stats:FindFirstChild(name)
	local pill = frame and frame:FindFirstChild("Pill")
	local info = pill and pill:FindFirstChild("Info")
	local value = info and info:FindFirstChild("Value")
	if value and value:IsA("TextLabel") then
		return value.Text
	end
	return nil
end

function Tracker.UpdateHud(state)
	local gamemode = Workspace:GetAttribute("GamemodeId")
	local map = Workspace:GetAttribute("MapId")
	if gamemode ~= nil then state.GamemodeId = tostring(gamemode) end
	if map ~= nil then state.MapId = tostring(map) end

	local gui = MatchUI.GetPlayerGui()
	local hud = gui and gui:FindFirstChild("HUD")
	local stageHud = hud and hud:FindFirstChild("StageGameplayHUD")
	local content = stageHud and stageHud:FindFirstChild("Content")
	local header = content and content:FindFirstChild("Header")
	local stats = header and header:FindFirstChild("Stats")
	if not stats then
		return
	end

	local newMatch = false

	local areas = getPillText(stats, "Areas")
	local current = areas and tonumber(string.match(areas, "(%d+)%s*/"))
	if current then
		if current == 1 and state.AreaCurrent > 1 then
			newMatch = true
		end
		state.AreaCurrent = current
	end

	local timer = getPillText(stats, "Timer")
	local minutes, seconds = timer and string.match(timer, "(%d+):(%d+)")
	if minutes then
		local total = tonumber(minutes) * 60 + tonumber(seconds)
		if state.TimerSeconds and total > state.TimerSeconds + 5 then
			newMatch = true
		end
		state.TimerSeconds = total
	end

	if newMatch and Tracker.OnNewMatch then
		task.spawn(Tracker.OnNewMatch)
	end
end

function Tracker.ReadResults()
	local info = {
		Outcome = nil,
		MapAndTier = "",
	}

	local root = MatchUI.GetResultsRoot()
	if not root then
		return info
	end

	local matchFrame = root:FindFirstChild("MatchResults")
	local victory = root:FindFirstChild("VictoryBanner")
	local loss = root:FindFirstChild("LossBanner")
	local headerTitle = ""

	pcall(function()
		headerTitle = matchFrame.FadeGroup.Window.Header.WindowHeader_TitleLabel.Text
	end)

	pcall(function()
		local title = victory.Text.ClipFrame.FadeGroup.Content.Title.Text
		if title ~= "" then
			info.MapAndTier = title
		end
	end)
	if info.MapAndTier == "" then
		pcall(function()
			local title = loss.ClipFrame.FadeGroup.Content.Content.Title.Text
			if title ~= "" then
				info.MapAndTier = title
			end
		end)
	end

	pcall(function()
		if victory.Text.ClipFrame.FadeGroup.GroupTransparency < 0.85 then
			info.Outcome = "VICTORY"
		end
	end)
	if not info.Outcome then
		pcall(function()
			if loss.ClipFrame.FadeGroup.GroupTransparency < 0.85 then
				info.Outcome = "DEFEAT"
			end
		end)
	end

	if not info.Outcome and matchFrame and matchFrame.Visible and headerTitle ~= "" then
		local lower = string.lower(headerTitle)
		if string.find(lower, "lost") or string.find(lower, "defeat") or string.find(lower, "fail") or string.find(lower, "time") then
			info.Outcome = "DEFEAT"
		else
			info.Outcome = "VICTORY"
		end
	end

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
