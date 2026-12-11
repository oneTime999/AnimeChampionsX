local Import = ...

return {
	PlaceId = Import("src/core/Places").Lobby,

	AutoJoin = false,
	Map = "curse_city",
	Tier = 1,
	MaxTier = 20,
	Interval = 5,

	Maps = {
		{ Id = "curse_city", Label = "Curse City" },
		{ Id = "marines", Label = "Marines" },
		{ Id = "fire_clan", Label = "Fire Clan" },
		{ Id = "ant_hive", Label = "Ant Hive" },
		{ Id = "christmas", Label = "Christmas (Event)" },
	},
}
