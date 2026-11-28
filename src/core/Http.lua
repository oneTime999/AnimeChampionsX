local Import = ...
local Services = Import("src/core/Services")

local Http = {}

local requestFn = (syn and syn.request)
	or (http and http.request)
	or http_request
	or (fluxus and fluxus.request)
	or request

function Http.IsSupported()
	return type(requestFn) == "function"
end

function Http.WithQuery(url, query)
	return url .. (string.find(url, "?", 1, true) and "&" or "?") .. query
end

function Http.PostJson(url, payload)
	if not Http.IsSupported() or type(url) ~= "string" or url == "" then
		return false
	end
	local ok, body = pcall(Services.HttpService.JSONEncode, Services.HttpService, payload)
	if not ok then
		return false
	end
	local sent, response = pcall(requestFn, {
		Url = url,
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = body,
	})
	return sent and type(response) == "table" and (response.StatusCode == nil or response.StatusCode < 300)
end

return Http
