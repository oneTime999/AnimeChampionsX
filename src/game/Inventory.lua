local Import = ...
local Services = Import("src/core/Services")

local Inventory = {}

local GRID_PATH = { "Inventory", "ClampedFrame", "Content", "Stage", "FadeGroup", "Columns", "Fitted", "InventoryListPanel", "Content", "ItemGrid" }

function Inventory.GetRoot()
	local playerGui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	return playerGui and playerGui:FindFirstChild("Inventory")
end

function Inventory.GetGrid()
	local root = Inventory.GetRoot()
	if not root then
		return nil
	end
	local current = root
	for _, name in ipairs(GRID_PATH) do
		current = current and current:FindFirstChild(name)
	end
	return current or root:FindFirstChild("ItemGrid", true)
end

function Inventory.ParseCount(text)
	local digits = string.gsub(tostring(text or ""), "[^%d]", "")
	return tonumber(digits)
end

local function itemIdFor(label, stop)
	local child = label
	local parent = label.Parent
	while parent and parent ~= stop do
		if string.find(parent.Name, "^PoolSlot") then
			return child.Name
		end
		child = parent
		parent = parent.Parent
	end
	return nil
end

-- Returns items, status ("ok" | "no_inventory" | "no_grid" | "empty")
function Inventory.GetItems()
	local items = {}
	local root = Inventory.GetRoot()
	if not root then
		return items, "no_inventory"
	end

	local grid = Inventory.GetGrid()
	local scope = grid or root

	for _, desc in ipairs(scope:GetDescendants()) do
		if desc.Name == "CountBadgeLabel" and desc:IsA("TextLabel") then
			local id = itemIdFor(desc, scope.Parent)
			local count = id and Inventory.ParseCount(desc.Text)
			if id and count then
				items[id] = count
			end
		end
	end

	if next(items) then
		return items, "ok"
	end
	return items, grid and "empty" or "no_grid"
end

local function normalize(value)
	return (string.gsub(string.lower(value), "[^%w]", ""))
end

function Inventory.Find(items, key)
	if items[key] then
		return items[key]
	end
	local wanted = normalize(key)
	for id, count in pairs(items) do
		if normalize(id) == wanted then
			return count
		end
	end
	return nil
end

function Inventory.FindContaining(items, fragment)
	local wanted = normalize(fragment)
	for id, count in pairs(items) do
		if string.find(normalize(id), wanted, 1, true) then
			return count, id
		end
	end
	return nil
end

return Inventory
