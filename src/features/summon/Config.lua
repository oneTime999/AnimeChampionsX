return {
	AutoSummon = false,
	UseLuckBooster = false,
	-- best first; the first selected one the player owns is used
	LuckBoosters = { "ultra_luck_booster", "super_luck_booster", "luck_booster" },
	SelectedBoosters = { luck_booster = true },
	Banner = "alien",
	Currency = "candy_cane",
	Amount = 10,
	MinAmount = 1,
	MaxAmount = 40,
	Interval = 1,

	Banners = {
		{ Id = "holiday", Label = "Holiday" },
		{ Id = "alien", Label = "Alien - Blue Planet" },
		{ Id = "pirate", Label = "Pirate - Pirate Town" },
		{ Id = "ninja", Label = "Ninja - Land of Ninjas" },
		{ Id = "city", Label = "City - Curse City" },
		{ Id = "ant", Label = "Ant" },
	},

	Currencies = {
		{ Id = "candy_cane", Label = "Candy Cane" },
		{ Id = "gems", Label = "Gems" },
	},
}