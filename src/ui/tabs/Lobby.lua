local LobbyTab = {}

function LobbyTab:Build(win, app, Fluent)
	local rewards = app:Get("rewards")
	if not rewards then
		return
	end
	local cfg = rewards.Config

	local tab = win:AddTab({ Title = "Lobby", Icon = "gift" })

	local claims = tab:AddSection("Auto Claim (in the lobby)")
	local toggles = {
		{ Id = "Rewards_Quests", Key = "AutoQuests", Title = "Quests" },
		{ Id = "Rewards_SeasonPass", Key = "AutoSeasonPass", Title = "Champion Pass" },
		{ Id = "Rewards_Milestones", Key = "AutoMilestones", Title = "Milestones" },
		{ Id = "Rewards_Discoveries", Key = "AutoDiscoveries", Title = "Index Discoveries" },
		{ Id = "Rewards_Daily", Key = "AutoDailyBonus", Title = "Daily Bonus" },
	}
	for _, entry in ipairs(toggles) do
		claims:AddToggle(entry.Id, { Title = entry.Title, Default = cfg[entry.Key] })
			:OnChanged(function(value)
				cfg[entry.Key] = value
			end)
	end

	tab:AddSection("Boosters")
		:AddToggle("Rewards_DamageBooster", { Title = "Auto Use Damage Booster", Default = cfg.AutoDamageBooster })
		:OnChanged(function(value)
			cfg.AutoDamageBooster = value
		end)

	local merchant = app:Get("merchant")
	if merchant then
		local buyCfg = merchant.Config
		local buy = tab:AddSection("Auto Buy (in the lobby)")
		for _, entry in ipairs(buyCfg.Merchants) do
			local names, idByName = {}, {}
			for _, itemId in ipairs(merchant.ItemIds(entry.Id)) do
				local name = merchant.ItemName(itemId)
				table.insert(names, name)
				idByName[name] = itemId
			end
			buy:AddDropdown("Buy_" .. entry.Id, {
				Title = entry.Title,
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
				buyCfg.Selected[entry.Id] = set
			end)
		end
		for _, entry in ipairs(buyCfg.Merchants) do
			buy:AddInput("Buy_Keep_" .. entry.Currency, {
				Title = "Keep at least (" .. entry.CurrencyName .. ")",
				Default = tostring(buyCfg.Keep[entry.Currency] or 0),
				Numeric = true,
				Finished = true,
			}):OnChanged(function(text)
				buyCfg.Keep[entry.Currency] = math.max(0, tonumber(text) or 0)
			end)
		end
	end

	local warps = tab:AddSection("Teleports")
	for _, warp in ipairs(cfg.Warps) do
		warps:AddButton({
			Title = warp.Label,
			Callback = function()
				rewards:Warp(warp.Id)
			end,
		})
	end
end

return LobbyTab
