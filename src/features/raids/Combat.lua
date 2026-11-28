--[[
	Raids / Combat: busca o pack inimigo mais próximo, posiciona e envia ordem de ataque.
]]
local Import = ...
local Character = Import("src/core/Character")
local Remotes = Import("src/core/Remotes")
local Packs = Import("src/game/Packs")
local Resolver = Import("src/game/EntityResolver")

local Combat = {}

function Combat.DispatchOrder(clientId)
	local serverId = Resolver.ToServerId(clientId)

	local orderState = Resolver.OrderState
	if type(orderState) == "table" then
		orderState.pack = nil
		orderState.confirmed = false
	end

	if type(Resolver.SubmitOrder) == "function" then
		pcall(Resolver.SubmitOrder, clientId)
	end

	Remotes.Fire("EngagePack", serverId)

	-- Fallback quando o resolver não encontrou a geração
	if serverId == clientId and clientId < Resolver.GenerationBit then
		Remotes.Fire("EngagePack", clientId + Resolver.GenerationBit)
	end

	return serverId
end

-- Loop principal. `raids` é a feature (Config, Status, IsRunning)
function Combat.Run(raids)
	local cfg = raids.Config
	while raids:IsRunning() do
		if not cfg.AutoFarm then
			task.wait(0.3)
			continue
		end

		local packId, pos = Packs.FindNearestEnemy()
		if not packId then
			raids:SetStatus("⏳ Aguardando próximo grupo...")
			task.wait(0.6)
			continue
		end

		Character.TeleportTo(pos, cfg.PositionOffset)
		task.wait(0.25)

		while cfg.AutoFarm and raids:IsRunning() and Packs.IsActive(packId) do
			local current = Packs.GetCentroid(packId)
			if current and Character.DistanceTo(current) > cfg.RepositionDistance then
				Character.TeleportTo(current, cfg.PositionOffset)
			end

			local serverId = Combat.DispatchOrder(packId)
			raids:SetStatus(string.format("🔄 Atacando grupo\nClientID: %d → ServerID: %d", packId, serverId))
			task.wait(cfg.OrderInterval)
		end

		if cfg.AutoFarm then
			raids:SetStatus(string.format("✅ Grupo %d concluído. Buscando próximo...", packId))
			task.wait(0.25)
		end
	end
end

return Combat
