local Import = ...
local Services = Import("src/core/Services")

local Embed = {}

local COLOR_WIN = 5763719
local COLOR_LOSS = 15548997
local COLOR_INFO = 5793266

local function formatDuration(seconds)
	local total = math.max(0, math.floor(seconds))
	return string.format("%02dm %02ds", math.floor(total / 60), total % 60)
end

local function clip(text, limit)
	if #text > limit then
		return string.sub(text, 1, limit - 3) .. "..."
	end
	return text
end

function Embed.Match(cfg, state, results, outcome)
	local isWin = outcome == "VICTORY"
	local status = results.HeaderTitle ~= "" and results.HeaderTitle or outcome
	local map = results.MapAndTier ~= "" and results.MapAndTier or string.format("%s (%s)", state.MapId, state.GamemodeId)

	local mods = "None"
	if #state.Modifiers > 0 then
		mods = "• " .. table.concat(state.Modifiers, "\n• ")
	end

	local rewards = #results.Rewards > 0 and table.concat(results.Rewards, " | ") or "No items shown"

	return {
		username = cfg.Username,
		embeds = {
			{
				title = isWin and "🏆 MATCH COMPLETED - VICTORY!" or "💀 MATCH ENDED - DEFEAT!",
				description = string.format("**Window Status:** `%s`\n**Mode / Internal Map:** `%s` / `%s`", status, state.GamemodeId, state.MapId),
				color = isWin and COLOR_WIN or COLOR_LOSS,
				fields = {
					{ name = "🗺️ Map & Tier", value = map, inline = true },
					{ name = "📍 Stage & Final Area", value = string.format("%s (Area `%s`)", state.StageName, state.AreasText), inline = true },
					{ name = "👤 Player", value = "||" .. Services.LocalPlayer.Name .. "||", inline = true },
					{ name = "⏱️ Time", value = string.format("HUD Timer: `%s`\nRun Duration: `%s`", state.TimerText, formatDuration(os.clock() - state.StartClock)), inline = true },
					{ name = "👾 Enemies Left", value = string.format("`%s` (Wave: `%s`)", state.EnemiesText, state.WaveText), inline = true },
					{ name = "🃏 Active Cards & Modifiers", value = clip(mods, 1024), inline = false },
					{ name = "🎁 Rewards", value = clip(rewards, 1024), inline = false },
				},
				footer = { text = "Anime Champions X • " .. os.date("%m/%d/%Y %H:%M:%S") },
			},
		},
	}
end

function Embed.Test(cfg)
	return {
		username = cfg.Username,
		embeds = {
			{
				title = "✅ Webhook connected",
				description = "AnimeChampionsX is ready to log your runs.",
				color = COLOR_INFO,
				footer = { text = "Anime Champions X • " .. os.date("%m/%d/%Y %H:%M:%S") },
			},
		},
	}
end

return Embed
