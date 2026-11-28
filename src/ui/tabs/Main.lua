local MainTab = {}

local function splitList(text)
	local list, seen = {}, {}
	for raw in string.gmatch(text or "", "[^,\n]+") do
		local name = string.match(raw, "^%s*(.-)%s*$")
		if name ~= "" and not seen[name] then
			seen[name] = true
			table.insert(list, name)
		end
	end
	return list
end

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
	local selectedInput
	local nearby = {}

	local enemyDropdown = enemies:AddDropdown("Main_EnemyPicker", {
		Title = "Select enemies",
		Description = "Enemies found near you",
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

	enemyDropdown:OnChanged(function(value)
		if syncing or not selectedInput then
			return
		end
		local list = {}
		for name, on in pairs(value) do
			if on then
				table.insert(list, name)
			end
		end
		table.sort(list)
		selectedInput:SetValue(table.concat(list, ", "))
	end)

	selectedInput = enemies:AddInput("Main_SelectedEnemies", {
		Title = "Selected enemies (edit text)",
		Description = "Comma separated enemy names",
		Default = "",
		Finished = true,
	})
	selectedInput:OnChanged(function(text)
		farm:SetSelected(splitList(text))
		syncDropdown()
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
			selectedInput:SetValue("")
		end,
	})

	local settings = tab:AddSection("Farm Settings")
	settings:AddSlider("Main_MaxDistance", {
		Title = "Max distance (studs)",
		Default = cfg.MaxDistance,
		Min = 100,
		Max = cfg.MaxDistanceLimit,
		Rounding = 0,
		Callback = function(v)
			cfg.MaxDistance = math.clamp(tonumber(v) or cfg.MaxDistanceLimit, 100, cfg.MaxDistanceLimit)
		end,
	})
	settings:AddToggle("Main_Teleport", {
		Title = "Teleport to enemy",
		Description = "Off = only sends your units to attack",
		Default = cfg.Teleport,
	}):OnChanged(function(v)
		cfg.Teleport = v
	end)

	local tools = tab:AddSection("Tools")
	tools:AddButton({
		Title = "Copy nearest enemy info",
		Description = "Copies debug info to send for support",
		Callback = function()
			local info = Packs.DescribeNearest()
			local copied = info and type(setclipboard) == "function" and pcall(setclipboard, info)
			Fluent:Notify({
				Title = "Main",
				Content = not info and "No enemy found" or copied and "Copied to clipboard" or "Clipboard not supported",
				Duration = 4,
			})
		end,
	})

	if Fluent.SaveManager then
		Fluent.SaveManager:SetIgnoreIndexes({ "Main_EnemyPicker" })
	end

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
