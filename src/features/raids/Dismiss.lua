local Import = ...
local Input = Import("src/core/Input")
local MatchUI = Import("src/game/MatchUI")
local RewardsPopup = Import("src/game/RewardsPopup")

-- Closes reward popups (chests, tower floors) by clicking outside the panel
local Dismiss = {}

function Dismiss.Run(raids)
	local cfg = raids:ActiveConfig()
	local openSince, lastClick, clicks = nil, 0, 0
	local lastGeneration = RewardsPopup.Generation

	while raids:IsRunning() do
		cfg = raids:ActiveConfig()
		if RewardsPopup.Generation ~= lastGeneration then
			lastGeneration = RewardsPopup.Generation
			openSince, lastClick, clicks = nil, 0, 0
		end

		local wanted
		if MatchUI.IsTower() then
			wanted = cfg.AutoTowerClaim
		else
			wanted = cfg.AutoChest or cfg.AutoBigChest
		end
		if wanted and raids:IsValidPlace() and RewardsPopup.IsOpen() then
			local now = os.clock()
			openSince = openSince or now
			if now - openSince >= cfg.DismissDelay and now - lastClick >= cfg.DismissRetry and clicks < cfg.DismissMaxClicks then
				clicks += 1
				lastClick = now
				Input.Click(Input.ScreenPoint(cfg.DismissClick.X, cfg.DismissClick.Y))
			end
		else
			openSince, lastClick, clicks = nil, 0, 0
		end
		task.wait(0.2)
	end
end

return Dismiss
