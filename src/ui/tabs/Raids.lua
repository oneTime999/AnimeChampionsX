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
	local webhook = app:Get("webhook")
	local sessionInfo = tab:AddSection("Session"):AddParagraph({ Title = "This session", Content = "-" })
	local startedAt, startGold, startGems = os.time(), nil, nil
	local function short(n)
		local a = math.abs(n)
		if a >= 1e9 then return string.format("%.2fB", n / 1e9) end
		if a >= 1e6 then return string.format("%.2fM", n / 1e6) end
		if a >= 1e3 then return string.format("%.1fK", n / 1e3) end
		return tostring(math.floor(n))
	end
	task.spawn(function()
		while app.Running do
			local gold, gems = PlayerData.Item("gold"), PlayerData.Item("gems")
			if PlayerData.Get() and not startGold then
				startGold, startGems = gold, gems
			end
			local hours = math.max(os.time() - startedAt, 60) / 3600
			local wins = webhook and webhook.Session.Wins or 0
			local losses = webhook and webhook.Session.Losses or 0
			local gainedGold, gainedGems = gold - (startGold or gold), gems - (startGems or gems)
			pcall(sessionInfo.SetDesc, sessionInfo, string.format(
				"Raids: %d W · %d L\nGold: +%s (%s/h)\nGems: +%s (%s/h)",
				wins, losses, short(gainedGold), short(gainedGold / hours), short(gainedGems), short(gainedGems / hours)
			))
			task.wait(5)
		end
	end)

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
