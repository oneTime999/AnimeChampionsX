local TowerTab = {}

function TowerTab:Build(win, app, Fluent)
	local raids = app:Get("raids")
	if not raids then
		return
	end
	local cfg = raids.Config

	local tab = win:AddTab({ Title = "Tower", Icon = "layers" })
	local section = tab:AddSection("Infinite Tower")

	section:AddToggle("Tower_AutoFarm", { Title = "Auto Farm", Default = cfg.AutoFarm })
		:OnChanged(function(v)
			cfg.AutoFarm = v
			local option = Fluent.Options and Fluent.Options.Raids_AutoFarm
			if option and option.Value ~= v then
				option:SetValue(v)
			end
		end)

	section:AddToggle("Tower_AutoClaim", { Title = "Auto Claim Floor Rewards", Default = cfg.AutoTowerClaim })
		:OnChanged(function(v) cfg.AutoTowerClaim = v end)

	local webhook = app:Get("webhook")
	if webhook then
		local wcfg = webhook.Config
		section:AddToggle("Tower_Webhook", { Title = "Send Run Summary to Webhook", Default = wcfg.SendTower })
			:OnChanged(function(v)
				wcfg.SendTower = v
				local option = Fluent.Options and Fluent.Options.Webhook_Tower
				if option and option.Value ~= v then
					option:SetValue(v)
				end
			end)
	end
end

return TowerTab
