local RaidsTab = {}

function RaidsTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	local cfg = raids.Config
	local tab = win:AddTab({ Title = "Raids", Icon = "swords" })

	local status = tab:AddParagraph({
		Title = "Status",
		Content = string.format("%s\nResolver: %s", raids.Status, raids:ResolverReady() and "OK" or "Fallback"),
	})
	raids:OnStatus(function(text)
		pcall(function()
			status:SetDesc(string.format("%s\nResolver: %s", text, raids:ResolverReady() and "OK" or "Fallback"))
		end)
	end)

	local farm = tab:AddSection("Farm")
	farm:AddToggle("Raids_AutoFarm", { Title = "Auto Farm", Description = "Teleports to and attacks the nearest pack", Default = cfg.AutoFarm })
		:OnChanged(function(v)
			cfg.AutoFarm = v
			raids:SetStatus(v and "🔎 Searching active packs..." or "Paused")
		end)

	farm:AddSlider("Raids_OrderInterval", {
		Title = "Attack interval", Default = cfg.OrderInterval, Min = 0.1, Max = 2, Rounding = 1,
		Callback = function(v) cfg.OrderInterval = v end,
	})

	local stage = tab:AddSection("Stages")
	stage:AddToggle("Raids_AutoStage", { Title = "Auto Next Stage", Default = cfg.AutoStage })
		:OnChanged(function(v) cfg.AutoStage = v end)
	stage:AddToggle("Raids_AutoRetry", { Title = "Auto Retry", Default = cfg.AutoRetry })
		:OnChanged(function(v) cfg.AutoRetry = v end)

	local cards = tab:AddSection("Cards")
	cards:AddToggle("Raids_AutoCard", { Title = "Auto Vote Card", Default = cfg.AutoCard })
		:OnChanged(function(v) cfg.AutoCard = v end)

	local defaultOrder = table.clone(cfg.CardPriority)
	local known = {}
	for _, id in ipairs(defaultOrder) do known[id] = true end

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
		for id in string.gmatch(text or "", "[%w_]+") do
			id = string.lower(id)
			if known[id] and not seen[id] then
				seen[id] = true
				table.insert(list, id)
			end
		end
		for _, id in ipairs(defaultOrder) do
			if not seen[id] then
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
		Description = "Comma separated, first = highest priority",
		Default = table.concat(defaultOrder, ", "),
		Finished = true,
	})
	priorityInput:OnChanged(function(text)
		cfg.CardPriority = parse(text)
		render()
	end)

	if Fluent.SaveManager then
		Fluent.SaveManager:SetIgnoreIndexes({ "Raids_CardSelect" })
	end
end

return RaidsTab
