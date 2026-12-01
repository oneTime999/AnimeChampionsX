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

function MatchUI.HasEnded()
	return MatchUI.IsResultsOpen() == true or MatchUI.HasOutcomeBanner()
end

return MatchUI
