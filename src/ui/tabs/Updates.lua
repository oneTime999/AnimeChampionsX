local UpdatesTab = {}

local function bullets(changes)
	local lines = {}
	for _, change in ipairs(changes) do
		table.insert(lines, "•  " .. change)
	end
	return table.concat(lines, "\n")
end

function UpdatesTab:Build(win, app, Fluent)
	local Info = app.Import("src/core/Info")
	local Changelog = app.Import("src/core/Changelog") or {}

	local tab = win:AddTab({ Title = "Updates", Icon = "newspaper" })

	local latest = Changelog[1]
	if latest then
		local current = tab:AddSection("Latest")
		current:AddParagraph({
			Title = string.format("v%s  ·  %s", latest.Version, latest.Date),
			Content = bullets(latest.Changes),
		})
	end

	if #Changelog > 1 then
		local history = tab:AddSection("Previous")
		for index = 2, #Changelog do
			local entry = Changelog[index]
			history:AddParagraph({
				Title = string.format("v%s  ·  %s", entry.Version, entry.Date),
				Content = bullets(entry.Changes),
			})
		end
	end

	tab:AddSection("About"):AddParagraph({
		Title = Info.Name .. " v" .. Info.Version,
		Content = "Made by " .. Info.Author,
	})
end

return UpdatesTab
