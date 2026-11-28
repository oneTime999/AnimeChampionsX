local SettingsTab = {}

function SettingsTab:Build(win, app, Fluent)
	local folder = app.Import("src/core/Info").Name
	local tab = win:AddTab({ Title = "Settings", Icon = "settings" })

	local SaveManager = Fluent.SaveManager
	local InterfaceManager = Fluent.InterfaceManager

	if InterfaceManager then
		InterfaceManager:SetLibrary(Fluent)
		InterfaceManager:SetFolder(folder)
		InterfaceManager:BuildInterfaceSection(tab)
	end

	if SaveManager then
		SaveManager:SetLibrary(Fluent)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetFolder(folder .. "/configs")
		SaveManager:BuildConfigSection(tab)
	end

	local rejoin = app:Get("rejoin")
	if rejoin then
		local session = tab:AddSection("Session")
		session:AddToggle("Rejoin_Enabled", { Title = "Auto Rejoin", Description = "Rejoins automatically when kicked or disconnected", Default = rejoin.Enabled })
			:OnChanged(function(v) rejoin.Enabled = v end)
		session:AddToggle("Rejoin_ReExecute", { Title = "Re-execute on Rejoin", Description = "Loads the script again after rejoining", Default = rejoin.ReExecute })
			:OnChanged(function(v) rejoin.ReExecute = v end)
	end

	tab:AddSection("Script"):AddButton({
		Title = "Unload script",
		Description = "Stops everything and closes the UI",
		Callback = function() app:Unload() end,
	})
end

return SettingsTab
