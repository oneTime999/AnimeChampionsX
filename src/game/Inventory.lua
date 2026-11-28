local Import = ...
local Services = Import("src/core/Services")

local Inventory = {}

local GRID_PATH = { "Inventory", "Inventory", "ClampedFrame", "Content", "Stage", "FadeGroup", "Columns", "Fitted", "InventoryListPanel", "Content", "ItemGrid" }

function Inventory.GetGrid()
	local current = Services.LocalPlayer:FindFirstChild("PlayerGui")
	for _, name in ipairs(GRID_PATH) do
		current = current and current:FindFirstChild(name)
	end
	return current
end

function Inventory.ParseCount(text)
	local digits = string.gsub(tostring(text or ""), "[^%d]", "")
	return tonumber(digits)
end

function Inventory.GetItems()
	local items = {}
	local grid = Inventory.GetGrid()
	if not grid then
		return items
	end

	for _, slot in ipairs(grid:GetChildren()) do
		if string.find(slot.Name, "^PoolSlot") then
			for _, item in ipairs(slot:GetChildren()) do
				if item:IsA("GuiObject") then
					local label = item:FindFirstChild("CountBadgeLabel", true)
					if label and label:IsA("TextLabel") then
						items[item.Name] = Inventory.ParseCount(label.Text)
					end
				end
			end
		end
	end
	return items
end

local function normalize(value)
	return string.gsub(string.lower(value), "[^%w]", "")
end

function Inventory.Find(items, key)
	local wanted = normalize(key)
	if items[key] then
		return items[key]
	end
	for id, count in pairs(items) do
		if normalize(id) == wanted then
			return count
		end
	end
	for id, count in pairs(items) do
		if string.find(normalize(id), wanted, 1, true) then
			return count
		end
	end
	return nil
end

return Inventory
