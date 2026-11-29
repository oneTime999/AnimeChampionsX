local Import = ...
local Services = Import("src/core/Services")

local Remotes = {}
local cache = {}
local network

local function getNetwork()
	if not network then
		network = Services.ReplicatedStorage:FindFirstChild("Network")
	end
	return network
end

function Remotes.Get(name)
	local cached = cache[name]
	if cached and cached.Parent then
		return cached
	end
	cache[name] = nil
	if network and not network.Parent then
		network = nil
	end
	local folder = getNetwork()
	local remote = folder and folder:FindFirstChild(name)
	if remote then
		cache[name] = remote
	end
	return remote
end

function Remotes.Fire(name, ...)
	local remote = Remotes.Get(name)
	if not remote then
		return false
	end
	local args = table.pack(...)
	return pcall(remote.FireServer, remote, table.unpack(args, 1, args.n))
end

function Remotes.Invoke(name, ...)
	local remote = Remotes.Get(name)
	if not remote or not remote:IsA("RemoteFunction") then
		return false
	end
	local args = table.pack(...)
	return pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n))
end

return Remotes
