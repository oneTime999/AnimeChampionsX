local Import = ...
local Services = Import("src/core/Services")
local Info = Import("src/core/Info")

local Embed = {}

local COMPONENTS_V2 = 32768
local COLOR_WIN = 5763719
local COLOR_LOSS = 15548997
local COLOR_INFO = 5793266
local INDENT = "\u{3000}\u{3000}"

local function text(content)
	return { type = 10, content = content }
end

local function separator()
	return { type = 14, divider = true, spacing = 1 }
end

local function container(color, children)
	return { type = 17, accent_color = color, components = children }
end

local function formatDuration(seconds)
	local total = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", math.floor(total / 60), total % 60)
end

local function clip(value, limit)
	if #value > limit then
		return string.sub(value, 1, limit - 3) .. "..."
	end
	return value
end

local function line(e, body)
	return INDENT .. e.Arrow .. " " .. body
end

local function rewardIcon(cfg, reward)
	-- the longest matching key wins ("holiday trait" before "trait")
	local lower = string.lower(reward)
	local best, bestLength = nil, 0
	for key, icon in pairs(cfg.RewardIcons) do
		if #key > bestLength and string.find(lower, key, 1, true) then
			best, bestLength = icon, #key
		end
	end
	return best or cfg.Emojis.Reward
end

local function groupDigits(value)
	local formatted = tostring(math.floor(value))
	local count
	repeat
		formatted, count = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return formatted
end

local function formatAmount(value)
	if value >= 1e9 then
		return string.format("%.2fB", value / 1e9)
	elseif value >= 1e6 then
		return string.format("%.2fM", value / 1e6)
	end
	return groupDigits(value)
end

local function footer()
	return "-# " .. Info.Name .. " v" .. Info.Version .. " · <t:" .. os.time() .. ":f>"
end

local STAT_LINES = {
	{ Key = "damageDealt", Label = "Damage Dealt" },
	{ Key = "damageTaken", Label = "Damage Taken" },
	{ Key = "healingDone", Label = "Healing Done" },
	{ Key = "enemiesDefeated", Label = "Enemies Defeated" },
}

function Embed.Match(cfg, match, session, resources)
	local e = cfg.Emojis
	local isWin = match.Outcome == "VICTORY"

	local total = session.Wins + session.Losses
	local winRate = total > 0 and math.floor(session.Wins / total * 100 + 0.5) or 0

	local runLines = { "-# Run" }
	if match.Duration then
		table.insert(runLines, line(e, string.format("**Duration** %s %s", e.Duration, formatDuration(match.Duration))))
	end
	if match.WinsLeft then
		table.insert(runLines, line(e, string.format("**Wins left** %s", match.WinsLeft)))
	end
	table.insert(runLines, line(e, string.format("**Session** %s %d W · %s %d L (%d%% WR)", e.Wins, session.Wins, e.Losses, session.Losses, winRate)))

	local children = {
		text("## " .. (isWin and e.Victory .. " Victory" or e.Defeat .. " Defeat")),
		text("-# Raid\n" .. INDENT .. "**" .. match.Map .. "**"),
		separator(),
		text(table.concat(runLines, "\n")),
		separator(),
	}

	if match.Stats then
		local statLines = { "-# Stats" }
		for _, stat in ipairs(STAT_LINES) do
			local value = tonumber(match.Stats[stat.Key])
			if value then
				table.insert(statLines, line(e, string.format("**%s** %s", stat.Label, formatAmount(value))))
			end
		end
		for _, mvp in ipairs(match.Mvps or {}) do
			table.insert(statLines, line(e, string.format("**%s MVP** %s · %s", mvp.Label, mvp.Name, formatAmount(mvp.Value))))
		end
		if #statLines > 1 then
			table.insert(children, text(table.concat(statLines, "\n")))
			table.insert(children, separator())
		end
	end

	if match.Team and #match.Team > 0 then
		local teamLines = { "-# Team" }
		for _, champion in ipairs(match.Team) do
			local level = champion.Level and ("Lv " .. champion.Level) or "Lv ?"
			if champion.Gained > 0 then
				level ..= string.format(" (+%d)", champion.Gained)
			end
			table.insert(teamLines, line(e, string.format("**%s** %s", champion.Name, level)))
		end
		table.insert(children, text(table.concat(teamLines, "\n")))
		table.insert(children, separator())
	end

	table.insert(children, text("-# Player\n" .. line(e, string.format("%s **Username** ||%s||", e.Player, Services.LocalPlayer.Name))))
	table.insert(children, separator())

	local rewardLines = {}
	for _, reward in ipairs(match.Rewards or {}) do
		table.insert(rewardLines, line(e, string.format("%s **%s** %s", rewardIcon(cfg, reward.Name), reward.Name, groupDigits(reward.Amount))))
	end
	if #rewardLines == 0 then
		rewardLines[1] = line(e, "No rewards")
	end
	if match.Note and match.Note ~= "" then
		table.insert(rewardLines, "-# " .. match.Note)
	end
	table.insert(children, text(clip("-# Rewards " .. e.Rewards .. "\n" .. table.concat(rewardLines, "\n"), 3800)))
	table.insert(children, separator())

	local resourceLines = {}
	for _, resource in ipairs(resources or {}) do
		table.insert(resourceLines, line(e, string.format("%s **%s** %s", rewardIcon(cfg, resource.Label), resource.Label, formatAmount(resource.Amount))))
	end
	if #resourceLines > 0 then
		local header = "-# Resources" .. (e.Resources ~= "" and " " .. e.Resources or "")
		table.insert(children, text(clip(header .. "\n" .. table.concat(resourceLines, "\n"), 3800)))
		table.insert(children, separator())
	end

	table.insert(children, text(footer()))

	return {
		username = cfg.Username,
		flags = COMPONENTS_V2,
		components = { container(isWin and COLOR_WIN or COLOR_LOSS, children) },
	}
