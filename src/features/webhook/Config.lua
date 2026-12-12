local Import = ...

return {
	PlaceId = Import("src/core/Places").Raid,

	Enabled = true,
	Url = "",
	Username = "Slow Hub",
	SendOnVictory = true,
	SendOnDefeat = true,
	SendTower = true,
	ShowLevels = false,
	StatusEnabled = true,
	StatusInterval = 600,
	StatusResources = {
		{ Key = "gold", Label = "Gold" },
		{ Key = "gems", Label = "Gems" },
		{ Key = "candy_cane", Label = "Candy Cane" },
	},
	FallbackTimeout = 120,

	Emojis = {
		Victory = "<:trofeu:1576003939609084027>",
		Defeat = "<:derrota:1576004141174620282>",
		Arrow = "<:seta:1576003705722114128>",
		Duration = "<:relogio:1576004209059303444>",
		Wins = "<:vitoria:1576004186875760752>",
		Losses = "<:derrota:1576004141174620282>",
		Player = "<:user:1576071379449544904>",
		Rewards = "<:presente:1576003993384124528>",
		Resources = "",
		Reward = "▫️",
		Test = "✅",
		Tower = "<:towercoin:1578527859121721355>",
	},

	Resources = {
		{ Key = "gold", Label = "Gold" },
		{ Key = "gems", Label = "Gems" },
		{ Key = "trait_tokens", Label = "Trait Tokens" },
		{ Key = "raid_medal", Label = "Raid Medals" },
		{ Key = "candy_cane", Label = "Candy Cane" },
	},

	-- a new copy of these champions in the inventory pings @everyone
	PingChampions = true,
	PingChampionIds = { "ice_admiral", "aokiji" },

	RewardIcons = {
		finger = "<:dedo:1578647240262557706>",
		["holiday trait"] = "<:rrnatal:1580605500104511498>",
		candy = "<:benga:1580095539360309408>",
		aokiji = "<:aokiji:1581047580509470841>",
		["ice admiral"] = "<:aokiji:1581047580509470841>",
		medal = "<:moedaraid1:1576004052079214682>",
		key = "<:chave:1577355405598785588>",
		["tower coin"] = "<:moedaraid2:1576071363297550446>",
		["stat lock"] = "<:statslock:1578527299769208862>",
		["stat reroll"] = "<:statsrr:1578527222812385382>",
		luck = "<:lucky:1578527384691282091>",
		voucher = "<:vale:1578538835313299496>",
		trait = "<:pooloka:1576004082919804958>",
		gem = "<:dima:1576004271147720774>",
		gold = "<:moeda:1576003972140105769>",
	},
}
