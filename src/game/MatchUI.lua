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

return MatchUI
