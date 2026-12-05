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
		:OnChanged(function(v)
			cfg.AutoFarm = v
			local option = Fluent.Options and Fluent.Options.Tower_AutoFarm
			if option and option.Value ~= v then
				option:SetValue(v)
			end
		end)
	farm:AddToggle("Raids_AutoChest", { Title = "Auto Collect Chest", Default = cfg.AutoChest })
		:OnChanged(function(v) cfg.AutoChest = v end)
	farm:AddToggle("Raids_AutoBigChest", { Title = "Auto Collect Big Chest", Default = cfg.AutoBigChest })
		:OnChanged(function(v) cfg.AutoBigChest = v end)


	local stage = tab:AddSection("Stages")
	stage:AddToggle("Raids_AutoStage", { Title = "Auto Next Stage", Default = cfg.AutoStage })
		:OnChanged(function(v) cfg.AutoStage = v end)
	stage:AddToggle("Raids_AutoRetry", { Title = "Auto Retry", Default = cfg.AutoRetry })
		:OnChanged(function(v) cfg.AutoRetry = v end)

	local PlayerData = app.Import("src/game/PlayerData")
	local limit = tab:AddSection("Hourly Limit"):AddParagraph({ Title = "Raids this hour", Content = "-" })
	task.spawn(function()
		while app.Running do
			local data = PlayerData.Get()
			local allowance = data and data.RaidAllowance
			local text = "Not available"
			if type(allowance) == "table" then
				local now = workspace:GetServerTimeNow()
				local period = tonumber(allowance.period) or 0
				local used = math.floor(now / 3600) > period and 0 or (tonumber(allowance.used) or 0)
				local minutes = math.ceil(((math.floor(now / 3600) + 1) * 3600 - now) / 60)
				text = string.format("%d / %d  ·  resets in %d min", used, cfg.RaidHourlyLimit, minutes)
			end
			pcall(limit.SetDesc, limit, text)
			task.wait(5)
		end
	end)
end

return RaidsTab
