local Info = {
	Name = "Slow Hub",
	Version = "2.9.0",
	Author = "onetime.999",
	-- Users that get the new interface (Roblox usernames, lowercase)
	BetaUsers = { "do_one99" },
}

function Info.IsBeta()
	local player = game:GetService("Players").LocalPlayer
	local name = player and string.lower(player.Name) or ""
	return table.find(Info.BetaUsers, name) ~= nil
end

return Info
