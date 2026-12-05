local SettingsTab = {}

function SettingsTab:Build(win, app, Fluent)
	local folder = app.Import("src/core/Info").Name
	local tab = win:AddTab({ Title = "Settings", Icon = "settings" })

	local InterfaceManager = Fluent.InterfaceManager

	if InterfaceManager then
		InterfaceManager:SetLibrary(Fluent)
		InterfaceManager.FileSystemAvailable = false
		InterfaceManager.Settings.Theme = "Slow"
		InterfaceManager.Settings.Transparency = false
		InterfaceManager:BuildInterfaceSection(tab)
	end

	local performance = app:Get("performance")
	if performance then
		local perf = tab:AddSection("Performance")
		perf:AddToggle("Perf_LowGraphics", { Title = "Low Graphics", Default = false })
			:OnChanged(function(v)
				if v ~= performance.LowGraphics then
					performance:SetLowGraphics(v)
				end
			end)
		perf:AddToggle("Perf_Disable3D", { Title = "Disable 3D Rendering", Default = false })
			:OnChanged(function(v)
				if v ~= performance.Disable3D then
					performance:SetDisable3D(v)
				end
			end)
	end

	local rejoin = app:Get("rejoin")
	if rejoin then
		local session = tab:AddSection("Session")
		session:AddToggle("Rejoin_Enabled", { Title = "Auto Rejoin", Default = rejoin.Enabled })
			:OnChanged(function(v) rejoin.Enabled = v end)
		session:AddToggle("Rejoin_ReExecute", { Title = "Re-execute on Rejoin", Default = rejoin.ReExecute })
			:OnChanged(function(v) rejoin.ReExecute = v end)
	end

	tab:AddSection("Script"):AddButton({
		Title = "Unload script",
		Callback = function() app:Unload() end,
	})
end

return SettingsTab
