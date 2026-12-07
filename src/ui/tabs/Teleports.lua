local TeleportsTab = {}

function TeleportsTab:Build(win, app)
	local rewards = app:Get("rewards")
	if not rewards then
		return
	end

	local tab = win:AddTab({ Title = "Teleports", Icon = "map-pin" })
	local sections = {}
	for _, warp in ipairs(rewards.Config.Warps) do
		sections[warp.Section] = sections[warp.Section] or tab:AddSection(warp.Section)
		sections[warp.Section]:AddButton({
			Title = warp.Label,
			Callback = function()
				rewards:Warp(warp.Id)
			end,
		})
	end
end

return TeleportsTab
