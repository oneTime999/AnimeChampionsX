local Import = ...
local Services = Import("src/core/Services")
local Info = Import("src/core/Info")

local Store = {}

local FOLDER = Info.Name
local FILE = FOLDER .. "/settings.json"
local SUPPORTED = { Toggle = true, Slider = true, Dropdown = true, Input = true, PriorityList = true }
local IGNORED = {
	MenuKeybind = true,
	Reroll_StatAuto = true,
	Reroll_TraitAuto = true,
}
local META_KEY = "__meta"
local OLD_FILES = { "raid_log.txt", "status_last_sent.txt", "last_version.txt" }
local OLD_FOLDERS = { "interface", "interface_v2", "configs" }

local meta = {}
local dirty = false
local saved = nil

local function canUseFiles()
	return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

-- The file is read once, on first use: meta values (last version, last status time) are
-- needed by the features before the interface applies the saved options
local function readFile()
	if saved then
		return saved
	end
	saved = {}
	if not canUseFiles() then
		return saved
	end
	local ok, data = pcall(function()
		if not isfile(FILE) then
			return {}
		end
		return Services.HttpService:JSONDecode(readfile(FILE))
	end)
	data = ok and type(data) == "table" and data or {}
	if type(data[META_KEY]) == "table" then
		meta = data[META_KEY]
	end
	data[META_KEY] = nil
	saved = data
	return saved
end

function Store.Load()
	return readFile()
end

function Store.GetMeta(key)
	readFile()
	return meta[key]
end

function Store.SetMeta(key, value)
	readFile()
	meta[key] = value
	dirty = true
end

-- Removes files written by older versions; only settings.json is kept
function Store.CleanOldFiles()
	pcall(function()
		for _, name in ipairs(OLD_FILES) do
			local path = FOLDER .. "/" .. name
			if isfile(path) then
				delfile(path)
			end
		end
		for _, name in ipairs(OLD_FOLDERS) do
			local path = FOLDER .. "/" .. name
			if isfolder(path) then
				delfolder(path)
			end
		end
	end)
end

local function write(data)
	if not canUseFiles() then
		return
	end
	pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(FOLDER) then
			makefolder(FOLDER)
		end
		data[META_KEY] = meta
		writefile(FILE, Services.HttpService:JSONEncode(data))
		data[META_KEY] = nil
	end)
end

local function snapshot(options)
	local data = {}
	for idx, option in pairs(options) do
		if not IGNORED[idx] and type(option) == "table" and SUPPORTED[option.Type] then
			local value = option.Value
			if option.Type == "Slider" then
				value = tonumber(value)
			end
			data[idx] = value
		end
	end
	return data
end

function Store.Apply(options, saved)
	local order = { "PriorityList", "Dropdown", "Input", "Slider", "Toggle" }
	saved[META_KEY] = nil
	for _, kind in ipairs(order) do
		for idx, value in pairs(saved) do
			local option = options[idx]
			if option and not IGNORED[idx] and option.Type == kind then
				pcall(option.SetValue, option, value)
			end
		end
	end
end

function Store.Watch(app, options)
	local last = Services.HttpService:JSONEncode(snapshot(options))
	task.spawn(function()
		while app.Running do
			task.wait(1)
			local data = snapshot(options)
			local ok, encoded = pcall(Services.HttpService.JSONEncode, Services.HttpService, data)
			if ok and (encoded ~= last or dirty) then
				last = encoded
				dirty = false
				write(data)
			end
		end
	end)
end

return Store
