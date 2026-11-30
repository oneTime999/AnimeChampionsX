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

	local function withDefaults(list)
		local result, seen = {}, {}
		for _, id in ipairs(list) do
			local key = string.lower(id)
			if id ~= "" and not seen[key] then
				seen[key] = true
				table.insert(result, id)
			end
		end
		for _, id in ipairs(defaultOrder) do
			if not seen[string.lower(id)] then
				table.insert(result, id)
			end
		end
		return result
	end

	local order = cards:AddPriorityList("Raids_CardOrder", {
		Title = "Card priority",
		Description = "Use the arrows to reorder. Top = highest priority",
		Default = defaultOrder,
	})
	order:OnChanged(function(list)
		cfg.CardPriority = withDefaults(list)
	end)

	cards:AddInput("Raids_CardAdd", {
		Title = "Add card ID",
		Placeholder = "card_id",
		Default = "",
		Finished = true,
	}):OnChanged(function(text)
		local id = string.match(text or "", "^%s*(.-)%s*$")
		if id == "" then
			return
		end
		local list = table.clone(order.Value)
		table.insert(list, id)
		order:SetValue(withDefaults(list))
	end)

	cards:AddButton({
		Title = "Reset order",
		Callback = function()
			order:SetValue(defaultOrder)
		end,
	})

	if Fluent.SaveManager then
		Fluent.SaveManager:SetIgnoreIndexes({ "Raids_CardAdd" })
	end
end

return RaidsTab
