local Import = ...

return {
	PlaceId = Import("src/core/Places").Raid,

	AutoFarm = true,
	AutoStage = true,
	AutoCard = true,
	AutoRetry = true,
	AutoChest = true,
	AutoBigChest = true,
	AutoTowerClaim = true,

	-- Team Swap: the drop team opens the chests, the attack team fights
	TeamSwap = false,
	AttackTeam = 1,
	DropTeam = 2,

	NormalChestName = "World1Chest",
	RareChestName = "World1ChestRare",
	RaidKeyIds = { "challenge_key", "raid_key" },

	-- chests (seconds)
	ChestAppearWait = 12,
	RareChestWait = 3,
	PromptEnableWait = 3,

	-- stages: vote the card, then Ready
	ReadyDelay = 1,
	ReadyRetryDelay = 5,
	ManualCardTime = 10,
	DropClaimWait = 3,
	StageIdleFallback = 20,

	-- replay
	RetryAfterChestDelay = 10,
	RetryDelay = 2,
	DefeatRetryDelay = 3,
	RetryRevoteDelay = 15,
	RetryQuickVotes = 3,
	RetrySlowDelay = 60,
	RaidHourlyLimit = 15,

	-- combat
	OrderInterval = 0.6,
	RepositionDistance = 12,
	PositionOffset = Vector3.new(0, 1.5, 3),

	-- reward popups
	DismissClick = Vector2.new(0.12, 0.82),
	DismissDelay = 1.5,
	DismissRetry = 2,
	DismissMaxClicks = 5,

	CardPriority = {
		"second_wind",
		"mend",
		"triage",
		"hold_the_line",
		"brace",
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
		"overtime",
	},
}
