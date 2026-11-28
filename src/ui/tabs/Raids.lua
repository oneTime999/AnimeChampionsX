local RaidsTab = {}

function RaidsTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	local cfg = raids.Config
	local tab = win:AddTab({ Title = "Raids", Icon = "swords" })

	local farm = tab:AddSection("Farm")
	farm:AddToggle("Raids_AutoFarm", { Title = "Auto Farm", Description = "Teleports to and attacks the nearest pack", Default = cfg.AutoFarm })
		:OnChanged(function(v) cfg.AutoFarm = v end)
	farm:AddToggle("Raids_AutoChest", { Title = "Auto Collect Chest", Description = "Teleports to the chest, opens it and closes the rewards screen", Default = cfg.AutoChest })
		:OnChanged(function(v) cfg.AutoChest = v end)

	local stage = tab:AddSection("Stages")
	stage:AddToggle("Raids_AutoStage", { Title = "Auto Next Stage", Default = cfg.AutoStage })
		:OnChanged(function(v) cfg.AutoStage = v end)
	stage:AddToggle("Raids_AutoRetry", { Title = "Auto Retry", Default = cfg.AutoRetry })
		:OnChanged(function(v) cfg.AutoRetry = v end)

	local cards = tab:AddSection("Cards")
	cards:AddToggle("Raids_AutoCard", { Title = "Auto Vote Card", Default = cfg.AutoCard })
		:OnChanged(function(v) cfg.AutoCard = v end)

	local defaultOrder = table.clone(cfg.CardPriority)

	local orderView = cards:AddParagraph({ Title = "Priority order", Content = "" })
	local selector, priorityInput

	local function render()
		local lines = {}
		for i, id in ipairs(cfg.CardPriority) do
			lines[i] = i .. ". " .. id
		end
		pcall(function() orderView:SetDesc(table.concat(lines, "\n")) end)
	end

	local function parse(text)
		local list, seen = {}, {}
		for raw in string.gmatch(text or "", "[^,\n]+") do
			local id = string.match(raw, "^%s*(.-)%s*$")
			local key = string.lower(id)
			if id ~= "" and not seen[key] then
				seen[key] = true
				table.insert(list, id)
			end
		end
		for _, id in ipairs(defaultOrder) do
			if not seen[string.lower(id)] then
				table.insert(list, id)
			end
		end
		return list
	end

	local function commit(list)
		priorityInput:SetValue(table.concat(list, ", "))
	end

	local function move(delta, toEdge)
		local id = selector.Value
		local list = table.clone(cfg.CardPriority)
		local index = table.find(list, id)
		if not index then return end
		local target
		if toEdge then
			target = delta < 0 and 1 or #list
		else
			target = math.clamp(index + delta, 1, #list)
		end
		table.remove(list, index)
		table.insert(list, target, id)
		commit(list)
	end

	selector = cards:AddDropdown("Raids_CardSelect", {
		Title = "Selected card",
		Values = defaultOrder,
		Default = defaultOrder[1],
	})

	cards:AddButton({ Title = "Move up", Callback = function() move(-1) end })
	cards:AddButton({ Title = "Move down", Callback = function() move(1) end })
	cards:AddButton({ Title = "Move to top", Callback = function() move(-1, true) end })
	cards:AddButton({ Title = "Move to bottom", Callback = function() move(1, true) end })
	cards:AddButton({ Title = "Reset order", Callback = function() commit(defaultOrder) end })

	priorityInput = cards:AddInput("Raids_CardPriority", {
		Title = "Priority (edit text)",
		Description = "Comma separated, first = highest priority. New card IDs can be added here",
		Default = table.concat(defaultOrder, ", "),
		Finished = true,
	})
	priorityInput:OnChanged(function(text)
		cfg.CardPriority = parse(text)
		render()
		pcall(function()
			local current = selector.Value
			selector:SetValues(cfg.CardPriority)
			selector:SetValue(table.find(cfg.CardPriority, current) and current or cfg.CardPriority[1])
		end)
	end)

	if Fluent.SaveManager then
		Fluent.SaveManager:SetIgnoreIndexes({ "Raids_CardSelect" })
	end
end

return RaidsTab
