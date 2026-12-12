local DismantleTab = {}

function DismantleTab:Build(win, app)
	local dismantle = app:Get("dismantle")
	if not dismantle then
		return
	end

	local tab = win:AddTab({ Title = "Dismantle", Icon = "trash-2" })
	local section = tab:AddSection("Auto Dismantle (new summons)")
	for _, rarity in ipairs(dismantle.Rarities) do
		dismantle.Selected[rarity] = dismantle.Current(rarity) or "None"
		section:AddDropdown("Dismantle_" .. rarity, {
			Title = rarity,
			Values = dismantle.Modes,
			Default = dismantle.Selected[rarity],
		}):OnChanged(function(value)
			dismantle.Selected[rarity] = value or "None"
			if dismantle.Enabled then
				task.spawn(dismantle.Apply, dismantle)
			end
		end)
	end
	-- the game's settings are only changed while the toggle is on, or when it is turned off
	-- after being on: loading the script with the toggle off leaves them as they are
	section:AddToggle("Dismantle_Auto", { Title = "Auto Dismantle", Default = false })
		:OnChanged(function(value)
			local wasEnabled = dismantle.Enabled
			dismantle.Enabled = value
			if value or wasEnabled then
				task.spawn(dismantle.Apply, dismantle)
			end
		end)
end

return DismantleTab
