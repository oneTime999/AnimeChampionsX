local RaidsTab = {}

function RaidsTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	local cfg = raids.Config
	local tab = win:AddTab({ Title = "Raids", Icon = "swords" })

	local join = app:Get("raidjoin")
	if join then
		local jcfg = join.Config
		local joinSection = tab:AddSection("Auto Join")
		local labels, idByLabel, labelById = {}, {}, {}
		for _, map in ipairs(jcfg.Maps) do
			table.insert(labels, map.Label)
			idByLabel[map.Label] = map.Id
			labelById[map.Id] = map.Label
		end
		joinSection:AddDropdown("Join_Map", { Title = "Map", Values = labels, Default = labelById[jcfg.Map] or labels[1] })
			:OnChanged(function(label) jcfg.Map = idByLabel[label] or jcfg.Map end)
		local tiers = {}
		for i = 1, jcfg.MaxTier do
			tiers[i] = tostring(i)
		end
		joinSection:AddDropdown("Join_Tier", { Title = "Tier", Values = tiers, Default = tostring(jcfg.Tier) })
			:OnChanged(function(value) jcfg.Tier = tonumber(value) or jcfg.Tier end)
		joinSection:AddToggle("Join_Auto", { Title = "Auto Join", Default = jcfg.AutoJoin })
			:OnChanged(function(v) jcfg.AutoJoin = v end)
	end

	local farm = tab:AddSection("Farm")
	farm:AddToggle("Raids_AutoFarm", { Title = "Auto Farm", Default = cfg.AutoFarm })
		:OnChanged(function(v) cfg.AutoFarm = v end)
	farm:AddToggle("Raids_AutoChest", { Title = "Auto Collect Chest", Default = cfg.AutoChest })
		:OnChanged(function(v) cfg.AutoChest = v end)
	farm:AddToggle("Raids_AutoBigChest", { Title = "Auto Collect Big Chest", Default = cfg.AutoBigChest })
		:OnChanged(function(v) cfg.AutoBigChest = v end)
	farm:AddButton({
		Title = "Raid status",
		Callback = function()
			local ok, info = pcall(function()
				return app.Import("src/features/raids/Chest").Describe(cfg, raids)
			end)
			Fluent:Notify({ Title = "Raid status", Content = "Current raid state", SubContent = ok and info or "Error", Duration = 10 })
		end,
	})

	farm:AddButton({
		Title = "Copy raid log",
		Callback = function()
			local text = app.Import("src/core/Log").Text()
			local copied = text ~= "" and type(setclipboard) == "function" and pcall(setclipboard, text)
			Fluent:Notify({
				Title = "Raid log",
				Content = copied and "Copied to clipboard" or (text == "" and "Log is empty" or "Clipboard not supported"),
				SubContent = "Also saved to Slow Hub/raid_log.txt",
				Duration = 6,
			})
		end,
	})

	local tower = tab:AddSection("Infinite Tower")
	tower:AddToggle("Tower_AutoClaim", { Title = "Auto Claim Floor Rewards", Default = cfg.AutoTowerClaim })
		:OnChanged(function(v) cfg.AutoTowerClaim = v end)

	local stage = tab:AddSection("Stages")
	stage:AddToggle("Raids_AutoStage", { Title = "Auto Next Stage", Default = cfg.AutoStage })
		:OnChanged(function(v) cfg.AutoStage = v end)
	stage:AddToggle("Raids_AutoRetry", { Title = "Auto Retry", Default = cfg.AutoRetry })
		:OnChanged(function(v) cfg.AutoRetry = v end)

	local cards = tab:AddSection("Cards")
	cards:AddToggle("Raids_AutoCard", { Title = "Auto Vote Card", Default = cfg.AutoCard })
		:OnChanged(function(v) cfg.AutoCard = v end)

	local defaultOrder = table.clone(cfg.CardPriority)

	local function withDefaults(list)
		local result, seen = {}, {}
		for _, id in ipairs(list) do
			local key = string.lower(id)
			if id ~= "" and not seen[key] then
				seen[key] = true
				table.insert(result, id)
			end
		end
		for _, id in ipairs(defaultOrder) do
			if not seen[string.lower(id)] then
				table.insert(result, id)
			end
		end
		return result
	end

	local order = cards:AddPriorityList("Raids_CardPriorityV2", {
		Title = "Card priority",
		Default = defaultOrder,
	})
	order:OnChanged(function(list)
		cfg.CardPriority = withDefaults(list)
	end)

	cards:AddInput("Raids_CardAdd", {
		Title = "Add card ID",
		Placeholder = "card_id",
		Default = "",
		Finished = true,
	}):OnChanged(function(text)
		local id = string.match(text or "", "^%s*(.-)%s*$")
		if id == "" then
			return
		end
		pcall(function()
			app.Import("src/features/raids/CardScreen").Register(id)
		end)
		local list = table.clone(order.Value)
		table.insert(list, id)
		order:SetValue(withDefaults(list))
	end)

	cards:AddButton({
		Title = "Reset order",
		Callback = function()
			order:SetValue(defaultOrder)
		end,
	})


end

return RaidsTab
