-- Newest first. Shown in the Updates tab.
return {
	{
		Version = "2.26.0",
		Date = "Dec 15, 2026",
		Changes = {
			"Raids: Team Swap equips the Drop Team to open the chests and the Attack Team again for the next run (Christmas too)",
		},
	},
	{
		Version = "2.25.1",
		Date = "Dec 13, 2026",
		Changes = {
			"Webhook: the @everyone for a new Ice Admiral is sent as its own message, so it really pings",
		},
	},
	{
		Version = "2.25.0",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas boss: a crystal right next to the boss is still attacked first, and a crystal that spawns while another mob is engaged takes priority",
			"Fixed: loading the script reset the game's own Auto Dismantle settings to None",
			"Fixed: the Updated notice showed on every load",
			"Stat Reroll stops when Stat Locks run out instead of rerolling the stats that already reached the grade",
			"Tower: turning off Auto Claim Floor Rewards now works even with the chest toggles on",
			"Webhook: the raid report goes out about 10s after the summary stops changing, so the Christmas Cycle returns to the lobby sooner at 25/25",
			"Webhook: no @everyone for an Ice Admiral you already had when the save loads late",
			"Status updates keep their 10 min timer between servers",
			"Raid limits and keys are read only after the save has loaded; keys come from the save instead of the inventory screen",
			"Merchants: a purchase also counts as done when the item arrives (gold drops no longer block an offer for an hour)",
		},
	},
	{
		Version = "2.24.1",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas raid: ice crystals and other mobs are attacked before the boss",
			"The team leaves the boss as soon as a crystal spawns and returns when they are dead",
		},
	},
	{
		Version = "2.24.0",
		Date = "Dec 11, 2026",
		Changes = {
			"Webhook pings @everyone when a new Ice Admiral appears in the inventory",
			"Candy Cane in the webhook Resources and status updates",
		},
	},
	{
		Version = "2.23.6",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas limit refills at 05:00 (Brasília), not 21:00: the Cycle no longer rejoins a full raid at 21:00",
		},
	},
	{
		Version = "2.23.5",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas Cycle: leaves with the same vote as the Return button (confirmed)",
		},
	},
	{
		Version = "2.23.4",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas Cycle: leaves the raid through the results screen Return instead of a plain teleport",
		},
	},
	{
		Version = "2.23.3",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas Cycle leaves only after the chests and the webhook report, never during them",
			"Christmas Cycle gives the farm mode back when turned off, and farms for a while if the event can't be joined",
			"Webhook: the outcome and session count always follow the server's final result",
		},
	},
	{
		Version = "2.23.2",
		Date = "Dec 11, 2026",
		Changes = {
			"Fixed Auto Join going to the Christmas raid by itself after the Christmas Cycle was used",
		},
	},
	{
		Version = "2.23.1",
		Date = "Dec 11, 2026",
		Changes = {
			"Webhook icons: Candy Cane, Holiday Trait Tokens and Aokiji",
		},
	},
	{
		Version = "2.23.0",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas Cycle: Christmas raid until 25/25, then farm the selected enemies in a world, back to Christmas when the limit refills",
		},
	},
	{
		Version = "2.22.1",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas raid limit (25 per day) in Wins left, the replay wait and the Raids tab",
		},
	},
	{
		Version = "2.22.0",
		Date = "Dec 11, 2026",
		Changes = {
			"New Christmas tab with its own toggles (separate from normal raids)",
			"Fixed Christmas raid stopping at Segment 2 and the webhook being sent before the end",
			"Run end is only guessed from the map when the server is silent, and dropped if the server says the run continues",
		},
	},
	{
		Version = "2.21.2",
		Date = "Dec 11, 2026",
		Changes = {
			"New Christmas cards in the priority: Brace and Overtime",
		},
	},
	{
		Version = "2.21.1",
		Date = "Dec 11, 2026",
		Changes = {
			"Summon amount up to 40",
		},
	},
	{
		Version = "2.21.0",
		Date = "Dec 11, 2026",
		Changes = {
			"Christmas raid supported (Auto Farm, cards, both chests, retry, webhook) and added to Auto Join",
			"Auto Redeem Codes (holidayupdate, delaychampions and the game's code list)",
		},
	},
	{
		Version = "2.20.0",
		Date = "Dec 7, 2026",
		Changes = {
			"New Dismantle tab: set the game's auto dismantle for each rarity (None, Shinies, All)",
			"Raids tab: session panel with wins, losses, gold and gems per hour",
			"Status webhook: raid wins/losses of the session and wins left this hour",
		},
	},
	{
		Version = "2.19.0",
		Date = "Dec 7, 2026",
		Changes = {
			"Teleports: Raids, Tower, Leaderboards, every upgrade machine, world Camp and Boss",
		},
	},
	{
		Version = "2.18.2",
		Date = "Dec 7, 2026",
		Changes = {
			"UI organized: every list is followed by its own toggle, clearer section and option names",
			"Summon: Luck Boosters in their own section; Trait Reroll has its own icon",
		},
	},
	{
		Version = "2.18.1",
		Date = "Dec 7, 2026",
		Changes = {
			"Summon: Ultra Luck Booster added (above Super)",
			"Rewards: Auto Use Boosters toggle",
		},
	},
	{
		Version = "2.18.0",
		Date = "Dec 7, 2026",
		Changes = {
			"Summon: choose which Luck Boosters to use (best first) with a toggle for Auto Summon",
			"Merchants: one Auto Buy toggle per merchant, much faster buying, works outside the lobby",
			"Rewards: auto claims work everywhere, Auto Use for damage, gold and XP boosters",
			"Faster Trait and Stat Reroll",
			"Removed Add card ID from the Cards tab",
		},
	},
	{
		Version = "2.17.1",
		Date = "Dec 7, 2026",
		Changes = {
			"Status webhook: Time in server now counts real time",
		},
	},
	{
		Version = "2.17.0",
		Date = "Dec 5, 2026",
		Changes = {
			"Removed Disable 3D Rendering (caused crashes)",
			"Low Graphics now also removes textures and materials (plain plastic) for better performance",
		},
	},
	{
		Version = "2.16.4",
		Date = "Dec 5, 2026",
		Changes = {
			"Webhook: champion levels now work with every hotbar layout",
		},
	},
	{
		Version = "2.16.3",
		Date = "Dec 5, 2026",
		Changes = {
			"Webhook: Curse Finger icon",
		},
	},
	{
		Version = "2.16.2",
		Date = "Dec 5, 2026",
		Changes = {
			"Fixed champion levels showing as \"Lv ?\" in the raid webhook",
		},
	},
	{
		Version = "2.16.1",
		Date = "Dec 5, 2026",
		Changes = {
			"Webhook option: show the team's champion levels at the end of each raid (with levels gained)",
		},
	},
	{
		Version = "2.16.0",
		Date = "Dec 5, 2026",
		Changes = {
			"Raid webhook uses the game's run summary: rewards match the Raid Completed screen (chests included)",
			"Raid webhook shows Wins left, damage, healing, enemies, clear time and MVPs",
			"Resources in the webhook are read from the player data",
		},
	},
	{
		Version = "2.15.0",
		Date = "Dec 5, 2026",
		Changes = {
			"Tabs reorganized: Stat Reroll, Trait Reroll, Merchants, Rewards and Teleports have their own tabs",
			"Merchants: choose how many of each item to buy (up to 99) for every merchant",
		},
	},
	{
		Version = "2.14.1",
		Date = "Dec 5, 2026",
		Changes = {
			"Auto Buy in the Lobby tab: Raid, Tower and Gold Merchant, with an Auto Buy toggle",
			"Selected items share the currency evenly, weekly limits respected",
		},
	},
	{
		Version = "2.13.0",
		Date = "Dec 4, 2026",
		Changes = {
			"New Champions tab: Auto Stat Reroll (minimum grade, optional locks) and Auto Trait Reroll (stop at chosen traits)",
			"New Lobby tab: auto claim quests, Champion Pass, milestones, index discoveries and daily bonus",
			"Auto use damage boosters and lobby teleports (Summon, Upgrades, Market, World Boss)",
			"Auto Summon can use Luck Boosters",
			"Raids tab shows raids used this hour; replay waits for the limit to reset",
		},
	},
	{
		Version = "2.12.0",
		Date = "Dec 4, 2026",
		Changes = {
			"Auto Raid follows the game's own events now (run end, chests, replay)",
			"Card is always voted before going to the next stage",
			"Next stage is only requested between stages, no more spam during fights",
			"Chests are found in any raid map and opened directly",
			"Replay waits for the last gold drops to be collected",
		},
	},
	{
		Version = "2.11.0",
		Date = "Dec 4, 2026",
		Changes = {
			"Performance section in Settings: Low Graphics and Disable 3D Rendering",
		},
	},
	{
		Version = "2.10.4",
		Date = "Dec 4, 2026",
		Changes = {
			"Selected tab marker aligned inside the tab on mobile",
			"More spacing between tab icons and names",
			"Removed Send status now and Check resources buttons",
		},
	},
	{
		Version = "2.10.3",
		Date = "Dec 4, 2026",
		Changes = {
			"Only one file is saved now (Slow Hub/settings.json); old extra files are removed",
		},
	},
	{
		Version = "2.10.2",
		Date = "Dec 4, 2026",
		Changes = {
			"Dropdown lists are compact and scroll instead of covering the screen",
			"Removed Raid status and Copy raid log buttons",
		},
	},
	{
		Version = "2.10.1",
		Date = "Dec 4, 2026",
		Changes = {
			"New interface released for everyone",
		},
	},
	{
		Version = "2.10.0",
		Date = "Dec 4, 2026",
		Changes = {
			"Retry keeps trying slowly when the raid limit (15/hour) blocks the replay",
			"New look: logo in the title bar, accent tab icons, numbered card priority",
		},
	},
	{
		Version = "2.9.0",
		Date = "Dec 4, 2026",
		Changes = {
			"New interface theme and Updates tab",
			"Smooth open animation",
		},
	},
	{
		Version = "2.8.0",
		Date = "Dec 4, 2026",
		Changes = {
			"Cards moved to their own tab with readable names",
			"Smaller window on mobile",
			"Solid background by default",
		},
	},
	{
		Version = "2.7.0",
		Date = "Dec 4, 2026",
		Changes = {
			"New Tower tab",
			"Infinite Tower run summary on the webhook",
			"Fire Clan and Ant Hive added to Auto Join",
			"New emojis for tower rewards",
		},
	},
	{
		Version = "2.6.0",
		Date = "Dec 4, 2026",
		Changes = {
			"Auto claim Infinite Tower floor rewards",
			"Raid logic no longer runs inside the Tower",
		},
	},
	{
		Version = "2.5.0",
		Date = "Dec 2, 2026",
		Changes = {
			"Raid Auto Join from the lobby (map + tier)",
			"Summon up to 30 per pull",
			"Ant banner added",
		},
	},
	{
		Version = "2.4.0",
		Date = "Dec 2, 2026",
		Changes = {
			"Cards are read straight from the vote screen",
			"Webhook shows the full date and time",
		},
	},
	{
		Version = "2.3.0",
		Date = "Dec 1, 2026",
		Changes = {
			"Chests tracked by ChestId every match",
			"Big chest only opened with a Raid Key",
			"One retry vote per match end",
		},
	},
	{
		Version = "2.2.0",
		Date = "Dec 1, 2026",
		Changes = {
			"Raid log with Copy raid log button",
			"Webhook includes rewards granted after retry",
		},
	},
}