end

local function formatUptime(seconds)
	local total = math.max(0, math.floor(seconds))
	local hours = math.floor(total / 3600)
	local minutes = math.floor(total % 3600 / 60)
	local secs = total % 60
	if hours > 0 then
		return string.format("%dh %02dm %02ds", hours, minutes, secs)
	end
	return string.format("%dm %02ds", minutes, secs)
end

local function sessionText(e, uptime, session)
	local lines = { "-# Session", line(e, string.format("**Time in server** %s %s", e.Duration, formatUptime(uptime))) }
	if session then
		if session.Wins + session.Losses > 0 then
			local total = session.Wins + session.Losses
			table.insert(lines, line(e, string.format("**Raids** %s %d W · %s %d L (%d%% WR)", e.Wins, session.Wins, e.Losses, session.Losses, math.floor(session.Wins / total * 100 + 0.5))))
		end
		if session.WinsLeft then
			table.insert(lines, line(e, "**Wins left** " .. session.WinsLeft))
		end
	end
	return table.concat(lines, "\n")
end

function Embed.Status(cfg, resources, uptime, session)
	local e = cfg.Emojis
	local lines = {}
	for _, resource in ipairs(resources) do
		local text = string.format("%s **%s** %s", rewardIcon(cfg, resource.Label), resource.Label, formatAmount(resource.Amount))
		if resource.Gained and resource.Gained ~= 0 then
			text = text .. string.format(" (%s%s)", resource.Gained > 0 and "+" or "-", formatAmount(math.abs(resource.Gained)))
		end
		table.insert(lines, line(e, text))
	end
	if #lines == 0 then
		lines[1] = line(e, "Inventory not loaded")
	end

	return {
		username = cfg.Username,
		flags = COMPONENTS_V2,
		components = {
			container(COLOR_INFO, {
				text("## " .. e.Duration .. " Status Update"),
				text("-# Player\n" .. line(e, string.format("%s **Username** ||%s||", e.Player, Services.LocalPlayer.Name))),
				separator(),
				text(sessionText(e, uptime, session)),
				separator(),
				text("-# Resources\n" .. table.concat(lines, "\n")),
				separator(),
				text(footer()),
			}),
		},
	}
end

function Embed.Tower(cfg, stats, rewards, lastFloor)
	local e = cfg.Emojis
	local floor = stats["Floor Reached"] or tostring(lastFloor)

	local rewardLines = {}
	for _, reward in ipairs(rewards) do
		table.insert(rewardLines, line(e, string.format("%s **%s** %s", rewardIcon(cfg, reward.Name), reward.Name, formatAmount(reward.Amount))))
	end
	if #rewardLines == 0 then
		rewardLines[1] = line(e, "No rewards counted")
	end

	local runLines = {
		"-# Run",
		line(e, string.format("**Floor Reached** %s", floor)),
		line(e, string.format("**Time** %s %s", e.Duration, stats["Time"] or "?")),
	}
	if stats["Enemies Defeated"] then
		table.insert(runLines, line(e, "**Enemies Defeated** " .. stats["Enemies Defeated"]))
	end
	if stats["Damage Dealt"] then
		table.insert(runLines, line(e, "**Damage Dealt** " .. stats["Damage Dealt"]))
	end

	return {
		username = cfg.Username,
		flags = COMPONENTS_V2,
		components = {
			container(COLOR_INFO, {
				text("## " .. e.Tower .. " Infinite Tower - Floor " .. floor),
				text(table.concat(runLines, "\n")),
				separator(),
				text("-# Player\n" .. line(e, string.format("%s **Username** ||%s||", e.Player, Services.LocalPlayer.Name))),
				separator(),
				text(clip("-# Rewards " .. e.Rewards .. "\n" .. table.concat(rewardLines, "\n"), 3800)),
				separator(),
				text(footer()),
			}),
		},
	}
end

-- Mentions inside a components card are shown but never notify: the ping goes out as a plain
-- message (content) right before the card
function Embed.Ping(cfg)
	return {
		username = cfg.Username,
		content = "@everyone",
		allowed_mentions = { parse = { "everyone" } },
	}
end

function Embed.Drop(cfg, name, total)
	local e = cfg.Emojis
	return {
		username = cfg.Username,
		flags = COMPONENTS_V2,
		allowed_mentions = { parse = {} },
		components = {
			container(COLOR_WIN, {
				text("## " .. rewardIcon(cfg, name) .. " New " .. name .. "!"),
				text("-# Player\n" .. line(e, string.format("%s **Username** ||%s||", e.Player, Services.LocalPlayer.Name))),
				separator(),
				text("-# Inventory\n" .. line(e, string.format("**%s** owned: %d", name, total))),
				separator(),
				text(footer()),
			}),
		},
	}
end

function Embed.Test(cfg)
	return {
		username = cfg.Username,
		flags = COMPONENTS_V2,
		components = {
			container(COLOR_INFO, {
				text("## " .. cfg.Emojis.Test .. " Webhook connected"),
				text(Info.Name .. " is ready to log your runs."),
				separator(),
				text(footer()),
			}),
		},
	}
end

return Embed
