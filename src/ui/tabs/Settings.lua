local SettingsTab = {}

function SettingsTab:Build(win, app, Fluent)
	local tab = win:AddTab({ Title = "Settings", Icon = "settings" })

	local SaveManager = Fluent.SaveManager
	local InterfaceManager = Fluent.InterfaceManager

	if InterfaceManager then
		InterfaceManager:SetLibrary(Fluent)
		InterfaceManager:SetFolder("AnimeChampionsX")
		InterfaceManager:BuildInterfaceSection(tab)
	end

	if SaveManager then
		SaveManager:SetLibrary(Fluent)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetFolder("AnimeChampionsX/configs")
		SaveManager:BuildConfigSection(tab)
	end

	tab:AddSection("Script"):AddButton({
		Title = "Unload script",
		Description = "Stops everything and closes the UI",
		Callback = function() app:Unload() end,
	})
end

return SettingsTab
