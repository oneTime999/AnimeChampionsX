local MainTab = {}

function MainTab:Build(win, app, Fluent)
	local farm = app:Get("farm")
	if not farm then
		return
	end
	local cfg = farm.Config
	local Packs = app.Import("src/game/Packs")

	local tab = win:AddTab({ Title = "Main", Icon = "home" })

	local modes = tab:AddSection("Auto Farm")
	local nearestToggle, selectedToggle

	nearestToggle = modes:AddToggle("Main_FarmNearest", {
		Title = "Auto Farm Nearest",
		Description = "Farms the closest enemy inside the max distance",
		Default = false,
	})
	selectedToggle = modes:AddToggle("Main_FarmSelected", {
		Title = "Auto Farm Selected",
		Description = "Farms the closest enemy from your selected list",
		Default = false,
	})

	local function refreshMode()
		if nearestToggle.Value then
			farm:SetMode("nearest")
		elseif selectedToggle.Value then
			farm:SetMode("selected")
		else
			farm:SetMode(nil)
		end
	end

	nearestToggle:OnChanged(function(v)
		if v and selectedToggle.Value then
			selectedToggle:SetValue(false)
		end
		refreshMode()
	end)
	selectedToggle:OnChanged(function(v)
		if v and nearestToggle.Value then
			nearestToggle:SetValue(false)
		end
		refreshMode()
	end)

	local enemies = tab:AddSection("Enemies")
	local syncing = false
	local nearby = {}

	local enemyDropdown = enemies:AddDropdown("Main_EnemyPicker", {
		Title = "Select enemies",
		Description = "Enemies found near you (saved with your config)",
		Values = {},
		Multi = true,
		Default = {},
	})

	local function currentSelection()
		local list = {}
		for name in pairs(cfg.Selected) do
			table.insert(list, name)
		end
		table.sort(list)
		return list
	end

	local function syncDropdown()
		local values, seen = {}, {}
		for _, name in ipairs(nearby) do
			seen[name] = true
			table.insert(values, name)
		end
		for _, name in ipairs(currentSelection()) do
			if not seen[name] then
				table.insert(values, name)
			end
		end
		table.sort(values)

		syncing = true
		pcall(function()
			enemyDropdown:SetValues(values)
			enemyDropdown:SetValue(cfg.Selected)
		end)
		syncing = false
	end

	local function refreshNearby()
		nearby = Packs.ListEnemyNames(cfg.MaxDistance)
		syncDropdown()
		return #nearby
	end

	local rawSetValue = enemyDropdown.SetValue
	function enemyDropdown:SetValue(value)
		if type(value) == "table" then
			local values = self.Values
			for name, on in pairs(value) do
				if on and not table.find(values, name) then
					table.insert(values, name)
				end
			end
		end
		return rawSetValue(self, value)
	end

	enemyDropdown:OnChanged(function(value)
		if syncing then
			return
		end
		local list = {}
		for name, on in pairs(value) do
			if on then
				table.insert(list, name)
			end
		end
		farm:SetSelected(list)
	end)

	enemies:AddButton({
		Title = "Refresh enemy list",
		Description = "Scans enemies inside the max distance",
		Callback = function()
			local found = refreshNearby()
			Fluent:Notify({
				Title = "Main",
				Content = found > 0 and (found .. " enemy types found") or "No enemies found nearby",
				Duration = 4,
			})
		end,
	})

	enemies:AddButton({
		Title = "Clear selection",
		Callback = function()
			enemyDropdown:SetValue({})
		end,
	})

	task.spawn(function()
		while app.Running do
			if #nearby == 0 then
				refreshNearby()
			end
			task.wait(5)
		end
	end)
end

return MainTab
