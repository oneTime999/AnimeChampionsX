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

	local status = tab:AddSection("Status Updates")
	status:AddToggle("Webhook_Status", {
		Title = "Send status every 10 min",
		Default = cfg.StatusEnabled,
	}):OnChanged(function(v) cfg.StatusEnabled = v end)
	status:AddButton({
		Title = "Send status now",
		Callback = function()
			local sent = webhook:SendStatus()
			Fluent:Notify({ Title = "Webhook", Content = sent and "Status sent" or "Could not send (check URL / Enable Webhook)", Duration = 5 })
		end,
	})

	local test = tab:AddSection("Test")
	local statusText = {
		no_inventory = "Inventory UI not found",
		no_grid = "Inventory found, but ItemGrid not found",
		empty = "ItemGrid found, but no items loaded (open the inventory once)",
		error = "Error while reading the inventory",
	}
	test:AddButton({
		Title = "Check resources",
		Callback = function()
			local resources, status = webhook:ReadResources()
			local lines = {}
			for _, resource in ipairs(resources) do
				table.insert(lines, resource.Label .. ": " .. tostring(resource.Amount))
			end
			Fluent:Notify({
				Title = "Resources",
				Content = #lines > 0 and (#lines .. "/" .. #cfg.Resources .. " found") or "Nothing found",
				SubContent = #lines > 0 and table.concat(lines, "\n") or (statusText[status] or "Item IDs did not match"),
				Duration = 8,
			})
		end,
	})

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
