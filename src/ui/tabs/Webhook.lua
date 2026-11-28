local WebhookTab = {}

function WebhookTab:Build(win, app, Fluent)
	local webhook = app:Get("webhook")
	local cfg = webhook.Config
	local Http = app.Import("src/core/Http")

	local tab = win:AddTab({ Title = "Webhook", Icon = "bell" })

	local main = tab:AddSection("Discord")
	main:AddToggle("Webhook_Enabled", { Title = "Enable Webhook", Description = "Sends a message when a raid ends", Default = cfg.Enabled })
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

	tab:AddSection("Test"):AddButton({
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
