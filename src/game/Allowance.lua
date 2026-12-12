local Import = ...
local Services = Import("src/core/Services")
local PlayerData = Import("src/game/PlayerData")

-- Raid win limits kept in the player data:
--   RaidAllowance                     normal raids, { period = unix hour, used }  limit 15 per hour
--   RaidBaseAllowances.<map>          event raids,  { period = unix day,  used }  e.g. christmas: 25 per day
local Allowance = {}

local EVENT_LIMITS = { christmas = 25 }
-- event days start at 08:00 UTC (05:00 in Brasília), as the results screen countdown shows
local EVENT_DAY_OFFSET = 8 * 3600
local HOURLY_LIMIT = 15

-- used, limit, seconds until refill; mapId is the activity's map ("christmas", "curse_city", ...)
function Allowance.Get(mapId)
	local data = PlayerData.Get()
	if not data then
		return nil
	end
	local now = Services.Workspace:GetServerTimeNow()
	local eventLimit = mapId and EVENT_LIMITS[mapId]
	local entry, span, limit, offset
	if eventLimit then
		local base = type(data.RaidBaseAllowances) == "table" and data.RaidBaseAllowances or {}
		entry, span, limit, offset = base[mapId], 86400, eventLimit, EVENT_DAY_OFFSET
	else
		entry, span, limit, offset = data.RaidAllowance, 3600, HOURLY_LIMIT, 0
	end
	local current = math.floor((now - offset) / span)
	local used = 0
	if type(entry) == "table" and (tonumber(entry.period) or -1) >= current then
		used = tonumber(entry.used) or 0
	end
	return used, limit, (current + 1) * span + offset - now
end

function Allowance.MapOf(activityId)
	return type(activityId) == "string" and string.match(activityId, "^([^/]+)") or nil
end

return Allowance
