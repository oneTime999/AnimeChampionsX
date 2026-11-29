local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")

local PacksModule

local function getModule()
	if not PacksModule then
		local ok, mod = pcall(function()
			return require(Services.ReplicatedStorage.Shared.combat.Packs)
		end)
		if ok and type(mod) == "table" then
			PacksModule = mod
		end
	end
	return PacksModule or {}
end

local Packs = {}

local NAME_KEYS = { "displayName", "DisplayName", "name", "Name", "enemyName", "enemy", "kind", "template", "archetype", "unitId", "id" }
local NAME_TTL = 30
local NEARBY_RADIUS = 20
local ATTRIBUTE_KEYS = { "DisplayName", "EnemyName", "EnemyId", "MobName", "Name", "Id" }

local nameCache = {}
local lastPrune = os.clock()

local function pruneNames()
	local now = os.clock()
	if now - lastPrune < NAME_TTL then
		return
	end
	lastPrune = now
	for id, entry in pairs(nameCache) do
		if now - entry.At >= NAME_TTL then
			nameCache[id] = nil
		end
	end
end

function Packs.IsActive(packId)
	local okLive, isLive = pcall(getModule().isLivePack, packId)
	if not okLive or not isLive then
		return false
	end
	local okMem, hasMember = pcall(getModule().hasActiveMember, packId)
	if okMem and hasMember == false then
		return false
	end
	return true
end

function Packs.GetCentroid(packId)
	local ok, pos = pcall(getModule().activeCentroid, packId)
	if ok and typeof(pos) == "Vector3" then
		return pos
	end
	return nil
end

function Packs.GetSummaries()
	local ok, summaries = pcall(getModule().activeSummaries)
	if ok and type(summaries) == "table" then
		return summaries
	end
	return {}
end

local function nameFromTable(t)
	for _, key in ipairs(NAME_KEYS) do
		local value = rawget(t, key)
		if type(value) == "string" and value ~= "" then
			return value
		end
	end
	return nil
end

local function cleanName(name)
	name = string.gsub(name, "[_%s%-]*%d+$", "")
	return name
end

local function isExcluded(model)
	local current = model
	while current and current ~= Services.Workspace do
		local lower = string.lower(current.Name)
		if string.find(lower, "unit") or string.find(lower, "ally") or string.find(lower, "player") then
			return true
		end
		current = current.Parent
	end
	return Services.Players:GetPlayerFromCharacter(model) ~= nil
end

local function nameNear(position)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local char = Services.LocalPlayer.Character
	params.FilterDescendantsInstances = char and { char } or {}

	local ok, parts = pcall(Services.Workspace.GetPartBoundsInRadius, Services.Workspace, position, NEARBY_RADIUS, params)
	if not ok then
		return nil
	end

	for _, part in ipairs(parts) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model == Services.Workspace then
			model = nil
		end
		while model and model.Parent and model.Parent ~= Services.Workspace and model.Parent:IsA("Model") do
			model = model.Parent
		end
		if model and model ~= Services.Workspace and not isExcluded(model) and model.Parent ~= Services.Workspace.Terrain then
			for _, key in ipairs(ATTRIBUTE_KEYS) do
				local value = model:GetAttribute(key)
				if type(value) == "string" and value ~= "" then
					return value
				end
			end
			local maps = Services.Workspace:FindFirstChild("Maps")
			if not (maps and model:IsDescendantOf(maps)) then
				return model.Name
			end
		end
	end
	return nil
end

function Packs.GetName(packId, data)
	pruneNames()
	local cached = nameCache[packId]
	if cached and os.clock() - cached.At < NAME_TTL then
		return cached.Name or nil
	end

	if data == nil then
		data = Packs.GetSummaries()[packId]
	end

	local name
	if type(data) == "table" then
		name = nameFromTable(data)
		if not name and type(data.members) == "table" then
			for _, member in pairs(data.members) do
				if type(member) == "table" then
					name = nameFromTable(member)
					if name then
						break
					end
				end
			end
		end
		if not name and typeof(data.centroid) == "Vector3" then
			name = nameNear(data.centroid)
		end
	end

	if name then
		name = cleanName(name)
	end
	nameCache[packId] = { Name = name or false, At = os.clock() }
	return name
end

local function packPosition(packId, data)
	local pos = data.centroid
	if typeof(pos) ~= "Vector3" then
		pos = Packs.GetCentroid(packId)
	end
	return typeof(pos) == "Vector3" and pos or nil
end

-- options: MaxDistance (number), Filter (set of names)
function Packs.FindNearestEnemy(options)
	options = options or {}
	local origin = Character.GetPosition()
	if not origin then
		return nil, nil
	end

	local maxDistance = options.MaxDistance or math.huge
	local filter = options.Filter
	local bestId, bestPos, bestDist = nil, nil, maxDistance

	for packId, data in pairs(Packs.GetSummaries()) do
		if type(data) == "table" and data.team == "enemy" then
			local pos = packPosition(packId, data)
			if pos then
				local dist = (pos - origin).Magnitude
				if dist <= bestDist and Packs.IsActive(packId) then
					if not filter or filter[Packs.GetName(packId, data) or ""] then
						bestId, bestPos, bestDist = packId, pos, dist
					end
				end
			end
		end
	end
	return bestId, bestPos
end

function Packs.ListEnemyNames(maxDistance)
	local origin = Character.GetPosition()
	local names, seen = {}, {}
	for packId, data in pairs(Packs.GetSummaries()) do
		if type(data) == "table" and data.team == "enemy" then
			local pos = packPosition(packId, data)
			if pos and (not origin or (pos - origin).Magnitude <= (maxDistance or math.huge)) then
				local name = Packs.GetName(packId, data)
				if name and not seen[name] then
					seen[name] = true
					table.insert(names, name)
				end
			end
		end
	end
	table.sort(names)
	return names
end

local function describe(value, depth)
	local kind = typeof(value)
	if kind == "table" then
		if depth > 3 then
			return "{...}"
		end
		local parts = {}
		for key, item in pairs(value) do
			table.insert(parts, tostring(key) .. " = " .. describe(item, depth + 1))
			if #parts >= 25 then
				table.insert(parts, "...")
				break
			end
		end
		return "{ " .. table.concat(parts, ", ") .. " }"
	elseif kind == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

function Packs.DescribeNearest()
	local packId = Packs.FindNearestEnemy()
	if not packId then
		return nil
	end
	local data = Packs.GetSummaries()[packId]
	local pos = data and packPosition(packId, data)
	return table.concat({
		"PackId: " .. tostring(packId),
		"Resolved name: " .. tostring(Packs.GetName(packId, data)),
		"Nearby model: " .. tostring(pos and nameNear(pos)),
		"Summary: " .. describe(data, 1),
	}, "\n")
end

return Packs
