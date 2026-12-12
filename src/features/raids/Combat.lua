local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Packs = Import("src/game/Packs")
local Orders = Import("src/game/Orders")

local Combat = {}

-- The Christmas boss stays immortal while its ice crystals are alive,
-- so every other enemy is killed before the boss is engaged again.
local BOSS_MODEL_NAMES = { winter_boss = true }
local BOSS_MATCH_RADIUS = 30
local CRYSTAL_MATCH_RADIUS = 15
local PRIORITY_CHECK_INTERVAL = 0.5

local function modelPosition(model)
	local ok, pivot = pcall(model.GetPivot, model)
	if ok and typeof(pivot) == "CFrame" then
		return pivot.Position
	end
	return nil
end

local function scanModels()
	local boss, crystals = nil, {}
	for _, child in ipairs(Services.Workspace:GetChildren()) do
		if child:IsA("Model") and child:FindFirstChildWhichIsA("Humanoid") then
			local lower = string.lower(child.Name)
			if BOSS_MODEL_NAMES[lower] or string.find(lower, "boss", 1, true) then
				boss = boss or { Name = lower, Pos = modelPosition(child) }
			elseif string.find(lower, "crystal", 1, true) then
				local pos = modelPosition(child)
				if pos then
					table.insert(crystals, pos)
				end
			end
		end
	end
	return boss, crystals
end

local function activeEnemies()
	local list = {}
	for packId, data in pairs(Packs.GetSummaries()) do
		if type(data) == "table" and data.team == "enemy" and Packs.IsActive(packId) then
			local pos = typeof(data.centroid) == "Vector3" and data.centroid or Packs.GetCentroid(packId)
			if pos then
				table.insert(list, { Id = packId, Pos = pos, Data = data })
			end
		end
	end
	return list
end

local function nearAny(pos, points, radius)
	for _, point in ipairs(points) do
		if (point - pos).Magnitude <= radius then
			return true
		end
	end
	return false
end

local function isBossPack(enemy, boss)
	if boss and boss.Pos and (enemy.Pos - boss.Pos).Magnitude <= BOSS_MATCH_RADIUS then
		return true
	end
	local name = Packs.GetName(enemy.Id, enemy.Data)
	return name ~= nil and string.find(string.lower(name), "boss", 1, true) ~= nil
end

local function usesPriority(raids, boss)
	return boss ~= nil and (raids:IsChristmas() or BOSS_MODEL_NAMES[boss.Name] == true)
end

-- Returns the pack to attack, its position and whether it is the boss.
local function pickTarget(raids)
	local boss, crystals = scanModels()
	if not usesPriority(raids, boss) then
		local packId, pos = Packs.FindNearestEnemy()
		return packId, pos, false
	end

	local origin = Character.GetPosition()
	local bestId, bestPos, bestRank, bestDist
	local bossId, bossPos
	for _, enemy in ipairs(activeEnemies()) do
		if isBossPack(enemy, boss) then
			bossId, bossPos = enemy.Id, enemy.Pos
		else
			local rank = 2
			local name = Packs.GetName(enemy.Id, enemy.Data)
			if nearAny(enemy.Pos, crystals, CRYSTAL_MATCH_RADIUS) or (name and string.find(string.lower(name), "crystal", 1, true)) then
				rank = 1
			end
			local dist = origin and (enemy.Pos - origin).Magnitude or 0
			if not bestId or rank < bestRank or (rank == bestRank and dist < bestDist) then
				bestId, bestPos, bestRank, bestDist = enemy.Id, enemy.Pos, rank, dist
			end
		end
	end

	if bestId then
		return bestId, bestPos, false
	end
	return bossId, bossPos, bossId ~= nil
end

local function hasPriorityTarget(raids)
	local boss = scanModels()
	if not usesPriority(raids, boss) then
		return false
	end
	for _, enemy in ipairs(activeEnemies()) do
		if not isBossPack(enemy, boss) then
			return true
		end
	end
	return false
end

function Combat.Run(raids)
	local cfg = raids:ActiveConfig()
	while raids:IsRunning() do
		cfg = raids:ActiveConfig()
		if not cfg.AutoFarm or raids.Busy or not raids:IsValidPlace() then
			task.wait(0.3)
			continue
		end

		local packId, pos, isBoss = pickTarget(raids)
		if not packId then
			task.wait(0.6)
			continue
		end

		Character.TeleportTo(pos, cfg.PositionOffset)
		task.wait(0.25)

		local lastCheck = os.clock()
		while cfg.AutoFarm and not raids.Busy and raids:IsRunning() and raids:IsValidPlace() and Packs.IsActive(packId) do
			if isBoss and os.clock() - lastCheck >= PRIORITY_CHECK_INTERVAL then
				lastCheck = os.clock()
				if hasPriorityTarget(raids) then
					break
				end
			end

			local current = Packs.GetCentroid(packId)
			if current and Character.DistanceTo(current) > cfg.RepositionDistance then
				Character.TeleportTo(current, cfg.PositionOffset)
			end

			Orders.Engage(packId)
			task.wait(cfg.OrderInterval)
		end

		task.wait(0.25)
	end
end

return Combat
