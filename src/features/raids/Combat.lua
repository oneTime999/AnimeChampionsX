local Import = ...
local Services = Import("src/core/Services")
local Character = Import("src/core/Character")
local Packs = Import("src/game/Packs")
local Orders = Import("src/game/Orders")

local Combat = {}

-- The Christmas boss stays immortal while its ice crystals are alive, so during the boss
-- fight the crystals are killed first, then the other mobs, and the boss last.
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

local function nearestPack(enemies, pos, radius)
	local best, bestDist = nil, radius
	for _, enemy in ipairs(enemies) do
		local dist = (enemy.Pos - pos).Magnitude
		if dist <= bestDist then
			best, bestDist = enemy, dist
		end
	end
	return best
end

local function nameHas(enemy, word)
	local name = Packs.GetName(enemy.Id, enemy.Data)
	return name ~= nil and string.find(string.lower(name), word, 1, true) ~= nil
end

-- Ranks every enemy: 1 crystal, 2 other mob, 3 boss. Each model is matched to the pack
-- closest to it, so a crystal standing near the boss is never taken for the boss.
local function classify(boss, crystals, enemies)
	local bossPack = boss.Pos and nearestPack(enemies, boss.Pos, BOSS_MATCH_RADIUS) or nil
	if not bossPack then
		for _, enemy in ipairs(enemies) do
			if nameHas(enemy, "boss") then
				bossPack = enemy
				break
			end
		end
	end
	for _, enemy in ipairs(enemies) do
		enemy.Rank = enemy == bossPack and 3 or 2
	end
	for _, pos in ipairs(crystals) do
		local pack = nearestPack(enemies, pos, CRYSTAL_MATCH_RADIUS)
		if pack and pack ~= bossPack then
			pack.Rank = 1
		end
	end
	for _, enemy in ipairs(enemies) do
		if enemy.Rank == 2 and nameHas(enemy, "crystal") then
			enemy.Rank = 1
		end
	end
end

local function usesPriority(raids, boss)
	return boss ~= nil and (raids:IsChristmas() or BOSS_MODEL_NAMES[boss.Name] == true)
end

-- Enemies ranked for the boss fight, or nil outside it
local function rankedEnemies(raids)
	local boss, crystals = scanModels()
	if not usesPriority(raids, boss) then
		return nil
	end
	local enemies = activeEnemies()
	classify(boss, crystals, enemies)
	return enemies
end

-- Returns the pack to attack, its position and its rank (nil outside the boss fight)
local function pickTarget(raids)
	local enemies = rankedEnemies(raids)
	if not enemies then
		local packId, pos = Packs.FindNearestEnemy()
		return packId, pos, nil
	end
	local origin = Character.GetPosition()
	local best, bestDist
	for _, enemy in ipairs(enemies) do
		local dist = origin and (enemy.Pos - origin).Magnitude or 0
		if not best or enemy.Rank < best.Rank or (enemy.Rank == best.Rank and dist < bestDist) then
			best, bestDist = enemy, dist
		end
	end
	if best then
		return best.Id, best.Pos, best.Rank
	end
	return nil, nil, nil
end

-- Best rank among the enemies alive right now (nil outside the boss fight)
local function bestRank(raids)
	local enemies = rankedEnemies(raids)
	local rank = nil
	for _, enemy in ipairs(enemies or {}) do
		if not rank or enemy.Rank < rank then
			rank = enemy.Rank
		end
	end
	return rank
end

function Combat.Run(raids)
	local cfg = raids:ActiveConfig()
	while raids:IsRunning() do
		cfg = raids:ActiveConfig()
		if not cfg.AutoFarm or raids.Busy or not raids:IsValidPlace() then
			task.wait(0.3)
			continue
		end

		local packId, pos, rank = pickTarget(raids)
		if not packId then
			task.wait(0.6)
			continue
		end

		Character.TeleportTo(pos, cfg.PositionOffset)
		task.wait(0.25)

		local lastCheck = os.clock()
		while cfg.AutoFarm and not raids.Busy and raids:IsRunning() and raids:IsValidPlace() and Packs.IsActive(packId) do
			-- a crystal (or another mob) appeared while a lower priority target is engaged
			if rank and rank > 1 and os.clock() - lastCheck >= PRIORITY_CHECK_INTERVAL then
				lastCheck = os.clock()
				local available = bestRank(raids)
				if available and available < rank then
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
