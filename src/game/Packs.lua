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

function Packs.FindNearestEnemy()
	local origin = Character.GetPosition()
	if not origin then
		return nil, nil
	end

	local bestId, bestPos, bestDist = nil, nil, math.huge
	for packId, data in pairs(Packs.GetSummaries()) do
		if type(data) == "table" and data.team == "enemy" and Packs.IsActive(packId) then
			local pos = data.centroid
			if typeof(pos) ~= "Vector3" then
				pos = Packs.GetCentroid(packId)
			end
			if typeof(pos) == "Vector3" then
				local dist = (pos - origin).Magnitude
				if dist < bestDist then
					bestId, bestPos, bestDist = packId, pos, dist
				end
			end
		end
	end
	return bestId, bestPos
end

return Packs
