return {
	AutoQuests = true,
	AutoSeasonPass = true,
	AutoMilestones = true,
	AutoDiscoveries = true,
	AutoDailyBonus = true,
	Boosters = { "damage_booster", "gold_booster", "xp_booster" },
	AutoBoosters = {},
	AutoUseBoosters = false,

	Interval = 10,
	QuestRetryDelay = 300,
	ClaimRetryDelay = 60,

	Warps = {
		{ Section = "Lobby", Id = "Summon", Label = "Summon" },
		{ Section = "Lobby", Id = "Raids", Label = "Raids" },
		{ Section = "Lobby", Id = "Tower", Label = "Tower" },
		{ Section = "Lobby", Id = "Market", Label = "Market (Merchants)" },
		{ Section = "Lobby", Id = "Leaderboards", Label = "Leaderboards" },
		{ Section = "Machines", Id = "npc:trait_reroll", Label = "Trait Machine" },
		{ Section = "Machines", Id = "npc:stats_reroll", Label = "Stat Machine" },
		{ Section = "Machines", Id = "npc:evolution", Label = "Evolution Machine" },
		{ Section = "Machines", Id = "npc:ascension", Label = "Ascension Machine" },
		{ Section = "Machines", Id = "npc:shiny_transfer", Label = "Shiny Machine" },
		{ Section = "World", Id = "WorldSpawn", Label = "Camp" },
		{ Section = "World", Id = "WorldBoss", Label = "World Boss" },
	},
}
