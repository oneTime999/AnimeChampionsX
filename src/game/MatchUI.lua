local Import = ...
local Services = Import("src/core/Services")

local MatchUI = {}

function MatchUI.GetPlayerGui()
	return Services.LocalPlayer:FindFirstChild("PlayerGui")
end

function MatchUI.GetResultsRoot()
	local gui = MatchUI.GetPlayerGui()
	local matchGui = gui and gui:FindFirstChild("MatchResults")
	return matchGui and matchGui:FindFirstChild("MatchResultsRoot")
end

function MatchUI.GetResultsFrame()
	local root = MatchUI.GetResultsRoot()
	return root and root:FindFirstChild("MatchResults")
end

function MatchUI.IsResultsOpen()
	local frame = MatchUI.GetResultsFrame()
	if not frame then
		return nil
	end
	return frame.Visible
end

function MatchUI.HasOutcomeBanner()
	local root = MatchUI.GetResultsRoot()
	if not root then
		return false
	end
	local shown = false
	pcall(function()
		if root.VictoryBanner.Text.ClipFrame.FadeGroup.GroupTransparency < 0.85 then
			shown = true
		end
	end)
	if not shown then
		pcall(function()
			if root.LossBanner.ClipFrame.FadeGroup.GroupTransparency < 0.85 then
				shown = true
			end
		end)
	end
	return shown
end

function MatchUI.GetTimerSeconds()
	local gui = MatchUI.GetPlayerGui()
	local current = gui
	for _, name in ipairs({ "HUD", "StageGameplayHUD", "Content", "Header", "Stats", "Timer", "Pill", "Info", "Value" }) do
		current = current and current:FindFirstChild(name)
	end
	if not current or not current:IsA("TextLabel") then
		return nil
	end
	local minutes, seconds = string.match(current.Text, "(%d+):(%d+)")
	if not minutes then
		return nil
	end
	return tonumber(minutes) * 60 + tonumber(seconds)
end

function MatchUI.GetStageLabel()
	local gui = MatchUI.GetPlayerGui()
	local current = gui
	for _, name in ipairs({ "HUD", "StageGameplayHUD", "Content", "Header", "StageLabel" }) do
		current = current and current:FindFirstChild(name)
	end
	if current and current:IsA("TextLabel") and current.Text ~= "" then
		return current.Text
	end
	return nil
end

function MatchUI.IsTower()
	local label = MatchUI.GetStageLabel()
	return label ~= nil and string.find(string.lower(label), "tower", 1, true) ~= nil
end

function MatchUI.IsDefeatShown()
	local root = MatchUI.GetResultsRoot()
	local shown = false
	if root then
		pcall(function()
			shown = root.LossBanner.ClipFrame.FadeGroup.GroupTransparency < 0.85
		end)
	end
	return shown
end

return MatchUI
