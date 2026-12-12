local Import = ...
local Services = Import("src/core/Services")
local Remotes = Import("src/core/Remotes")
local Places = Import("src/core/Places")
local PlayerData = Import("src/game/PlayerData")
local Log = Import("src/core/Log")

-- Auto Buy. The game buys with PurchaseMerchantOffer(merchantId, offerIndex, quantity),
-- offers come from Config.MerchantCatalog.get(merchantId).offers (price per pack, optional weeklyLimit).
-- Every cycle buys the chosen amount (up to 99) of each selected offer, in the game's order.
local Merchant = {
	Name = "Merchant",
	Config = Import("src/features/merchant/Config"),
	_running = false,
}

local blocked = {}
local warpedAt = -math.huge

function Merchant:Init(app)
	self.App = app
	self:Start()
end

function Merchant:IsRunning()
	return self._running and self.App.Running
end

function Merchant.ItemName(itemId)
	local text = string.gsub(tostring(itemId), "_", " ")
	return (string.gsub(text, "(%a)(%w*)", function(first, rest)
		return string.upper(first) .. rest
	end))
end

function Merchant.Catalog(merchantId)
	local catalog = PlayerData.Module("Config.MerchantCatalog")
	if type(catalog) == "table" and type(catalog.get) == "function" then
		local ok, merchant = pcall(catalog.get, merchantId)
		if ok and type(merchant) == "table" and type(merchant.offers) == "table" then
			return merchant
		end
	end
	return Merchant.Config.Fallback[merchantId]
end

-- Item ids sold by a merchant, in the game's order
function Merchant.ItemIds(merchantId)
	local merchant = Merchant.Catalog(merchantId)
	local ids = {}
	if merchant then
		for index = 1, #merchant.offers do
			local offer = merchant.offers[index]
			if type(offer) == "table" and offer.itemId then
				table.insert(ids, tostring(offer.itemId))
			end
		end
	end
	return ids
end

local function weeklyLeft(data, merchantId, offer)
	local limit = tonumber(offer.weeklyLimit)
	if not limit then
		return math.huge
	end
	local buys = type(data.MerchantWeeklyBuys) == "table" and data.MerchantWeeklyBuys[merchantId .. ":" .. tostring(offer.itemId)] or nil
	local day = math.floor(Services.Workspace:GetServerTimeNow() / 86400)
	local week = math.floor((day - Merchant.Config.FirstMonday) / 7)
	local used = 0
	if type(buys) == "table" and tonumber(buys.week) == week then
		used = tonumber(buys.count) or 0
	end
	return math.max(0, limit - used)
end

-- Sends one purchase and waits for the currency to drop or the item to arrive (gold can go up
-- from drops at the same time); walks to the Market once if refused
function Merchant:_purchase(merchantId, currency, index, quantity, itemId)
	local key = merchantId .. ":" .. index
	for attempt = 1, 2 do
		local before = PlayerData.Item(currency)
		local itemsBefore = itemId and PlayerData.Item(itemId) or nil
		Log.Add("Buying %s #%d x%d", merchantId, index, quantity)
		Remotes.Invoke("PurchaseMerchantOffer", merchantId, index, quantity)
		local deadline = os.clock() + self.Config.ResultTimeout
		while os.clock() < deadline do
			if PlayerData.Item(currency) < before or (itemsBefore and PlayerData.Item(itemId) > itemsBefore) then
				return true
			end
			task.wait()
		end
		if attempt == 1 and game.PlaceId == Places.Lobby and os.clock() - warpedAt > 60 then
			warpedAt = os.clock()
			Remotes.Invoke("HubWarp_Request", "Market")
			task.wait(2)
		else
			break
		end
	end
	blocked[key] = os.clock() + self.Config.FailBackoff
	Log.Add("Purchase %s refused, retrying in 1h", key)
	return false
end

function Merchant:_buyFrom(data, entry)
	local cfg = self.Config
	local selected = cfg.Selected[entry.Id]
	if type(selected) ~= "table" or not next(selected) then
		return
	end
	local merchant = Merchant.Catalog(entry.Id)
	if not merchant then
		return
	end
	local currency = tostring(merchant.currencyId or entry.Currency)

	local wanted = {}
	for index = 1, #merchant.offers do
		local offer = merchant.offers[index]
		local price = type(offer) == "table" and tonumber(offer.price) or nil
		if price and price > 0 and selected[tostring(offer.itemId)] and (blocked[entry.Id .. ":" .. index] or 0) <= os.clock() then
			local left = weeklyLeft(data, entry.Id, offer)
			if left > 0 then
				table.insert(wanted, { Index = index, Price = price, Left = left, ItemId = tostring(offer.itemId) })
			end
		end
	end
	if #wanted == 0 then
		return
	end

	local budget = PlayerData.Item(currency)
	local amount = math.clamp(math.floor(tonumber(cfg.Amount[entry.Id]) or cfg.MaxQuantity), 1, cfg.MaxQuantity)

	for _, offer in ipairs(wanted) do
		if not self:IsRunning() or not cfg.Enabled[entry.Id] then
			return
		end
		local quantity = math.min(amount, math.floor(budget / offer.Price), offer.Left)
		if quantity >= 1 then
			if self:_purchase(entry.Id, currency, offer.Index, quantity, offer.ItemId) then
				budget -= quantity * offer.Price
			end
		end
	end
end

function Merchant:_loop()
	while self:IsRunning() do
		local data = PlayerData.Get()
		if data then
			for _, entry in ipairs(self.Config.Merchants) do
				if self.Config.Enabled[entry.Id] then
					pcall(self._buyFrom, self, data, entry)
				end
			end
		end
		task.wait(self.Config.Interval)
	end
end

function Merchant:Start()
	if self._running then
		return
	end
	self._running = true
	task.spawn(self._loop, self)
end

function Merchant:Stop()
	self._running = false
end

return Merchant
