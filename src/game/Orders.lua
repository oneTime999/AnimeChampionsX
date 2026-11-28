local Import = ...
local Remotes = Import("src/core/Remotes")
local Resolver = Import("src/game/EntityResolver")

local Orders = {}

function Orders.Engage(clientId)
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

	if serverId == clientId and clientId < Resolver.GenerationBit then
		Remotes.Fire("EngagePack", clientId + Resolver.GenerationBit)
	end

	return serverId
end

return Orders
