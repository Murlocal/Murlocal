-- Matspreise: eigene gezielte Prüfung im Auktionshaus, sonst TSM, Auctioneer oder Auctionator.
local _, G = ...
G.FRESH = 600 -- so alt dürfen Preise für den Vollpreis höchstens sein (Sekunden)
local MIN_UNITS, SHARE, CAP, CUT = 20, 0.30, 200, 0.80

-- Fairer Marktpreis: günstigste 30 % der Menge (mindestens 20, höchstens 200 Stück), davon alles streichen,
-- was mehr als 20 % unter dem mittleren Preis liegt (Lockangebote), Rest nach Menge mitteln.
-- offers: { { Stückpreis, Menge }, ... }  ->  Preis, Stück insgesamt
function G.FairPrice(offers)
	local list, total = {}, 0
	for _, o in ipairs(offers) do
		if o[1] and o[1] > 0 and o[2] and o[2] > 0 then list[#list + 1] = o total = total + o[2] end
	end
	if total == 0 then return nil, 0 end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	local want = math.min(total, math.min(CAP, math.max(MIN_UNITS, math.floor(total * SHARE))))
	local take, left = {}, want
	for _, o in ipairs(list) do
		if left <= 0 then break end
		local n = math.min(left, o[2])
		take[#take + 1] = { o[1], n }
		left = left - n
	end
	local seen, median = 0, nil
	for _, o in ipairs(take) do
		seen = seen + o[2]
		if not median and seen >= want / 2 then median = o[1] end
	end
	local sum, n = 0, 0
	for _, o in ipairs(take) do
		if o[1] >= median * CUT then sum, n = sum + o[1] * o[2], n + o[2] end
	end
	return math.floor(sum / n + 0.5), total
end

local function tsm(id)
	if type(TSM_API) ~= "table" or not TSM_API.GetCustomPriceValue then return nil end
	local ok, v = pcall(TSM_API.GetCustomPriceValue, "dbmarket", "i:" .. id)
	return ok and G.Num(v) or nil
end
local function auctioneer(id)
	local api = type(AucAdvanced) == "table" and AucAdvanced.API
	if not (api and api.GetMarketValue) then return nil end
	local ok, v = pcall(api.GetMarketValue, "item:" .. id)
	return ok and G.Num(v) or nil
end
local function auctionator(id)
	local api = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
	if not (api and api.GetAuctionPriceByItemID) then return nil end
	local ok, v = pcall(api.GetAuctionPriceByItemID, G.NAME, id)
	return ok and G.Num(v) or nil
end
-- Preis, Quelle, Alter in Sekunden (nur bei eigener Prüfung)
function G.Price(id)
	local own = G.db.prices[id]
	local age = own and time() - own.t
	if own and own.p and age <= 6 * 3600 then return own.p, "own", age end
	local v = tsm(id) if v then return v, "TSM" end
	v = auctioneer(id) if v then return v, "Auctioneer" end
	v = auctionator(id) if v then return v, "Auctionator" end
	if own and own.p then return own.p, "own", age end
	return nil
end
function G.Age(id) local o = G.db.prices[id] return o and time() - o.t or nil end

-- Kosten der Mats für eine Verzauberung; nil, wenn ein Preis fehlt. Seelengebundene zählen nicht (stecken im Tip).
function G.MatsCost(e, qty)
	local sum = 0
	for _, m in ipairs(e.mats) do
		if not G.IsBound(m.id) then
			local p = G.Price(m.id)
			if not p then return nil end
			sum = sum + p * m.n
		end
	end
	return math.ceil(sum / 100) * 100 * (qty or 1) -- auf volle Silber, damit niemand Kupfer abzählen muss
end

---------------------------------------------------------------------------
-- Gezielte Prüfung: ein Gegenstand nach dem anderen (das Spiel erlaubt 100 Suchen pro Minute)
---------------------------------------------------------------------------
local scan -- { ids, i, waiting, sentAt, token }
G.ahOpen = false
G.On("AUCTION_HOUSE_SHOW", function() G.ahOpen = true G.Fire("CHANGED") end)

local function finish(done)
	scan = nil
	G.ClearOffers() -- Angebote rechnen mit den alten Preisen
	G.Fire("SCAN", done)
	G.Fire("CHANGED")
end
G.On("AUCTION_HOUSE_CLOSED", function() G.ahOpen = false if scan then finish(false) else G.Fire("CHANGED") end end)

local step
local function store(offers)
	local id = scan.waiting
	scan.waiting = nil
	local p, n = G.FairPrice(offers)
	G.db.prices[id] = { p = p, n = n, t = time() }
	scan.i = scan.i + 1
	G.Fire("SCAN")
	G.After(0.1, step)
end
function step()
	if not scan or scan.waiting then return end
	local id = scan.ids[scan.i]
	if not id then return finish(true) end
	local ready = C_AuctionHouse.IsThrottledMessageSystemReady
	if ready and not ready() then return G.After(0.3, step) end
	local key = C_AuctionHouse.MakeItemKey(id)
	local sorts = { { sortOrder = Enum.AuctionHouseSortOrder.Buyout, reverseSort = false } }
	scan.waiting = id
	scan.token = (scan.token or 0) + 1
	local token = scan.token
	local ok = pcall(C_AuctionHouse.SendSearchQuery, key, sorts, true)
	-- keine Antwort: einmal wiederholen, dann überspringen (Preis bleibt unbekannt)
	G.After(ok and 4 or 0.5, function()
		if scan and scan.token == token and scan.waiting == id then
			scan.waiting = nil
			if scan.retry == id then scan.i = scan.i + 1 else scan.retry = id end
			step()
		end
	end)
end
G.On("COMMODITY_SEARCH_RESULTS_UPDATED", function(id)
	if not scan or scan.waiting ~= G.Num(id) then return end
	local offers, n = {}, G.Num(C_AuctionHouse.GetNumCommoditySearchResults(id)) or 0
	if n == 0 and not C_AuctionHouse.HasFullCommoditySearchResults(id) then return end -- Antwort noch unterwegs
	for i = 1, n do
		local r = C_AuctionHouse.GetCommoditySearchResultInfo(id, i)
		if r then offers[#offers + 1] = { G.Num(r.unitPrice), G.Num(r.quantity) } end
	end
	store(offers)
end)
G.On("ITEM_SEARCH_RESULTS_UPDATED", function(key)
	if not scan or type(key) ~= "table" or scan.waiting ~= G.Num(key.itemID) then return end
	local offers, n = {}, G.Num(C_AuctionHouse.GetNumItemSearchResults(key)) or 0
	if n == 0 and not C_AuctionHouse.HasFullItemSearchResults(key) then return end
	for i = 1, n do
		local r = C_AuctionHouse.GetItemSearchResultInfo(key, i)
		local q = r and G.Num(r.quantity) or 1
		if r and G.Num(r.buyoutAmount) then offers[#offers + 1] = { r.buyoutAmount / math.max(1, q), q } end
	end
	store(offers)
end)
function G.Scan(ids)
	if not G.ahOpen or not C_AuctionHouse then G.Print(G.L.CHECK_AT_AH) return false end
	if scan or #ids == 0 then return false end
	scan = { ids = ids, i = 1 }
	G.Fire("SCAN")
	step()
	return true
end
function G.ScanProgress() if scan then return math.min(scan.i, #scan.ids), #scan.ids end end
