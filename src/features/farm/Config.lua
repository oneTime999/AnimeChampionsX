local Import = ...

return {
	RaidPlaceId = Import("src/core/Places").Raid,

	Mode = nil,
	Selected = {},

	MaxDistance = 10000,
	MaxDistanceLimit = 10000,
	Teleport = true,

	OrderInterval = 0.6,
	RepositionDistance = 12,
	PositionOffset = Vector3.new(0, 1.5, 3),
}
