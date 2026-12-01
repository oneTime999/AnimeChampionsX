local Import = ...
local Services = Import("src/core/Services")
local Info = Import("src/core/Info")

local Store = {}

local FOLDER = Info.Name
local FILE = FOLDER .. "/settings.json"
local SUPPORTED = { Toggle = true, Slider = true, Dropdown = true, Input = true, PriorityList = true }
local IGNORED = {
	InterfaceTheme = true,
	AcrylicToggle = true,
	TransparentToggle = true,
	MenuKeybind = true,
	Raids_CardAdd = true,
}

local function canUseFiles()
	return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

function Store.Load()
	if not canUseFiles() then
		return {}
	end
	local ok, data = pcall(function()
		if not isfile(FILE) then
			return {}
		end
		return Services.HttpService:JSONDecode(readfile(FILE))
	end)
	return ok and type(data) == "table" and data or {}
end

local function write(data)
	if not canUseFiles() then
		return
	end
	pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(FOLDER) then
			makefolder(FOLDER)
		end
		writefile(FILE, Services.HttpService:JSONEncode(data))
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
			if ok and encoded ~= last then
				last = encoded
				write(data)
			end
		end
	end)
end

return Store
