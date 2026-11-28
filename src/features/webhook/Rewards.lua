local Import = ...
local Services = Import("src/core/Services")

local Rewards = {
	OnSlotFilled = nil,
}

local SLOT_PATTERN = "^ResourceSlot_%d+"

local captured = {}
local sequence = 0
local hooked = setmetatable({}, { __mode = "k" })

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
	local entry = captured[slot]
	if not entry then
		sequence += 1
		entry = {
			Order = (tonumber(string.match(slot.Name, "%d+")) or 999) + sequence * 1000,
		}
		captured[slot] = entry
	end

	local nameLabel = slot:FindFirstChild("ResourceName", true)
	if nameLabel and nameLabel:IsA("TextLabel") and nameLabel.Text ~= "" then
		entry.Name = nameLabel.Text
	end

	local countLabel = slot:FindFirstChild("CountBadgeLabel", true)
	if countLabel and countLabel:IsA("TextLabel") and countLabel.Text ~= "" then
		entry.Count = countLabel.Text
	end

	if entry.Name and Rewards.OnSlotFilled then
		task.spawn(Rewards.OnSlotFilled)
	end
end

local function hook(app, resGui)
	if hooked[resGui] then
		return
	end
	hooked[resGui] = true

	local function onDescendant(desc)
		if not app.Running then
			return
		end
		if string.find(desc.Name, SLOT_PATTERN) then
			register(desc)
		elseif (desc.Name == "ResourceName" or desc.Name == "CountBadgeLabel") and desc:IsA("TextLabel") then
			local slot = findSlot(desc, resGui)
			if slot then
				register(slot)
				desc:GetPropertyChangedSignal("Text"):Connect(function()
					if app.Running then
						register(slot)
					end
				end)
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

function Rewards.Count()
	local total = 0
	for _, entry in pairs(captured) do
		if entry.Name then
			total += 1
		end
	end
	return total
end

function Rewards.Get()
	local list = {}
	for slot, entry in pairs(captured) do
		if slot.Parent then
			register(slot)
		end
		if entry.Name then
			table.insert(list, entry)
		end
	end
	table.sort(list, function(a, b)
		return a.Order < b.Order
	end)
	return list
end

function Rewards.Clear()
	table.clear(captured)
end

return Rewards
