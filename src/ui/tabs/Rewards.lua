local RewardsTab = {}

function RewardsTab:Build(win, app)
	local rewards = app:Get("rewards")
	if not rewards then
		return
	end
	local cfg = rewards.Config

	local tab = win:AddTab({ Title = "Rewards", Icon = "gift" })

	local claims = tab:AddSection("Auto Claim")
	local toggles = {
		{ Id = "Rewards_Quests", Key = "AutoQuests", Title = "Auto Claim Quests" },
		{ Id = "Rewards_SeasonPass", Key = "AutoSeasonPass", Title = "Auto Claim Champion Pass" },
		{ Id = "Rewards_Milestones", Key = "AutoMilestones", Title = "Auto Claim Milestones" },
		{ Id = "Rewards_Discoveries", Key = "AutoDiscoveries", Title = "Auto Claim Index Discoveries" },
		{ Id = "Rewards_Daily", Key = "AutoDailyBonus", Title = "Auto Claim Daily Bonus" },
		{ Id = "Rewards_Codes", Key = "AutoCodes", Title = "Auto Redeem Codes" },
	}
	for _, entry in ipairs(toggles) do
		claims:AddToggle(entry.Id, { Title = entry.Title, Default = cfg[entry.Key] })
			:OnChanged(function(value)
				cfg[entry.Key] = value
			end)
	end

	local names, ids = {}, {}
	for _, id in ipairs(cfg.Boosters) do
		local name = string.gsub(string.gsub(id, "_", " "), "(%a)(%w*)", function(a, b) return string.upper(a) .. b end)
		table.insert(names, name)
		ids[name] = id
	end
	local boosters = tab:AddSection("Boosters")
	boosters:AddDropdown("Rewards_Boosters", { Title = "Boosters", Values = names, Multi = true, Default = {} })
		:OnChanged(function(value)
			local set = {}
			for name, on in pairs(value) do
				if on and ids[name] then
					set[ids[name]] = true
				end
			end
			cfg.AutoBoosters = set
		end)
	boosters:AddToggle("Rewards_AutoBoosters", { Title = "Auto Use Boosters", Default = cfg.AutoUseBoosters })
		:OnChanged(function(value)
			cfg.AutoUseBoosters = value
		end)
end

return RewardsTab
