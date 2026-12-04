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
	local lower = string.lower(reward)
	for key, icon in pairs(cfg.RewardIcons) do
		if string.find(lower, key, 1, true) then
			return icon
		end
	end
	return cfg.Emojis.Reward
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

function Embed.Match(cfg, match, rewards, session, resources)
	local e = cfg.Emojis
	local isWin = match.Outcome == "VICTORY"
	local map = match.MapAndTier ~= "" and match.MapAndTier or string.format("%s (%s)", match.MapId, match.GamemodeId)

	local total = session.Wins + session.Losses
	local winRate = total > 0 and math.floor(session.Wins / total * 100 + 0.5) or 0

	local merged, order = {}, {}
	for _, reward in ipairs(rewards) do
		local name = reward.Name or "Unknown"
		local amount = tonumber((string.gsub(reward.Count or "x1", "[^%d]", ""))) or 1
		if not merged[name] then
			merged[name] = 0
			table.insert(order, name)
		end
		merged[name] += amount
	end

	local rewardLines = {}
	for _, name in ipairs(order) do
		table.insert(rewardLines, line(e, string.format("%s **%s** %s", rewardIcon(cfg, name), name, groupDigits(merged[name]))))
	end
	if #rewardLines == 0 then
		rewardLines[1] = line(e, "No items shown")
	end

	local resourceLines = {}
	for _, resource in ipairs(resources or {}) do
		table.insert(resourceLines, line(e, string.format("%s **%s** %s", rewardIcon(cfg, resource.Label), resource.Label, formatAmount(resource.Amount))))
	end

	local children = {
		text("## " .. (isWin and e.Victory .. " Victory" or e.Defeat .. " Defeat")),
		text("-# Raid\n" .. INDENT .. "**" .. map .. "**"),
		separator(),
		text(table.concat({
			"-# Run",
			line(e, string.format("**Duration** %s %s", e.Duration, formatDuration(match.Duration))),
			line(e, string.format("**Session** %s %d W · %s %d L (%d%% WR)", e.Wins, session.Wins, e.Losses, session.Losses, winRate)),
		}, "\n")),
		separator(),
		text("-# Player\n" .. line(e, string.format("%s **Username** ||%s||", e.Player, Services.LocalPlayer.Name))),
		separator(),
		text(clip("-# Rewards " .. e.Rewards .. "\n" .. table.concat(rewardLines, "\n"), 3800)),
		separator(),
	}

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

function Embed.Status(cfg, resources, uptime)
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
				text("-# Session\n" .. line(e, string.format("**Time in server** %s %s", e.Duration, formatUptime(uptime)))),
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
