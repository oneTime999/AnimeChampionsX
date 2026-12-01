local Import = ...
local Services = Import("src/core/Services")

local CardScreen = {}

local NAMES = {
	second_wind = "Second Wind",
	giant_slayer = "Giant Slayer",
	showdown = "Showdown",
	grievous_wounds = "Grievous Wounds",
	double_dose = "Double Dose",
	no_respite = "No Respite",
	killer_instinct = "Killer Instinct",
	mend = "Mend",
	overload = "Overload",
	quickcast = "Quickcast",
	elemental_fury = "Elemental Fury",
	hold_the_line = "Hold the Line",
	shatter = "Shatter",
	deadeye = "Deadeye",
	finisher = "Finisher",
	behind_the_shield = "Behind the Shield",
	triage = "Triage",
}

local EXCLUDED_GUIS = { ResourcesGet = true, Inventory = true }
local FULL_SCAN_INTERVAL = 3
local BUSY_SCAN_INTERVAL = 10
local SKIPPED_FRAMES = { Modifiers = true, Chips = true }

local lookup = {}
local cachedGui = nil
local lastFullScan = -math.huge

local function key(text)
	return (string.gsub(string.lower(text), "[^%w]", ""))
end

local function rebuildLookup()
	table.clear(lookup)
	for id, name in pairs(NAMES) do
		lookup[key(name)] = id
		lookup[key(id)] = id
	end
end
rebuildLookup()

function CardScreen.Register(id, displayName)
	NAMES[id] = displayName or NAMES[id] or id
	rebuildLookup()
end

local function isShown(gui, stop)
	local current = gui
	while current and current ~= stop do
		if SKIPPED_FRAMES[current.Name] then
			return false
		end
		if current:IsA("GuiObject") and not current.Visible then
			return false
		elseif current:IsA("CanvasGroup") and current.GroupTransparency > 0.9 then
			return false
		elseif current:IsA("ScreenGui") and not current.Enabled then
			return false
		end
		current = current.Parent
	end
	return true
end

local function scan(root, playerGui, found)
	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("TextLabel") or desc:IsA("TextButton") then
			local text = desc.Text
			local id = #text >= 4 and #text <= 32 and lookup[key(text)]
			if id and not found[id] and isShown(desc, playerGui) then
				found[id] = true
			end
		end
	end
end

-- Returns a set of offered card ids currently visible on screen, or nil
function CardScreen.GetOffered(allowFullScan)
	local playerGui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui then
		return nil
	end

	local found = {}
	if cachedGui and cachedGui.Parent == playerGui then
		scan(cachedGui, playerGui, found)
		if next(found) then
			return found
		end
	end

	local interval = allowFullScan and FULL_SCAN_INTERVAL or BUSY_SCAN_INTERVAL
	if os.clock() - lastFullScan < interval then
		return nil
	end
	lastFullScan = os.clock()

	for _, gui in ipairs(playerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled and not EXCLUDED_GUIS[gui.Name] then
			local localFound = {}
			scan(gui, playerGui, localFound)
			local count = 0
			for _ in pairs(localFound) do
				count += 1
			end
			if count >= 2 then
				cachedGui = gui
				return localFound
			end
		end
	end
	return nil
end

function CardScreen.Pick(priority, allowFullScan)
	local offered = CardScreen.GetOffered(allowFullScan)
	if not offered then
		return nil, false
	end
	for _, id in ipairs(priority) do
		if offered[id] then
			return id, true
		end
	end
	return next(offered), true
end

return CardScreen
