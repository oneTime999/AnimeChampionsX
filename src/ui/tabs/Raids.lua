--[[
	Aba: Raids
]]
local RaidsTab = {}

function RaidsTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	local cfg = raids.Config
	local tab = win:AddTab({ Title = "Raids", Icon = "swords" })

	-- Status
	local status = tab:AddParagraph({
		Title = "Status",
		Content = string.format("%s\nResolver: %s", raids.Status, raids:ResolverReady() and "OK" or "Fallback"),
	})
	raids:OnStatus(function(text)
		pcall(function()
			status:SetDesc(string.format("%s\nResolver: %s", text, raids:ResolverReady() and "OK" or "Fallback"))
		end)
	end)

	-- Farm
	local farm = tab:AddSection("Farm")
	farm:AddToggle("Raids_AutoFarm", { Title = "Auto Farm", Description = "Teleporta e ataca o grupo mais próximo", Default = cfg.AutoFarm })
		:OnChanged(function(v)
			cfg.AutoFarm = v
			raids:SetStatus(v and "🔎 Buscando grupos ativos..." or "Pausado")
		end)

	farm:AddSlider("Raids_OrderInterval", {
		Title = "Intervalo de ataque", Default = cfg.OrderInterval, Min = 0.1, Max = 2, Rounding = 1,
		Callback = function(v) cfg.OrderInterval = v end,
	})

	-- Etapas
	local stage = tab:AddSection("Etapas")
	stage:AddToggle("Raids_AutoStage", { Title = "Auto Próxima Etapa", Default = cfg.AutoStage })
		:OnChanged(function(v) cfg.AutoStage = v end)
	stage:AddToggle("Raids_AutoRetry", { Title = "Auto Retry", Default = cfg.AutoRetry })
		:OnChanged(function(v) cfg.AutoRetry = v end)

	-- Cartas
	local cards = tab:AddSection("Cartas")
	cards:AddToggle("Raids_AutoCard", { Title = "Auto Votar Carta", Default = cfg.AutoCard })
		:OnChanged(function(v) cfg.AutoCard = v end)

	local defaults = {}
	for _, id in ipairs(cfg.CardSelections) do defaults[id] = true end
	cards:AddDropdown("Raids_Cards", {
		Title = "Cartas preferidas", Values = cfg.AvailableCards, Multi = true, Default = defaults,
	}):OnChanged(function(value)
		local list = {}
		for id, on in pairs(value) do
			if on then table.insert(list, id) end
		end
		cfg.CardSelections = list
	end)
end

return RaidsTab
