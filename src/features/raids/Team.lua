local Import = ...
local Remotes = Import("src/core/Remotes")
local PlayerData = Import("src/game/PlayerData")
local Log = Import("src/core/Log")

-- Saved teams: SwitchTeam(n) stores the equipped champions in the current team and equips team n
-- (ActiveTeam in the player data follows)
local Team = {}

local CONFIRM_TIMEOUT = 3

function Team.Active()
	local data = PlayerData.Get()
	return data and tonumber(data.ActiveTeam) or nil
end

-- Equips team n and waits for the server to confirm; true when it is the active team
function Team.Switch(n, reason)
	n = tonumber(n)
	if not n then
		return false
	end
	if Team.Active() == n then
		return true
	end
	Log.Add("Switching to team %d (%s)", n, reason)
	Remotes.Fire("SwitchTeam", n)
	local deadline = os.clock() + CONFIRM_TIMEOUT
	while os.clock() < deadline do
		if Team.Active() == n then
			return true
		end
		task.wait(0.1)
	end
	Log.Add("Team %d was not equipped", n)
	return false
end

return Team
