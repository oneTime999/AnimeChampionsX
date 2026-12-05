local Import = ...
local Info = Import("src/core/Info")

local Log = {
	Lines = {},
	Max = 400,
}

local started = os.clock()

function Log.Add(fmt, ...)
	local ok, text = pcall(string.format, fmt, ...)
	if not ok then
		text = tostring(fmt)
	end
	table.insert(Log.Lines, string.format("[%s +%.1fs] %s", os.date("%H:%M:%S"), os.clock() - started, text))
	if #Log.Lines > Log.Max then
		table.remove(Log.Lines, 1)
	end
end

function Log.Text()
	return table.concat(Log.Lines, "\n")
end

function Log.Start()
end

return Log
