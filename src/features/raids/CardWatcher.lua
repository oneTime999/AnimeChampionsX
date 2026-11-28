local Import = ...
local Services = Import("src/core/Services")

local CardWatcher = {
	Offered = nil,
	OfferedAt = 0,
}

local MAX_AGE = 60
local hooked = setmetatable({}, { __mode = "k" })

function CardWatcher.Normalize(id)
	id = string.lower(tostring(id))
	id = string.gsub(id, "^signature:", "")
	id = string.gsub(id, "[%s%-]+", "_")
	return id
end

local function isCardLike(value)
	return type(value) == "string" and #value > 2 and #value < 48 and string.find(value, "^[%w_:%-%s]+$") ~= nil
end

local function collect(value, out, seen, depth)
	if depth > 4 then
		return
	end
	if isCardLike(value) then
		if not seen[value] then
			seen[value] = true
			table.insert(out, value)
		end
	elseif type(value) == "table" then
		for key, item in pairs(value) do
			if type(item) == "table" then
				collect(item, out, seen, depth + 1)
			elseif isCardLike(item) and (type(key) == "number" or key == "id" or key == "Id" or key == "cardId" or key == "card") then
				collect(item, out, seen, depth + 1)
			elseif isCardLike(key) and (item == true or type(item) == "number") then
				collect(key, out, seen, depth + 1)
			end
		end
	end
end

local function onOffer(...)
	local out, seen = {}, {}
	for _, value in ipairs(table.pack(...)) do
		collect(value, out, seen, 1)
	end
	if #out > 0 then
		CardWatcher.Offered = out
		CardWatcher.OfferedAt = os.clock()
	end
end

local function tryHook(app, remote)
	if hooked[remote] or not remote:IsA("RemoteEvent") then
		return
	end
	local name = string.lower(remote.Name)
	if not string.find(name, "card") or string.find(name, "vote") then
		return
	end
	hooked[remote] = true
	app:Connect(remote.OnClientEvent, onOffer)
end

function CardWatcher.Init(app)
	local network = Services.ReplicatedStorage:FindFirstChild("Network")
	if not network then
		return
	end
	for _, child in ipairs(network:GetChildren()) do
		tryHook(app, child)
	end
	app:Connect(network.ChildAdded, function(child)
		tryHook(app, child)
	end)
end

function CardWatcher.GetOffered()
	if CardWatcher.Offered and os.clock() - CardWatcher.OfferedAt <= MAX_AGE then
		return CardWatcher.Offered
	end
	return nil
end

function CardWatcher.Pick(priority)
	local offered = CardWatcher.GetOffered()
	if not offered then
		return nil
	end

	local lookup = {}
	for _, raw in ipairs(offered) do
		lookup[CardWatcher.Normalize(raw)] = raw
	end
	for _, id in ipairs(priority) do
		if lookup[CardWatcher.Normalize(id)] then
			return id
		end
	end
	return offered[1]
end

return CardWatcher
