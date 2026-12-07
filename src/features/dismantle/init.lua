local Import = ...
local Remotes = Import("src/core/Remotes")
local PlayerData = Import("src/game/PlayerData")

-- The game's own auto dismantle (applied to new summons), set with SetSetting("AutoDismantle<Rarity>", mode)
local Dismantle = {
	Name = "Dismantle",
	Enabled = false,
	Rarities = { "Rare", "Epic", "Legendary", "Mythic" },
	Modes = { "None", "Shinies", "All" },
	Selected = {},
}

function Dismantle:Init(app)
	self.App = app
end

function Dismantle.Current(rarity)
	local data = PlayerData.Get()
	local settings = data and data.Settings
	return type(settings) == "table" and settings["AutoDismantle" .. rarity] or nil
end

-- Sends only the settings that differ from what the game has
function Dismantle:Apply()
	for _, rarity in ipairs(self.Rarities) do
		local wanted = self.Enabled and (self.Selected[rarity] or "None") or "None"
		if Dismantle.Current(rarity) ~= wanted then
			Remotes.Fire("SetSetting", "AutoDismantle" .. rarity, wanted)
		end
	end
end

return Dismantle
