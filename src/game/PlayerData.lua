local Import = ...
local Services = Import("src/core/Services")

-- The player's full save as the game keeps it on the client (ClientDataService store):
-- Items, Champions, Settings, QuestProgress, SeasonPass, RaidAllowance, Stats, ...
-- It is kept up to date by the game (__PlayerStore_LiveData1), so reads are always current.
local PlayerData = {}

local service = nil

local function getService()
	if service then
		return service
	end
	local ok, mod = pcall(function()
		return require(Services.ReplicatedStorage.Client.services.ClientDataService)
	end)
	if ok and type(mod) == "table" and type(mod.GetStore) == "function" then
		service = mod
	end
	return service
end

-- nil until the store has the player's save: right after joining a server the store can still
-- be empty, which would read as 0 raids used and no champions owned
function PlayerData.Get()
	local svc = getService()
	if not svc then
		return nil
	end
	local ok, data, loaded, destroyed = pcall(function()
		local store = svc.GetStore()
		return store._observable._table, store._loaded, store._destroyed
	end)
	if not ok or type(data) ~= "table" or destroyed == true then
		return nil
	end
	if loaded == false and not (type(data.Champions) == "table" and next(data.Champions)) then
		return nil
	end
	return data
end

function PlayerData.Item(id)
	local data = PlayerData.Get()
	local items = data and data.Items
	return type(items) == "table" and tonumber(items[id]) or 0
end

function PlayerData.Champions()
	local data = PlayerData.Get()
	local champions = data and data.Champions
	return type(champions) == "table" and champions or {}
end

function PlayerData.Champion(uid)
	if uid == nil then
		return nil
	end
	local champion = PlayerData.Champions()[uid]
	return type(champion) == "table" and champion or nil
end

function PlayerData.Count(value)
	if type(value) ~= "table" then
		return 0
	end
	local count = 0
	for _ in pairs(value) do
		count += 1
	end
	return count
end

-- Requires a game module by path under ReplicatedStorage, e.g. "Shared.TraitDefs"
function PlayerData.Module(path)
	local inst = Services.ReplicatedStorage
	for part in string.gmatch(path, "[^%.]+") do
		inst = inst and inst:FindFirstChild(part)
	end
	if not inst or not inst:IsA("ModuleScript") then
		return nil
	end
	local ok, mod = pcall(require, inst)
	return ok and mod or nil
end

return PlayerData
