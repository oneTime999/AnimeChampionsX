local WebhookTab = {}

function WebhookTab:Build(win, app, Fluent)
	local webhook = app:Get("webhook")
	local cfg = webhook.Config
	local Http = app.Import("src/core/Http")

	local tab = win:AddTab({ Title = "Webhook", Icon = "bell" })

	local main = tab:AddSection("Discord")
	main:AddToggle("Webhook_Enabled", { Title = "Enable Webhook", Default = cfg.Enabled })
		:OnChanged(function(v) cfg.Enabled = v end)

	main:AddInput("Webhook_Url", {
		Title = "Webhook URL",
		Placeholder = "https://discord.com/api/webhooks/...",
		Default = cfg.Url,
		Finished = true,
	}):OnChanged(function(text)
		cfg.Url = string.gsub(text or "", "%s", "")
	end)

	local filters = tab:AddSection("Send On")
	filters:AddToggle("Webhook_OnVictory", { Title = "Victory", Default = cfg.SendOnVictory })
		:OnChanged(function(v) cfg.SendOnVictory = v end)
	filters:AddToggle("Webhook_OnDefeat", { Title = "Defeat", Default = cfg.SendOnDefeat })
		:OnChanged(function(v) cfg.SendOnDefeat = v end)
	filters:AddToggle("Webhook_Tower", { Title = "Infinite Tower runs", Default = cfg.SendTower })
		:OnChanged(function(v)
			cfg.SendTower = v
			local option = Fluent.Options and Fluent.Options.Tower_Webhook
			if option and option.Value ~= v then
				option:SetValue(v)
			end
		end)

	tab:AddSection("Raid Report")
		:AddToggle("Webhook_ShowLevels", { Title = "Show champion levels", Default = cfg.ShowLevels })
		:OnChanged(function(v) cfg.ShowLevels = v end)

	tab:AddSection("Drops")
		:AddToggle("Webhook_PingChampions", { Title = "Ping @everyone on new Ice Admiral", Default = cfg.PingChampions })
		:OnChanged(function(v) cfg.PingChampions = v end)

	local status = tab:AddSection("Status Updates")
	status:AddToggle("Webhook_Status", {
		Title = "Send status every 10 min",
		Default = cfg.StatusEnabled,
	}):OnChanged(function(v) cfg.StatusEnabled = v end)

	local test = tab:AddSection("Test")
	test:AddButton({
		Title = "Send test message",
		Callback = function()
			local content
			if not Http.IsSupported() then
				content = "Your executor does not support HTTP requests"
			elseif cfg.Url == "" then
				content = "Set the webhook URL first"
			else
				content = webhook:SendTest() and "Test message sent" or "Failed to send test message"
			end
			Fluent:Notify({ Title = "Webhook", Content = content, Duration = 5 })
		end,
	})
end

return WebhookTab
