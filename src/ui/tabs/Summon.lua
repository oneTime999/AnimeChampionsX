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

	local tab = win:AddTab({ Title = "Summon", Icon = "sparkles" })
	local section = tab:AddSection("Auto Summon")

	section:AddDropdown("Summon_Banner", {
		Title = "Banner",
		Description = "Map banner to summon from",
		Values = labels,
		Default = labelById[cfg.Banner] or labels[1],
	}):OnChanged(function(label)
		cfg.Banner = idByLabel[label] or cfg.Banner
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
		Description = "Summons the selected amount from the banner every 1s",
		Default = cfg.AutoSummon,
	}):OnChanged(function(v)
		cfg.AutoSummon = v
	end)
end

return SummonTab
