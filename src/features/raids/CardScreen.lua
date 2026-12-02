local Import = ...
local Services = Import("src/core/Services")

-- Card vote screen: PlayerGui.RaidIntermission.RaidIntermission.Vote.Overlay.Cards.<card_id>
local CardScreen = {}

local CARDS_PATH = { "RaidIntermission", "RaidIntermission", "Vote", "Overlay", "Cards" }

local function isShown(gui, stop)
	local current = gui
	while current and current ~= stop do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		elseif current:IsA("ScreenGui") and not current.Enabled then
			return false
		elseif current:IsA("CanvasGroup") and current.GroupTransparency > 0.9 then
			return false
		end
		current = current.Parent
	end
	return true
end

function CardScreen.Register() end

-- Returns a list of offered card ids (in screen order), or nil when the vote screen is closed
function CardScreen.GetOffered()
	local playerGui = Services.LocalPlayer:FindFirstChild("PlayerGui")
	local cards = playerGui
	for _, name in ipairs(CARDS_PATH) do
		cards = cards and cards:FindFirstChild(name)
	end
	if not cards or not isShown(cards, playerGui) then
		return nil
	end

	local offered = {}
	for _, card in ipairs(cards:GetChildren()) do
		if card:IsA("GuiObject") and card.Visible then
			table.insert(offered, card.Name)
		end
	end
	return #offered > 0 and offered or nil
end

-- Returns the best card to vote (highest priority among the offered ones), and whether the screen is open
function CardScreen.Pick(priority)
	local offered = CardScreen.GetOffered()
	if not offered then
		return nil, false
	end
	local available = {}
	for _, id in ipairs(offered) do
		available[string.lower(id)] = id
	end
	for _, id in ipairs(priority) do
		local match = available[string.lower(id)]
		if match then
			return match, true
		end
	end
	return offered[1], true
end

return CardScreen
