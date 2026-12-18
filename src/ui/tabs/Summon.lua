local SummonTab = {}

function SummonTab:Build(win, app, Fluent)
	local summon = app:Get("summon")
	if not summon then
		return
	end
	local cfg = summon.Config

	local labels, idByLabel, labelById = {}, {}, {}
	for _, banner in ipairs(cfg.Banners) do
		table.insert(labels, banner.Label)
		idByLabel[banner.Label] = banner.Id
		labelById[banner.Id] = banner.Label
	end

	local currencyLabels, currencyIdByLabel, currencyLabelById = {}, {}, {}
	for _, currency in ipairs(cfg.Currencies) do
		table.insert(currencyLabels, currency.Label)
		currencyIdByLabel[currency.Label] = currency.Id
		currencyLabelById[currency.Id] = currency.Label
	end

	local tab = win:AddTab({ Title = "Summon", Icon = "dices" })
	local section = tab:AddSection("Auto Summon")

	section:AddDropdown("Summon_Banner", {
		Title = "Banner",
		Values = labels,
		Default = labelById[cfg.Banner] or labels[1],
	}):OnChanged(function(label)
		cfg.Banner = idByLabel[label] or cfg.Banner
	end)

	section:AddDropdown("Summon_Currency", {
		Title = "Currency (Holiday)",
		Values = currencyLabels,
		Default = currencyLabelById[cfg.Currency] or currencyLabels[1],
	}):OnChanged(function(label)
		cfg.Currency = currencyIdByLabel[label] or cfg.Currency
	end)

	section:AddSlider("Summon_Amount", {
		Title = "Amount",
		Default = cfg.Amount,
		Min = cfg.MinAmount,
		Max = cfg.MaxAmount,
		Rounding = 0,
		Callback = function(v)
			cfg.Amount = math.clamp(math.floor(tonumber(v) or cfg.Amount), cfg.MinAmount, cfg.MaxAmount)
		end,
	})

	section:AddToggle("Summon_Auto", {
		Title = "Auto Summon",
		Default = cfg.AutoSummon,
	}):OnChanged(function(v)
		cfg.AutoSummon = v
	end)

	local luck = tab:AddSection("Luck Boosters")
	local boosterNames, boosterIds = {}, {}
	for _, id in ipairs(cfg.LuckBoosters) do
		local name = string.gsub(string.gsub(id, "_", " "), "(%a)(%w*)", function(a, b) return string.upper(a) .. b end)
		table.insert(boosterNames, name)
		boosterIds[name] = id
	end
	luck:AddDropdown("Summon_Boosters", {
		Title = "Boosters (best first)",
		Values = boosterNames,
		Multi = true,
		Default = { "Luck Booster" },
	}):OnChanged(function(value)
		local set = {}
		for name, on in pairs(value) do
			if on and boosterIds[name] then
				set[boosterIds[name]] = true
			end
		end
		cfg.SelectedBoosters = set
	end)

	luck:AddToggle("Summon_LuckBooster", {
		Title = "Use Luck Boosters with Auto Summon",
		Default = cfg.UseLuckBooster,
	}):OnChanged(function(v)
		cfg.UseLuckBooster = v
	end)

end

return SummonTab