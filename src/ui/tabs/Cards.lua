local CardsTab = {}

local function formatCard(id)
	local words = {}
	for word in string.gmatch(tostring(id), "[^_]+") do
		table.insert(words, string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2))
	end
	return table.concat(words, " ")
end

function CardsTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	if not raids then
		return
	end
	local cfg = raids.Config
	local tab = win:AddTab({ Title = "Cards", Icon = "copy" })

	local cards = tab:AddSection("Card Vote")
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

	local order = cards:AddPriorityList("Raids_CardPriorityV2", {
		Title = "Card priority",
		Default = defaultOrder,
		Format = formatCard,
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
		pcall(function()
			app.Import("src/features/raids/CardScreen").Register(id)
		end)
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
end

return CardsTab
