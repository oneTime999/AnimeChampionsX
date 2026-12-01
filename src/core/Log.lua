local Import = ...
local Info = Import("src/core/Info")

local Log = {
	Lines = {},
	Max = 400,
}

local FILE = Info.Name .. "/raid_log.txt"
local started = os.clock()
local dirty = false
local writer = false

function Log.Add(fmt, ...)
	local ok, text = pcall(string.format, fmt, ...)
	if not ok then
		text = tostring(fmt)
	end
	table.insert(Log.Lines, string.format("[%s +%.1fs] %s", os.date("%H:%M:%S"), os.clock() - started, text))
	if #Log.Lines > Log.Max then
		table.remove(Log.Lines, 1)
	end
	dirty = true
end

function Log.Text()
	return table.concat(Log.Lines, "\n")
end

function Log.Start(app)
	if writer or type(writefile) ~= "function" then
		return
	end
	writer = true
	task.spawn(function()
		while app.Running do
			task.wait(3)
			if dirty then
				dirty = false
				pcall(function()
					if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(Info.Name) then
						makefolder(Info.Name)
					end
					writefile(FILE, Log.Text())
				end)
			end
		end
	end)
end

return Log
