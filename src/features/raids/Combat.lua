local Import = ...
local Character = Import("src/core/Character")
local Packs = Import("src/game/Packs")
local Orders = Import("src/game/Orders")

local Combat = {}

function Combat.Run(raids)
	local cfg = raids:ActiveConfig()
	while raids:IsRunning() do
		cfg = raids:ActiveConfig()
		if not cfg.AutoFarm or raids.Busy or not raids:IsValidPlace() then
			task.wait(0.3)
			continue
		end

		local packId, pos = Packs.FindNearestEnemy()
		if not packId then
			task.wait(0.6)
			continue
		end

		Character.TeleportTo(pos, cfg.PositionOffset)
		task.wait(0.25)

		while cfg.AutoFarm and not raids.Busy and raids:IsRunning() and raids:IsValidPlace() and Packs.IsActive(packId) do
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
