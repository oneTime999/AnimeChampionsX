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
		Victory = "<:trofeu:1576003939609084027>",
		Defeat = "<:derrota:1576004141174620282>",
		Arrow = "<:seta:1576003705722114128>",
		Duration = "<:relogio:1576004209059303444>",
		Wins = "<:vitoria:1576004186875760752>",
		Losses = "<:derrota:1576004141174620282>",
		Player = "👤",
		Rewards = "🎁",
		Reward = "▫️",
		Test = "✅",
	},
}
