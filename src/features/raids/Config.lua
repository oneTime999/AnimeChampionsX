local Import = ...

return {
	PlaceId = Import("src/core/Places").Raid,

	AutoFarm = true,
	AutoStage = true,
	AutoCard = true,
	AutoRetry = true,
	AutoChest = true,
	AutoBigChest = true,

	NormalChestName = "World1Chest",
	RareChestName = "World1ChestRare",
	RaidKeyIds = { "raid_key", "raidkey", "raid_keys" },
	ChestAppearWait = 8,
	EndFallbackTime = 45,
	PromptEnableWait = 3,

	OrderInterval = 0.6,
	StageCycleInterval = 1.0,
	RetryInterval = 5,
	RepositionDistance = 12,
	PositionOffset = Vector3.new(0, 1.5, 3),
	DismissClick = Vector2.new(0.12, 0.82),
	DismissDelay = 1.5,
	DismissRetry = 2,
	DismissMaxClicks = 5,

	CardPriority = {
		"second_wind",
		"giant_slayer",
		"overload",
		"quickcast",
		"elemental_fury",
		"killer_instinct",
		"showdown",
		"grievous_wounds",
		"mend",
		"double_dose",
		"no_respite",
		"hold_the_line",
		"shatter",
		"deadeye",
		"finisher",
		"behind_the_shield",
		"triage",
	},
}
