local Import = ...
local Services = Import("src/core/Services")
local Log = Import("src/core/Log")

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

-- Records the last match end signal: { At = os.clock(), Outcome = "VICTORY" | "DEFEAT" | nil }
MatchUI.LastEnd = nil
local watching = false

local function markEnd(outcome, source)
	Log.Add("End signal: %s from %s", tostring(outcome), tostring(source))
	local last = MatchUI.LastEnd
	if last and os.clock() - last.At < 3 then
		last.Outcome = last.Outcome or outcome
		return
	end
	MatchUI.LastEnd = { At = os.clock(), Outcome = outcome }
end

local function parseOutcome(data)
	local raw = type(data) == "table" and tostring(data.outcome or data.result or data.status or data.victory or "") or tostring(data)
	raw = string.lower(raw)
	if raw == "true" or string.find(raw, "win") or string.find(raw, "vic") then
		return "VICTORY"
	elseif raw == "false" or string.find(raw, "los") or string.find(raw, "def") or string.find(raw, "fail") then
		return "DEFEAT"
	end
	return nil
end

function MatchUI.Watch(app)
	if watching then
		return
	end
	watching = true

	local network = Services.ReplicatedStorage:FindFirstChild("Network")
	for _, name in ipairs({ "Lobby_Notice", "Departure_Refused", "MatchResults_VoteState" }) do
		local notice = network and network:FindFirstChild(name)
		if notice and notice:IsA("RemoteEvent") then
			app:Connect(notice.OnClientEvent, function(...)
				local parts = {}
				for _, value in ipairs({ ... }) do
					if type(value) == "table" then
						local fields = {}
						for key, item in pairs(value) do
							table.insert(fields, tostring(key) .. "=" .. tostring(item))
						end
						table.insert(parts, "{" .. table.concat(fields, ", ") .. "}")
					else
						table.insert(parts, tostring(value))
					end
				end
				Log.Add("%s: %s", name, table.concat(parts, " | "))
			end)
		end
	end
	local remote = network and network:FindFirstChild("MatchResults_OutcomeBanner")
	if remote and remote:IsA("RemoteEvent") then
		app:Connect(remote.OnClientEvent, function(data)
			markEnd(parseOutcome(data), "remote")
		end)
	end

	local gui = Services.LocalPlayer:WaitForChild("PlayerGui")
	local matchGui = gui:WaitForChild("MatchResults")
	local root = matchGui:WaitForChild("MatchResultsRoot")

	local frame = root:WaitForChild("MatchResults", 30)
	if frame then
		app:Connect(frame:GetPropertyChangedSignal("Visible"), function()
			if frame.Visible then
				markEnd(nil, "results window")
			end
		end)
	end

	pcall(function()
		local fade = root:WaitForChild("VictoryBanner", 30).Text.ClipFrame.FadeGroup
		local previous = fade.GroupTransparency
		app:Connect(fade:GetPropertyChangedSignal("GroupTransparency"), function()
			local value = fade.GroupTransparency
			if value < 0.5 and value < previous then
				markEnd("VICTORY", "victory banner")
			end
			previous = value
		end)
	end)

	pcall(function()
		local fade = root:WaitForChild("LossBanner", 30).ClipFrame.FadeGroup
		local previous = fade.GroupTransparency
		app:Connect(fade:GetPropertyChangedSignal("GroupTransparency"), function()
			local value = fade.GroupTransparency
			if value < 0.5 and value < previous then
				markEnd("DEFEAT", "loss banner")
			end
			previous = value
		end)
	end)
end

function MatchUI.HasEnded()
	return MatchUI.IsResultsOpen() == true or MatchUI.HasOutcomeBanner()
end

return MatchUI
