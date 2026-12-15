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

	local teams = {}
	for n = 1, 5 do
		teams[n] = "Team " .. n
	end
	local swap = tab:AddSection("Team Swap")
	swap:AddParagraph({
		Title = "How it works",
		Content = "When the raid ends, the Drop Team is equipped to open the chests. Right after, the Attack Team comes back for the next run. Works in the Christmas raid too.",
	})
	swap:AddDropdown("Raids_AttackTeam", { Title = "Attack Team", Values = teams, Default = teams[cfg.AttackTeam] })
		:OnChanged(function(v) cfg.AttackTeam = tonumber(string.match(v or "", "%d+")) or cfg.AttackTeam end)
	swap:AddDropdown("Raids_DropTeam", { Title = "Drop Team", Values = teams, Default = teams[cfg.DropTeam] })
		:OnChanged(function(v) cfg.DropTeam = tonumber(string.match(v or "", "%d+")) or cfg.DropTeam end)
	swap:AddToggle("Raids_TeamSwap", { Title = "Swap Team for Chests", Default = cfg.TeamSwap })
		:OnChanged(function(v) cfg.TeamSwap = v end)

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

	local limit = tab:AddSection("Hourly Limit"):AddParagraph({ Title = "Raid limits", Content = "-" })
	task.spawn(function()
		while app.Running do
			local Allowance = app.Import("src/game/Allowance")
			local text = "Not available"
			local used, max, refill = Allowance.Get(nil)
			if used then
				text = string.format("Raids: %d / %d  ·  refills in %d min", used, max, math.ceil(refill / 60))
				local xUsed, xMax, xRefill = Allowance.Get("christmas")
				text ..= string.format("\nChristmas: %d / %d  ·  refills in %dh %dm", xUsed, xMax, math.floor(xRefill / 3600), math.floor(xRefill % 3600 / 60))
			end
			pcall(limit.SetDesc, limit, text)
			task.wait(5)
		end
	end)
end

return RaidsTab
