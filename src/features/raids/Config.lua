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
		"mend",
		"triage",
		"hold_the_line",
		"grievous_wounds",
		"giant_slayer",
		"overload",
		"showdown",
		"killer_instinct",
		"elemental_fury",
		"behind_the_shield",
		"quickcast",
		"double_dose",
		"no_respite",
		"shatter",
		"finisher",
		"deadeye",
	},
}
