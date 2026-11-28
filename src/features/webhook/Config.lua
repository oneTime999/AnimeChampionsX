local Import = ...

return {
	PlaceId = Import("src/core/Places").Raid,

	Enabled = false,
	Url = "",
	Username = "Anime Champions X - Run Logger",
	SendOnVictory = true,
	SendOnDefeat = true,
	MinInterval = 6,

	Emojis = {
		Victory = "🏆",
		Defeat = "💀",
		Arrow = "↪️",
		Duration = "⏱️",
		Wins = "🏆",
		Losses = "💀",
		Player = "👤",
		Rewards = "🎁",
		Reward = "▫️",
		Test = "✅",
	},
}
