--[[
	Acesso centralizado aos RemoteEvents de ReplicatedStorage.Network.
]]
local Import = ...
local Services = Import("src/core/Services")
local Network = Services.ReplicatedStorage:WaitForChild("Network")

local Remotes = {}
local cache = {}

function Remotes.Get(name)
	if not cache[name] then
		cache[name] = Network:WaitForChild(name, 10)
	end
	return cache[name]
end

function Remotes.Fire(name, ...)
	local remote = Remotes.Get(name)
	if not remote then
		return false
	end
	local args = table.pack(...)
	return pcall(function()
		remote:FireServer(table.unpack(args, 1, args.n))
	end)
end

return Remotes
