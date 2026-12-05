local MerchantsTab = {}

function MerchantsTab:Build(win, app)
	local merchant = app:Get("merchant")
	if not merchant then
		return
	end
	local cfg = merchant.Config

	local tab = win:AddTab({ Title = "Merchants", Icon = "shopping-cart" })

	for _, entry in ipairs(cfg.Merchants) do
		local section = tab:AddSection(entry.Title)
		local names, idByName = {}, {}
		for _, itemId in ipairs(merchant.ItemIds(entry.Id)) do
			local name = merchant.ItemName(itemId)
			table.insert(names, name)
			idByName[name] = itemId
		end

		section:AddDropdown("Buy_" .. entry.Id, {
			Title = "Items",
			Description = "Paid with " .. entry.CurrencyName,
			Values = names,
			Multi = true,
			Default = {},
		}):OnChanged(function(value)
			local set = {}
			for name, on in pairs(value) do
				if on and idByName[name] then
					set[idByName[name]] = true
				end
			end
			cfg.Selected[entry.Id] = set
		end)

		section:AddSlider("Buy_Amount_" .. entry.Id, {
			Title = "Amount of each item",
			Default = cfg.Amount[entry.Id] or cfg.MaxQuantity,
			Min = 1,
			Max = cfg.MaxQuantity,
			Rounding = 0,
			Callback = function(value)
				cfg.Amount[entry.Id] = math.floor(value)
			end,
		})
	end

	tab:AddSection("Auto Buy (in the lobby)")
		:AddToggle("Buy_Enabled", { Title = "Auto Buy", Default = cfg.Enabled })
		:OnChanged(function(value)
			cfg.Enabled = value
		end)
end

return MerchantsTab
