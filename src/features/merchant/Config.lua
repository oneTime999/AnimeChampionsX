return {
	Enabled = { RaidMerchant = false, TowerMerchant = false, GoldMerchant = false },
	Selected = {
		RaidMerchant = {},
		TowerMerchant = {},
		GoldMerchant = {},
	},

	Amount = {
		RaidMerchant = 99,
		TowerMerchant = 99,
		GoldMerchant = 99,
	},

	Merchants = {
		{ Id = "RaidMerchant", Title = "Raid Merchant", Currency = "raid_medal", CurrencyName = "Raid Medals" },
		{ Id = "TowerMerchant", Title = "Tower Merchant", Currency = "tower_coin", CurrencyName = "Tower Coins" },
		{ Id = "GoldMerchant", Title = "Gold Merchant", Currency = "gold", CurrencyName = "Gold" },
	},

	-- Offers as listed by Config.MerchantCatalog, used only if the game module cannot be read
	Fallback = {
		RaidMerchant = {
			currencyId = "raid_medal",
			offers = {
				{ itemId = "trait_tokens", price = 10 },
				{ itemId = "secret_fruit", price = 500, weeklyLimit = 5 },
				{ itemId = "luck_booster", price = 100 },
				{ itemId = "shiny_token", price = 1000, weeklyLimit = 3 },
			},
		},
		TowerMerchant = {
			currencyId = "tower_coin",
			offers = {
				{ itemId = "stat_reroll", price = 10 },
				{ itemId = "stat_lock", price = 100 },
				{ itemId = "gold_booster", price = 100 },
				{ itemId = "xp_booster", price = 100 },
				{ itemId = "damage_booster", price = 100 },
			},
		},
		GoldMerchant = {
			currencyId = "gold",
			offers = {
				{ itemId = "alien_fruit", price = 100 },
				{ itemId = "pirate_fruit", price = 300 },
				{ itemId = "ninja_fruit", price = 1000 },
				{ itemId = "city_fruit", price = 2500 },
				{ itemId = "ant_fruit", price = 8000 },
			},
		},
	},

	Interval = 1,
	MaxQuantity = 99,
	ResultTimeout = 2,
	FailBackoff = 3600,
	FirstMonday = 20752,
}
