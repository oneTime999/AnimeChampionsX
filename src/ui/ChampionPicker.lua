-- Champion dropdown shared by the reroll tabs
local ChampionPicker = {}

function ChampionPicker.Add(section, id, reroll, onChanged)
	local dropdown = section:AddDropdown(id, {
		Title = "Champion",
		Values = reroll.ListChampions(),
		Default = nil,
	})

	-- a saved champion is kept even before the champion list has loaded
	local rawSetValue = dropdown.SetValue
	function dropdown:SetValue(value)
		if type(value) == "string" and not table.find(self.Values, value) then
			table.insert(self.Values, value)
		end
		return rawSetValue(self, value)
	end

	dropdown:OnChanged(onChanged)
	return dropdown
end

function ChampionPicker.Refresh(reroll, dropdown)
	local list = reroll.ListChampions()
	local current = dropdown.Value
	if type(current) == "string" and not table.find(list, current) then
		table.insert(list, 1, current)
	end
	pcall(dropdown.SetValues, dropdown, list)
	return #list
end

-- Run toggle of one reroll kind; starting it stops the other kind
function ChampionPicker.AddRunToggle(section, Fluent, reroll, kind)
	local id = kind == "stat" and "Reroll_StatAuto" or "Reroll_TraitAuto"
	local otherId = kind == "stat" and "Reroll_TraitAuto" or "Reroll_StatAuto"
	local title = kind == "stat" and "Auto Stat Reroll" or "Auto Trait Reroll"

	local toggle = section:AddToggle(id, { Title = title, Default = false })
	toggle:OnChanged(function(value)
		if value then
			local other = Fluent.Options and Fluent.Options[otherId]
			if other and other.Value then
				other:SetValue(false)
			end
			if kind == "stat" then
				reroll:StartStat()
			else
				reroll:StartTrait()
			end
		elseif reroll.Active == kind then
			reroll:Stop()
		end
	end)

	reroll.Handlers[kind] = function(message)
		if toggle.Value then
			toggle:SetValue(false)
		end
		Fluent:Notify({ Title = title, Content = message, Duration = 8 })
	end
	return toggle
end

function ChampionPicker.Status(reroll, kind)
	if reroll.Active == kind then
		return reroll.Status
	end
	return reroll.Messages[kind] or "Idle"
end

return ChampionPicker
