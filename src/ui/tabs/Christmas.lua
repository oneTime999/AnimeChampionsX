local ChristmasTab = {}

function ChristmasTab:Build(win, app)
	local raids = app:Get("raids")
	if not raids or not raids.ChristmasConfig then
		return
	end
	local cfg = raids.ChristmasConfig

	local tab = win:AddTab({ Title = "Christmas", Icon = "snowflake" })
	local toggles = {
		{ Section = "Farm", Id = "Xmas_AutoFarm", Key = "AutoFarm", Title = "Auto Farm" },
		{ Section = "Farm", Id = "Xmas_AutoChest", Key = "AutoChest", Title = "Auto Collect Chest" },
		{ Section = "Farm", Id = "Xmas_AutoBigChest", Key = "AutoBigChest", Title = "Auto Collect Free Chest" },
		{ Section = "Segments", Id = "Xmas_AutoCard", Key = "AutoCard", Title = "Auto Vote Card" },
		{ Section = "Segments", Id = "Xmas_AutoStage", Key = "AutoStage", Title = "Auto Next Segment" },
		{ Section = "Segments", Id = "Xmas_AutoRetry", Key = "AutoRetry", Title = "Auto Retry" },
	}
	local sections = {}
	for _, entry in ipairs(toggles) do
		sections[entry.Section] = sections[entry.Section] or tab:AddSection(entry.Section)
		sections[entry.Section]:AddToggle(entry.Id, { Title = entry.Title, Default = rawget(cfg, entry.Key) })
			:OnChanged(function(value)
				cfg[entry.Key] = value
			end)
	end

	local cycle = app:Get("cycle")
	if cycle then
		local names, ids = {}, {}
		for _, id in ipairs(cycle.Worlds) do
			local name = string.upper(string.sub(id, 1, 1)) .. string.sub(id, 2)
			table.insert(names, name)
			ids[name] = id
		end
		local section = tab:AddSection("Christmas Cycle")
		section:AddParagraph({
			Title = "How it works",
			Content = "Christmas raid until 25/25, then farms the enemies selected in Main (or the nearest) in the chosen world, and goes back to Christmas when the limit refills.",
		})
		section:AddDropdown("Cycle_World", {
			Title = "Farm world",
			Values = names,
			Default = "City",
		}):OnChanged(function(value)
			cycle.World = ids[value] or cycle.World
		end)
		section:AddToggle("Cycle_Enabled", { Title = "Christmas Cycle", Default = false })
			:OnChanged(function(value)
				cycle:SetEnabled(value)
			end)
	end
end

return ChristmasTab
