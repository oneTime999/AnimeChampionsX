local Import = ...
local Services = Import("src/core/Services")

local ReplicatedStorage = Services.ReplicatedStorage
local UserInputService = Services.UserInputService

local GENERATION_BIT = 16777216

local Resolver = {
	GenerationBit = GENERATION_BIT,
	ReplicationState = nil,
	OrderState = nil,
	SubmitOrder = nil,
}

local RETRY_INTERVAL = 15

local visited = {}
local lastAttempt = -math.huge
local deepScanned = false

local function inspect(fn, depth)
	if depth > 8 or type(fn) ~= "function" or visited[fn] then
		return
	end
	visited[fn] = true

	if typeof(debug.info) == "function" then
		local ok, name = pcall(debug.info, fn, "n")
		if ok and name == "submitOrder" then
			Resolver.SubmitOrder = fn
		end
	end

	if typeof(debug.getupvalues) == "function" then
		local ok, upvalues = pcall(debug.getupvalues, fn)
		if ok and type(upvalues) == "table" then
			for _, value in pairs(upvalues) do
				if type(value) == "table" then
					if rawget(value, "client_ids") ~= nil then
						Resolver.ReplicationState = value
					elseif rawget(value, "ordered_at") ~= nil or rawget(value, "confirmed") ~= nil then
						Resolver.OrderState = value
					end
				elseif type(value) == "function" then
					inspect(value, depth + 1)
				end
			end
		end
	end
end

local function scanOrderService()
	local ok, service = pcall(require, ReplicatedStorage.Client.services.ClientUnitOrderService)
	if ok and type(service) == "table" then
		for _, fn in pairs(service) do
			inspect(fn, 1)
		end
	end
end

local function scanInputConnections()
	if typeof(getconnections) ~= "function" then
		return
	end
	for _, signal in ipairs({ UserInputService.InputBegan, UserInputService.InputEnded, UserInputService.TouchTapInWorld }) do
		local ok, connections = pcall(getconnections, signal)
		if ok and type(connections) == "table" then
			for _, conn in ipairs(connections) do
				if conn.Function then
					inspect(conn.Function, 1)
				end
			end
		end
	end
end

local function scanClientModules()
	local client = ReplicatedStorage:FindFirstChild("Client")
	if not client then
		return
	end
	local scanned = 0
	for _, desc in ipairs(client:GetDescendants()) do
		if desc:IsA("ModuleScript") then
			scanned += 1
			if scanned % 15 == 0 then
				task.wait()
			end
			local ok, mod = pcall(require, desc)
			if ok then
				if type(mod) == "function" then
					inspect(mod, 1)
				elseif type(mod) == "table" then
					if rawget(mod, "client_ids") ~= nil then
						Resolver.ReplicationState = mod
					else
						for _, fn in pairs(mod) do
							inspect(fn, 1)
						end
					end
				end
			end
			if Resolver.ReplicationState then
				return
			end
		end
	end
end

function Resolver.Init()
	if Resolver.ReplicationState then
		return true
	end
	if os.clock() - lastAttempt < RETRY_INTERVAL then
		return false
	end
	lastAttempt = os.clock()
	table.clear(visited)

	scanOrderService()
	if not Resolver.ReplicationState then scanInputConnections() end
	if not Resolver.ReplicationState and not deepScanned then
		deepScanned = true
		scanClientModules()
	end
	return Resolver.ReplicationState ~= nil
end

function Resolver.IsReady()
	return Resolver.ReplicationState ~= nil
end

function Resolver.ToServerId(clientId)
	if not Resolver.ReplicationState then
		Resolver.Init()
	end

	local state = Resolver.ReplicationState
	if type(state) == "table" then
		local serverIds = rawget(state, "server_ids")
		if type(serverIds) == "table" and serverIds[clientId] then
			return serverIds[clientId]
		end

		local clientIds = rawget(state, "client_ids")
		if type(clientIds) == "table" then
			for srvId, cliId in pairs(clientIds) do
				if cliId == clientId then
					return srvId
				end
			end
			local base = clientId % GENERATION_BIT
			for srvId, cliId in pairs(clientIds) do
				if type(cliId) == "number" and cliId % GENERATION_BIT == base then
					return srvId
				end
			end
		end
	end

	return clientId
end

return Resolver
