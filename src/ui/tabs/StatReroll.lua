local StatRerollTab = {}

function StatRerollTab:Build(win, app, Fluent)
	local reroll = app:Get("reroll")
	if not reroll then
		return
	end
	local cfg = reroll.Config
	local PlayerData = app.Import("src/game/PlayerData")
	local Picker = app.Import("src/ui/ChampionPicker")

	local tab = win:AddTab({ Title = "Stat Reroll", Icon = "bar-chart-2" })

	local setup = tab:AddSection("Champion")
	local champion = Picker.Add(setup, "Reroll_StatChampion", reroll, function(value)
		cfg.StatChampion = value
	end)
	local info = setup:AddParagraph({ Title = "Current stats", Content = "-" })
	setup:AddButton({
		Title = "Refresh champion list",
		Callback = function()
			local count = Picker.Refresh(reroll, champion)
			Fluent:Notify({ Title = "Stat Reroll", Content = count .. " champions loaded", Duration = 3 })
		end,
	})

	local target = tab:AddSection("Target")
	local names, idByName = {}, {}
	for _, id in ipairs(reroll.Stats) do
		local name = reroll.StatNames[id]
		table.insert(names, name)
		idByName[name] = id
	end
	target:AddDropdown("Reroll_StatList", {
		Title = "Stats to improve",
		Values = names,
		Multi = true,
		Default = names,
	}):OnChanged(function(value)
		local list = {}
		for name, on in pairs(value) do
			if on and idByName[name] then
				list[idByName[name]] = true
			end
		end
		cfg.StatList = list
	end)
	target:AddDropdown("Reroll_StatTarget", {
		Title = "Minimum grade",
		Values = reroll.TargetGrades,
		Default = cfg.StatTarget,
	}):OnChanged(function(value)
		cfg.StatTarget = value or cfg.StatTarget
	end)
	target:AddToggle("Reroll_StatLocks", {
		Title = "Lock stats that reach the grade",
		Default = cfg.StatUseLocks,
	}):OnChanged(function(value)
		cfg.StatUseLocks = value
	end)

	local run = tab:AddSection("Run")
	Picker.AddRunToggle(run, Fluent, reroll, "stat")
	local status = run:AddParagraph({ Title = "Status", Content = "Idle" })

	task.spawn(function()
		local loaded = #champion.Values > 0
		while app.Running do
			if not loaded and PlayerData.Get() then
				loaded = Picker.Refresh(reroll, champion) > 0
			end
			local selected = PlayerData.Champion(reroll.FindUid(cfg.StatChampion))
			pcall(info.SetDesc, info, string.format(
				"%s\nStat Rerolls: %d  ·  Stat Locks: %d",
				reroll.DescribeStats(selected),
				PlayerData.Item("stat_reroll"),
				PlayerData.Item("stat_lock")
			))
			pcall(status.SetDesc, status, Picker.Status(reroll, "stat"))
			task.wait(1)
		end
	end)
end

return StatRerollTab
