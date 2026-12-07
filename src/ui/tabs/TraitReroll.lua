local TraitRerollTab = {}

function TraitRerollTab:Build(win, app, Fluent)
	local reroll = app:Get("reroll")
	if not reroll then
		return
	end
	local cfg = reroll.Config
	local PlayerData = app.Import("src/game/PlayerData")
	local Picker = app.Import("src/ui/ChampionPicker")

	local tab = win:AddTab({ Title = "Trait Reroll", Icon = "shuffle" })

	local setup = tab:AddSection("Champion")
	local champion = Picker.Add(setup, "Reroll_TraitChampion", reroll, function(value)
		cfg.TraitChampion = value
	end)
	local info = setup:AddParagraph({ Title = "Current traits", Content = "-" })
	setup:AddButton({
		Title = "Refresh champion list",
		Callback = function()
			local count = Picker.Refresh(reroll, champion)
			Fluent:Notify({ Title = "Trait Reroll", Content = count .. " champions loaded", Duration = 3 })
		end,
	})

	local target = tab:AddSection("Target")
	target:AddDropdown("Reroll_TraitSlot", {
		Title = "Slot",
		Values = { "1", "2" },
		Default = cfg.TraitSlot,
	}):OnChanged(function(value)
		cfg.TraitSlot = value or cfg.TraitSlot
	end)
	target:AddDropdown("Reroll_TraitTargets", {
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
	target:AddDropdown("Reroll_TraitKeep", {
		Title = "Also stop at any trait of",
		Values = reroll.KeepRarities,
		Default = cfg.TraitKeepRarity,
	}):OnChanged(function(value)
		cfg.TraitKeepRarity = value or "None"
	end)

	local run = tab:AddSection("Run")
	Picker.AddRunToggle(run, Fluent, reroll, "trait")
	local status = run:AddParagraph({ Title = "Status", Content = "Idle" })

	task.spawn(function()
		local loaded = #champion.Values > 0
		while app.Running do
			if not loaded and PlayerData.Get() then
				loaded = Picker.Refresh(reroll, champion) > 0
			end
			local selected = PlayerData.Champion(reroll.FindUid(cfg.TraitChampion))
			pcall(info.SetDesc, info, string.format(
				"%s\nTrait Tokens: %d",
				reroll.DescribeTraits(selected),
				PlayerData.Item("trait_tokens")
			))
			pcall(status.SetDesc, status, Picker.Status(reroll, "trait"))
			task.wait(1)
		end
	end)
end

return TraitRerollTab
