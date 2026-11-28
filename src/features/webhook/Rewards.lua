local Import = ...
local Services = Import("src/core/Services")

local Rewards = {
	Captured = {},
}

local SLOT_PATTERN = "^ResourceSlot_%d+"

local function getGui()
	return Services.LocalPlayer:FindFirstChild("PlayerGui")
end

local function findSlot(inst, stop)
	local current = inst
	while current and current ~= stop do
		if string.find(current.Name, SLOT_PATTERN) then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function register(slot)
	local key = slot.Name
	local entry = Rewards.Captured[key]
	if not entry then
		entry = { Order = tonumber(string.match(key, "%d+")) or 999 }
		Rewards.Captured[key] = entry
	end

	local nameLabel = slot:FindFirstChild("ResourceName", true)
	if nameLabel and nameLabel:IsA("TextLabel") and nameLabel.Text ~= "" then
		entry.Name = nameLabel.Text
	end

	local countLabel = slot:FindFirstChild("CountBadgeLabel", true)
	if countLabel and countLabel:IsA("TextLabel") and countLabel.Text ~= "" then
		entry.Count = countLabel.Text
	end
end

local function hook(app, resGui)
	local function onDescendant(desc)
		if string.find(desc.Name, SLOT_PATTERN) then
			register(desc)
		elseif desc.Name == "ResourceName" or desc.Name == "CountBadgeLabel" then
			local slot = findSlot(desc, resGui)
			if slot then
				register(slot)
				if desc:IsA("TextLabel") then
					app:Connect(desc:GetPropertyChangedSignal("Text"), function()
						register(slot)
					end)
				end
			end
		end
	end

	for _, desc in ipairs(resGui:GetDescendants()) do
		onDescendant(desc)
	end
	app:Connect(resGui.DescendantAdded, onDescendant)
end

function Rewards.Init(app)
	local gui = Services.LocalPlayer:WaitForChild("PlayerGui")
	local existing = gui:FindFirstChild("ResourcesGet")
	if existing then
		hook(app, existing)
	end
	app:Connect(gui.ChildAdded, function(child)
		if child.Name == "ResourcesGet" then
			hook(app, child)
		end
	end)
end

function Rewards.Scan()
	local gui = getGui()
	local resGui = gui and gui:FindFirstChild("ResourcesGet")
	if not resGui then
		return
	end
	for _, desc in ipairs(resGui:GetDescendants()) do
		if string.find(desc.Name, SLOT_PATTERN) then
			register(desc)
		end
	end
end

function Rewards.Get()
	Rewards.Scan()
	local list = {}
	for _, entry in pairs(Rewards.Captured) do
		if entry.Name or entry.Count then
			table.insert(list, entry)
		end
	end
	table.sort(list, function(a, b)
		return a.Order < b.Order
	end)
	return list
end

function Rewards.Clear()
	table.clear(Rewards.Captured)
end

return Rewards
