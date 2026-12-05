local ChampionsTab = {}

-- Lets a saved champion be restored even before the champion list has loaded
local function acceptUnknown(dropdown)
	local rawSetValue = dropdown.SetValue
	function dropdown:SetValue(value)
		if type(value) == "string" and not table.find(self.Values, value) then
			table.insert(self.Values, value)
		end
		return rawSetValue(self, value)
	end
end

function ChampionsTab:Build(win, app, Fluent)
	local reroll = app:Get("reroll")
	if not reroll then
		return
	end
	local cfg = reroll.Config
	local PlayerData = app.Import("src/game/PlayerData")

	local tab = win:AddTab({ Title = "Champions", Icon = "users" })
	local champions = reroll.ListChampions()

	-- Stat reroll
	local stat = tab:AddSection("Stat Reroll")
	local statChampion = stat:AddDropdown("Reroll_StatChampion", {
		Title = "Champion",
		Values = champions,
		Default = nil,
	})
	acceptUnknown(statChampion)
	statChampion:OnChanged(function(value)
		cfg.StatChampion = value
	end)

	local statNames, statIdByName = {}, {}
	for _, id in ipairs(reroll.Stats) do
		local name = reroll.StatNames[id]
		table.insert(statNames, name)
		statIdByName[name] = id
	end
	stat:AddDropdown("Reroll_StatList", {
		Title = "Stats to improve",
		Values = statNames,
		Multi = true,
		Default = statNames,
	}):OnChanged(function(value)
		local list = {}
		for name, on in pairs(value) do
			if on and statIdByName[name] then
				list[statIdByName[name]] = true
			end
		end
		cfg.StatList = list
	end)

	stat:AddDropdown("Reroll_StatTarget", {
		Title = "Minimum grade",
		Values = reroll.TargetGrades,
		Default = cfg.StatTarget,
	}):OnChanged(function(value)
		cfg.StatTarget = value or cfg.StatTarget
	end)

	stat:AddToggle("Reroll_StatLocks", {
		Title = "Lock stats that reach the grade",
		Default = cfg.StatUseLocks,
	}):OnChanged(function(value)
		cfg.StatUseLocks = value
	end)

	local statInfo = stat:AddParagraph({ Title = "Selected champion", Content = "-" })

	-- Trait reroll
	local trait = tab:AddSection("Trait Reroll")
	local traitChampion = trait:AddDropdown("Reroll_TraitChampion", {
		Title = "Champion",
		Values = champions,
		Default = nil,
	})
	acceptUnknown(traitChampion)
	traitChampion:OnChanged(function(value)
		cfg.TraitChampion = value
	end)

	trait:AddDropdown("Reroll_TraitSlot", {
		Title = "Slot",
		Values = { "1", "2" },
		Default = cfg.TraitSlot,
	}):OnChanged(function(value)
		cfg.TraitSlot = value or cfg.TraitSlot
	end)

	trait:AddDropdown("Reroll_TraitTargets", {
		Title = "Stop at traits",
		Values = reroll.TraitIds(),
		Multi = true,
		Default = {},
	}):OnChanged(function(value)
		local set = {}
		for id, on in pairs(value) do
			if on then
				set[id] = true
			end
		end
		cfg.TraitTargets = set
	end)

	trait:AddDropdown("Reroll_TraitKeep", {
		Title = "Also stop at any trait of",
		Values = reroll.KeepRarities,
		Default = cfg.TraitKeepRarity,
	}):OnChanged(function(value)
		cfg.TraitKeepRarity = value or "None"
	end)

	local traitInfo = trait:AddParagraph({ Title = "Selected champion", Content = "-" })

	-- Start / stop (not saved: a reroll only runs when started by hand)
	local statToggle, traitToggle
	local control = tab:AddSection("Run")
	statToggle = control:AddToggle("Reroll_StatAuto", { Title = "Auto Stat Reroll", Default = false })
	traitToggle = control:AddToggle("Reroll_TraitAuto", { Title = "Auto Trait Reroll", Default = false })
	local runInfo = control:AddParagraph({ Title = "Status", Content = reroll.Status })

	statToggle:OnChanged(function(value)
		if value then
			if traitToggle.Value then
				traitToggle:SetValue(false)
			end
			reroll:StartStat()
		elseif reroll.Active == "stat" then
			reroll:Stop()
			reroll.Status = "Stopped"
		end
	end)
	traitToggle:OnChanged(function(value)
		if value then
			if statToggle.Value then
				statToggle:SetValue(false)
			end
			reroll:StartTrait()
		elseif reroll.Active == "trait" then
			reroll:Stop()
			reroll.Status = "Stopped"
		end
	end)

	reroll.OnFinished = function(kind, message)
		local toggle = kind == "stat" and statToggle or traitToggle
		if toggle.Value then
			toggle:SetValue(false)
		end
		Fluent:Notify({
			Title = kind == "stat" and "Stat Reroll" or "Trait Reroll",
			Content = message,
			Duration = 8,
		})
	end

	local function refreshChampions()
		local list = reroll.ListChampions()
		for _, dropdown in ipairs({ statChampion, traitChampion }) do
			local current = dropdown.Value
			if type(current) == "string" and not table.find(list, current) then
				table.insert(list, 1, current)
			end
			pcall(dropdown.SetValues, dropdown, table.clone(list))
		end
		return #list
	end

	control:AddButton({
		Title = "Refresh champion list",
		Callback = function()
			local count = refreshChampions()
			Fluent:Notify({ Title = "Champions", Content = count .. " champions loaded", Duration = 3 })
		end,
	})

	task.spawn(function()
		local listLoaded = #champions > 0
		while app.Running do
			if not listLoaded and PlayerData.Get() then
				listLoaded = refreshChampions() > 0
			end

			local statChamp = PlayerData.Champion(reroll.FindUid(cfg.StatChampion))
			pcall(statInfo.SetDesc, statInfo, string.format(
				"%s\nStat Rerolls: %d  ·  Stat Locks: %d",
				reroll.DescribeStats(statChamp),
				PlayerData.Item("stat_reroll"),
				PlayerData.Item("stat_lock")
			))

			local traitChamp = PlayerData.Champion(reroll.FindUid(cfg.TraitChampion))
			pcall(traitInfo.SetDesc, traitInfo, string.format(
				"%s\nTrait Tokens: %d",
				reroll.DescribeTraits(traitChamp),
				PlayerData.Item("trait_tokens")
			))

			pcall(runInfo.SetDesc, runInfo, reroll.Status)
			task.wait(1)
		end
	end)
end

return ChampionsTab
