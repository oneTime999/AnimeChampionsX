local Info = {
	Name = "Slow Hub",
	Version = "2.10.0",
	Author = "onetime.999",
	-- Users that get the new interface (Roblox usernames, lowercase)
	BetaUsers = { "z16qe2" },
}

function Info.IsBeta()
	local player = game:GetService("Players").LocalPlayer
	local name = player and string.lower(player.Name) or ""
	return table.find(Info.BetaUsers, name) ~= nil
end

return Info
