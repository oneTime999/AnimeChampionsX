local App = {
	Features = {},
	Connections = {},
	Running = true,
}

function App:Init(Import)
	self.Import = Import
	self.Services = Import("src/core/Services")
end

function App:Register(name, feature)
	if type(feature) ~= "table" then
		return nil
	end
	self.Features[name] = feature
	if type(feature.Init) == "function" then
		pcall(feature.Init, feature, self)
	end
	return feature
end

function App:Get(name)
	return self.Features[name]
end

function App:Connect(signal, fn)
	local conn = signal:Connect(fn)
	table.insert(self.Connections, conn)
	if #self.Connections > 200 then
		local alive = {}
		for _, item in ipairs(self.Connections) do
			if item.Connected then
				table.insert(alive, item)
			end
		end
		self.Connections = alive
	end
	return conn
end

function App:Unload()
	self.Running = false
	for _, feature in pairs(self.Features) do
		if type(feature.Stop) == "function" then
			pcall(feature.Stop, feature)
		end
	end
	for _, conn in ipairs(self.Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(self.Connections)
	if self.Fluent then
		pcall(function() self.Fluent:Destroy() end)
	end
end

return App
