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
