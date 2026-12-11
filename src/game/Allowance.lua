local Import = ...
local Services = Import("src/core/Services")
local PlayerData = Import("src/game/PlayerData")

-- Raid win limits kept in the player data:
--   RaidAllowance                     normal raids, { period = unix hour, used }  limit 15 per hour
--   RaidBaseAllowances.<map>          event raids,  { period = unix day,  used }  e.g. christmas: 25 per day
local Allowance = {}

local EVENT_LIMITS = { christmas = 25 }
local HOURLY_LIMIT = 15

-- used, limit, seconds until refill; mapId is the activity's map ("christmas", "curse_city", ...)
function Allowance.Get(mapId)
	local data = PlayerData.Get()
	if not data then
		return nil
	end
	local now = Services.Workspace:GetServerTimeNow()
	local eventLimit = mapId and EVENT_LIMITS[mapId]
	local entry, span, limit
	if eventLimit then
		local base = type(data.RaidBaseAllowances) == "table" and data.RaidBaseAllowances or {}
		entry, span, limit = base[mapId], 86400, eventLimit
	else
		entry, span, limit = data.RaidAllowance, 3600, HOURLY_LIMIT
	end
	local current = math.floor(now / span)
	local used = 0
	if type(entry) == "table" and (tonumber(entry.period) or -1) >= current then
		used = tonumber(entry.used) or 0
	end
	return used, limit, (current + 1) * span - now
end

function Allowance.MapOf(activityId)
	return type(activityId) == "string" and string.match(activityId, "^([^/]+)") or nil
end

return Allowance
