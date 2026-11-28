local RaidsTab = {}

function RaidsTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	local cfg = raids.Config
	local tab = win:AddTab({ Title = "Raids", Icon = "swords" })

	local status = tab:AddParagraph({
		Title = "Status",
		Content = string.format("%s\nResolver: %s", raids.Status, raids:ResolverReady() and "OK" or "Fallback"),
	})
	raids:OnStatus(function(text)
		pcall(function()
			status:SetDesc(string.format("%s\nResolver: %s", text, raids:ResolverReady() and "OK" or "Fallback"))
		end)
	end)

	local farm = tab:AddSection("Farm")
	farm:AddToggle("Raids_AutoFarm", { Title = "Auto Farm", Description = "Teleports to and attacks the nearest pack", Default = cfg.AutoFarm })
		:OnChanged(function(v)
			cfg.AutoFarm = v
			raids:SetStatus(v and "🔎 Searching active packs..." or "Paused")
		end)

	farm:AddSlider("Raids_OrderInterval", {
		Title = "Attack interval", Default = cfg.OrderInterval, Min = 0.1, Max = 2, Rounding = 1,
		Callback = function(v) cfg.OrderInterval = v end,
	})

	local stage = tab:AddSection("Stages")
	stage:AddToggle("Raids_AutoStage", { Title = "Auto Next Stage", Default = cfg.AutoStage })
		:OnChanged(function(v) cfg.AutoStage = v end)
	stage:AddToggle("Raids_AutoRetry", { Title = "Auto Retry", Default = cfg.AutoRetry })
		:OnChanged(function(v) cfg.AutoRetry = v end)

	local cards = tab:AddSection("Cards")
	cards:AddToggle("Raids_AutoCard", { Title = "Auto Vote Card", Default = cfg.AutoCard })
		:OnChanged(function(v) cfg.AutoCard = v end)

	local defaults = {}
	for _, id in ipairs(cfg.CardSelections) do defaults[id] = true end
	cards:AddDropdown("Raids_Cards", {
		Title = "Preferred cards", Values = cfg.AvailableCards, Multi = true, Default = defaults,
	}):OnChanged(function(value)
		local list = {}
		for id, on in pairs(value) do
			if on then table.insert(list, id) end
		end
		cfg.CardSelections = list
	end)
end

return RaidsTab
