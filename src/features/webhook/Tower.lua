local Import = ...
local Services = Import("src/core/Services")
local MatchUI = Import("src/game/MatchUI")
local Log = Import("src/core/Log")

-- Infinite Tower run tracker: sums every "Floor X Cleared!" reward popup and reports once on "Run Over"
local Tower = {}

local function parseCount(text)
	return tonumber((string.gsub(tostring(text or ""), "[^%d]", ""))) or 0
end

local function getPopup()
	local gui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	local resGui = gui and gui:FindFirstChild("ResourcesGet")
	local root = resGui and resGui:FindFirstChild("ResourcesGet")
	return root and root:FindFirstChild("ResourcesGetPopup")
end

local function isShown(gui, stop)
	local current = gui
	while current and current ~= stop do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		elseif current:IsA("CanvasGroup") and current.GroupTransparency >= 0.95 then
			return false
		end
		current = current.Parent
	end
	return true
end

local function readFloorPopup()
	local popup = getPopup()
	local title = popup and popup:FindFirstChild("Title", true)
	if not title or not title:IsA("TextLabel") or not isShown(title, popup.Parent) then
		return nil
	end
	local floor = tonumber(string.match(title.Text, "Floor%s+(%d+)"))
	if not floor then
		return nil
	end

	local items = {}
	for _, desc in ipairs(popup:GetDescendants()) do
		if string.find(desc.Name, "^ResourceSlot_%d+") then
			local nameLabel = desc:FindFirstChild("ResourceName", true)
			local countLabel = desc:FindFirstChild("CountBadgeLabel", true)
			if nameLabel and nameLabel.Text ~= "" then
				table.insert(items, { Name = nameLabel.Text, Amount = countLabel and parseCount(countLabel.Text) or 1 })
			end
		end
	end
	return floor, items
end

local function readRunOver()
	local frame = MatchUI.GetResultsFrame()
	if not frame or not frame.Visible then
		return nil
	end
	local header = frame:FindFirstChild("WindowHeader_TitleLabel", true)
	if not header or not string.find(string.lower(header.Text), "run over", 1, true) then
		return nil
	end

	local stats = {}
	for _, desc in ipairs(frame:GetDescendants()) do
		if desc.Name == "StatLabel" and desc:IsA("TextLabel") then
			local well = desc.Parent and desc.Parent.Parent
			local value = well and well:FindFirstChild("Value")
			if value and value:IsA("TextLabel") then
				stats[desc.Text] = value.Text
			end
		end
	end
	return stats
end

function Tower.Run(webhook)
	local totals, order = {}, {}
	local counted = {}
	local lastFloor = 0
	local sent = false

	local function reset()
		totals, order, counted = {}, {}, {}
		lastFloor = 0
		sent = false
	end

	while webhook.App.Running do
		local floor = select(1, readFloorPopup())
		if floor and not counted[floor] then
			task.wait(0.4)
			local _, items = readFloorPopup()
			if floor < lastFloor then
				Log.Add("Tower: new run detected at floor %d", floor)
				reset()
			end
			counted[floor] = true
			lastFloor = math.max(lastFloor, floor)
			for _, item in ipairs(items or {}) do
				if not totals[item.Name] then
					totals[item.Name] = 0
					table.insert(order, item.Name)
				end
				totals[item.Name] += item.Amount
			end
			Log.Add("Tower floor %d rewards counted (%d items)", floor, #(items or {}))
		end

		if not sent then
			local stats = readRunOver()
			if stats then
				sent = true
				local rewards = {}
				for _, name in ipairs(order) do
					table.insert(rewards, { Name = name, Amount = totals[name] })
				end
				Log.Add("Tower run over: floor %s", tostring(stats["Floor Reached"]))
				pcall(webhook.SendTower, webhook, stats, rewards, lastFloor)
			end
		elseif lastFloor > 0 and not readRunOver() and floor == 1 then
			reset()
		end

		task.wait(0.3)
	end
end

return Tower
