local Services = setmetatable({}, {
	__index = function(self, name)
		local service = game:GetService(name)
		rawset(self, name, service)
		return service
	end,
})

Services.LocalPlayer = Services.Players.LocalPlayer

return Services
