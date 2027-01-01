-- Kontakte, Nachrichten, Notizbuch, Einkaufen und Kamera: nur Daten und Ablauf, die Seiten stehen in Pages.lua.
-- Kontakte sind ein privates Adressbuch auf diesem PC. Der andere erfährt nichts davon, und wir erfahren nichts heimlich über ihn:
-- "online" zeigt das Handy nur, wenn er selbst Murlocal benutzt und das freigegeben hat (G.db.visible). Nie der Ort.
local _, G = ...
local L = G.L

---------------------------------------------------------------------------
-- Namen: im Spiel "Vorname Nachname", in Links auch "Vorname-Nachname", von Fremden mit "-Realm" am Ende
---------------------------------------------------------------------------
local function key(name)
	name = G.Str(name)
	if not name then return nil end
	name = name:gsub("^%s+", ""):gsub("%s+$", "")
	local a, b = name:match("^([^%-]+)%-(.+)$")
	if a then
		local ok, realm = pcall(GetNormalizedRealmName or GetRealmName)
		realm = ok and G.Str(realm) or ""
		if a:find(" ") or b:gsub("[%s%-]", ""):lower() == realm:gsub("[%s%-]", ""):lower() then name = a else name = a .. " " .. b end
	end
	return name ~= "" and #name <= 60 and not name:find("[|~%c]") and name or nil
end
G.NameKey = key
local function contacts() G.db.contacts = G.db.contacts or {} return G.db.contacts end
function G.Contact(name)
	local k, all = key(name), contacts()
	return k and all[k], k
end
local function look(unit) -- Klasse und Stufe, soweit das Spiel sie verrät
	local _, class = UnitClass(unit)
	local level = G.Num(UnitLevel(unit))
	return G.Str(class), level and level > 0 and level or nil
end
local function classOf(guid)
	if not G.Str(guid) or type(GetPlayerInfoByGUID) ~= "function" then return nil end
	local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
	return ok and G.Str(class) or nil
end
function G.AddContact(name, unit, class)
	local c, k = G.Contact(name)
	if not k or k == key(G.UnitFull("player")) then return nil end
	if not c then
		c = { add = time() }
		contacts()[k] = c
		G.Print(L.CONTACT_ADDED:format(k))
	end
	c.c = class or c.c
	if unit then
		local cl, lv = look(unit)
		c.c, c.l, c.t = cl or c.c, lv or c.l, time()
	end
	local m = G.db.msgs and G.db.msgs[k]
	c.c = c.c or m and m.c or nil
	G.Fire("CHANGED")
	return k
end
function G.RemoveContact(name)
	local c, k = G.Contact(name)
	if not c then return end
	contacts()[k] = nil
	G.Print(L.CONTACT_GONE:format(k))
	G.Fire("CHANGED")
end
local function see(unit) -- einem Kontakt selbst begegnet: Stufe und "zuletzt gesehen" auffrischen
	if not G.db or not next(contacts()) then return end
	local ok, yes = pcall(UnitIsPlayer, unit)
	if not ok or G.Plain(yes) ~= true then return end
	local c = G.Contact(G.UnitFull(unit))
	if not c then return end
	local cl, lv = look(unit)
	c.c, c.l, c.t = cl or c.c, lv or c.l, time()
end
G.On("PLAYER_TARGET_CHANGED", function() see("target") end)
G.On("UPDATE_MOUSEOVER_UNIT", function() see("mouseover") end)
G.On("TRADE_SHOW", function() see("NPC") end)
G.On("GROUP_ROSTER_UPDATE", function() for i = 1, 4 do see("party" .. i) end end)
function G.ClassName(token) return token and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token] or token:sub(1, 1) .. token:sub(2):lower()) or nil end

-- Rechtsklick auf einen Spieler oder einen Namen im Chat
local function entry(_, root, data)
	if not G.db or type(data) ~= "table" then return end
	local unit = G.Str(data.unit)
	if unit then
		local ok, yes = pcall(UnitIsPlayer, unit)
		if not ok or G.Plain(yes) ~= true then return end
	end
	local name = unit and G.UnitFull(unit) or data.name
	if data.bnetIDAccount and not unit then return end -- Battle.net-Freunde gehören nicht hierher
	local c, k = G.Contact(name)
	if not k or k == key(G.UnitFull("player")) then return end
	root:CreateDivider()
	root:CreateTitle(G.NAME)
	root:CreateButton(c and L.MENU_REMOVE or L.MENU_ADD, function()
		if G.Contact(k) then G.RemoveContact(k) else G.AddContact(k, unit, classOf(data.playerLocation and data.playerLocation.guid or data.guid)) end
	end)
	if c then root:CreateButton(L.MENU_OPEN, function() G.OpenContact(k) end) end
end
if Menu and Menu.ModifyMenu then
	for _, tag in ipairs({ "PLAYER", "PARTY", "RAID", "RAID_PLAYER", "FRIEND", "FRIEND_OFFLINE", "GUILD", "GUILD_OFFLINE", "CHAT_ROSTER", "ENEMY_PLAYER" }) do
		pcall(Menu.ModifyMenu, "MENU_UNIT_" .. tag, function(...) G.Safe(entry, ...) end)
	end
end

---------------------------------------------------------------------------
-- Wer ist online? Y "bist du da?", Z "ja" (nur mit Freigabe): Klasse, Stufe
---------------------------------------------------------------------------
local on, here, asked, told = G.OnMsg, {}, {}, {}
function G.ContactOnline(k)
	return here[k] ~= nil and GetTime() - here[k] < 180 or G.IsOnline(k) == true -- Gilde und Freunde weiß das Spiel selbst
end
function G.AskContacts() -- beim Öffnen der Kontakte, jeden höchstens alle zwei Minuten
	local n = 0
	for k in pairs(contacts()) do
		if n < 12 and not G.db.blocked[k] and GetTime() - (asked[k] or -1000) > 120 and G.Send("WHISPER", k, "Y") then
			n = n + 1
			asked[k], G.probed[k] = GetTime(), GetTime() + 8 -- wer offline ist, macht keine Meldung; das Handy wertet sie auch nicht aus
		end
	end
end
function on.Y(sender)
	if G.db.visible ~= true or G.db.blocked[sender] or told[sender] and GetTime() - told[sender] < 20 then return end
	told[sender] = GetTime()
	local _, class = UnitClass("player")
	G.Send("WHISPER", sender, "Z", G.Str(class) or "", G.Num(UnitLevel("player")) or 0)
end
function on.Z(sender, f)
	local c, k = G.Contact(sender)
	if not c or not asked[k] then return end
	local lv = tonumber(f[2] or "")
	here[k], c.t = GetTime(), time()
	if (f[1] or ""):match("^%u+$") and #f[1] < 20 then c.c = f[1] end
	if lv and lv >= 1 and lv <= 60 then c.l = math.floor(lv) end
	G.Fire("CHANGED")
end

---------------------------------------------------------------------------
-- Nachrichten: Flüstern läuft weiter im normalen Chat, das Handy zeigt es zusätzlich. Gespeichert nur auf diesem PC.
---------------------------------------------------------------------------
local KEEP, PEOPLE = 50, 40
local function msgs() G.db.msgs = G.db.msgs or {} return G.db.msgs end
function G.Unread() local n = 0 for _, m in pairs(msgs()) do n = n + (m.n or 0) end return n end
local function store(name, text, me, guid)
	if G.db.noMsgs then return end
	text = G.Str(text)
	local k, all = key(name), msgs()
	if not k or not text then return end -- im Bosskampf hält das Spiel den Text geheim
	local m = all[k] or {}
	all[k] = m
	m.t, m.c = time(), classOf(guid) or m.c
	m[#m + 1] = { me = me or nil, x = text, t = time() }
	while #m > KEEP do table.remove(m, 1) end
	if me then m.n = nil -- geantwortet, auch im normalen Chat: gelesen
	elseif not G.Reading(k) then m.n = (m.n or 0) + 1 end
	local n, oldest = 0, nil
	for who, o in pairs(all) do n = n + 1 if not oldest or o.t < all[oldest].t then oldest = who end end
	if n > PEOPLE then all[oldest] = nil end
	local c = contacts()[k]
	if c and not me then c.t, c.c = time(), m.c or c.c end
	G.Fire("CHANGED")
end
G.Reading = function() return false end -- setzt Pages.lua: ist genau dieser Verlauf offen?
G.On("CHAT_MSG_WHISPER", function(text, who, _, _, _, _, _, _, _, _, _, guid) store(who, text, false, guid) end)
G.On("CHAT_MSG_WHISPER_INFORM", function(text, who, _, _, _, _, _, _, _, _, _, guid) store(who, text, true, guid) end)
function G.ChatLocked()
	local fn = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
	if not fn then return false end
	local ok, v = pcall(fn)
	return ok and G.Plain(v) == true
end
function G.Whisper(k, text) -- nur nach Enter oder Klick
	text = tostring(text or ""):gsub("[%c]", " "):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then return false end
	if G.ChatLocked() then G.Print(L.MSG_LOCKED) return false end
	if #text > 255 then G.Print(L.MSG_LONG) return false end
	return (pcall(C_ChatInfo.SendChatMessage or SendChatMessage, text, "WHISPER", nil, k))
end
function G.DropThread(k) msgs()[k] = nil G.Fire("CHANGED") end
G.Listen("READY", function()
	G.db.notes = G.db.notes or {}
	if G.db.noKeep or G.db.noMsgs then G.db.msgs = {} end
	G.char.promo.happy = nil -- halbe Gebühr zur Happy Hour gibt es bei Verzauberungen nicht mehr
end)

---------------------------------------------------------------------------
-- Einkaufen: fehlende Materialien aus dem Korb, eins nach dem anderen.
-- Klick 1 fragt den Preis an, Klick 2 bestätigt ihn. Nie kauft das Addon etwas ohne diesen zweiten Klick.
---------------------------------------------------------------------------
local function owned(id) -- in den Taschen, dazu Gekauftes, das noch im Briefkasten liegt
	local have, b = G.ItemCount(id), G.char.bought and G.char.bought[id]
	if b and time() - b.t < 7200 then have = have + math.max(0, b.n - math.max(0, have - b.had)) end
	return have
end
function G.Missing() -- { id, need, have, n, p = Marktpreis, bound }, geschätzte Kosten, fehlt ein Preis?
	local need, order, out, cost, unknown = {}, {}, {}, 0, false
	for _, c in ipairs(G.char.cart) do
		local e = G.bySpell[c.s]
		if not c.f and (not e.svc or e.cd) then
			for _, m in ipairs(e.mats) do
				if not need[m.id] then need[m.id] = 0 order[#order + 1] = m.id end
				need[m.id] = need[m.id] + m.n * c.q
			end
		end
	end
	for _, id in ipairs(order) do
		local have = owned(id)
		if have < need[id] then
			local x = { id = id, need = need[id], have = have, n = need[id] - have, p = G.Price(id), bound = G.IsBound(id) == true }
			out[#out + 1] = x
			if not x.bound then if x.p then cost = cost + x.p * x.n else unknown = true end end
		end
	end
	return out, cost, unknown
end
function G.Short(total) -- so viel Gold fehlt, nil = reicht
	local ok, have = pcall(GetMoney)
	have = ok and G.Num(have) or nil
	return have and total > have and total - have or nil
end
local buy = { state = "idle", skip = {} } -- state: idle, asked, ready, buying
G.buy = buy
local function reset(why) buy.state, buy.id, buy.n, buy.total, buy.unit, buy.why = "idle", nil, nil, nil, nil, why G.Fire("CHANGED") end
function G.BuyNext() -- was gerade dran ist
	for _, x in ipairs((G.Missing())) do if not x.bound and not buy.skip[x.id] then return x end end
end
local function guard(state) -- keine Antwort vom Spiel: nicht hängen bleiben
	local id = buy.id
	buy.turn = (buy.turn or 0) + 1
	local turn = buy.turn
	G.After(state == "buying" and 15 or 8, function() if buy.turn == turn and buy.state == state and buy.id == id then reset(L.BUY_NOANSWER) end end)
end
function G.BuyClick()
	if not G.ahOpen or not C_AuctionHouse or not C_AuctionHouse.StartCommoditiesPurchase then G.Print(L.CHECK_AT_AH) return end
	if G.ScanProgress() then return end
	if buy.state == "idle" then
		local x = G.BuyNext()
		if not x then return end
		buy.id, buy.n, buy.known, buy.why, buy.state = x.id, x.n, x.p, nil, "asked"
		guard("asked")
		if not pcall(C_AuctionHouse.StartCommoditiesPurchase, x.id, x.n) then return reset(L.BUY_FAILED) end
	elseif buy.state == "ready" then
		if G.Short(buy.total) then return reset(L.GOLD_SHORT:format(G.Money(G.Short(buy.total)))) end
		buy.state = "buying"
		guard("buying")
		if not pcall(C_AuctionHouse.ConfirmCommoditiesPurchase, buy.id, buy.n) then return reset(L.BUY_FAILED) end
	end
	G.Fire("CHANGED")
end
function G.BuyCancel(skip)
	if buy.state == "buying" then return end
	if buy.state ~= "idle" and C_AuctionHouse and C_AuctionHouse.CancelCommoditiesPurchase then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
	local x = buy.id or (G.BuyNext() or {}).id
	if skip and x then buy.skip[x] = true end
	reset()
end
function G.BuyStart() buy.skip = {} if buy.state ~= "buying" then reset() end end
G.On("COMMODITY_PRICE_UPDATED", function(unit, total)
	if buy.state ~= "asked" then return end
	unit, total = G.Num(unit), G.Num(total)
	if not total then return reset(L.BUY_FAILED) end
	buy.state, buy.unit, buy.total = "ready", unit or total / buy.n, total
	G.Fire("CHANGED")
end)
G.On("COMMODITY_PRICE_UNAVAILABLE", function() if buy.state == "asked" or buy.state == "ready" then reset(L.BUY_NONE) end end)
G.On("COMMODITY_PURCHASE_FAILED", function() if buy.state ~= "idle" then reset(L.BUY_FAILED) end end)
G.On("COMMODITY_PURCHASE_SUCCEEDED", function()
	if buy.state ~= "buying" then return end
	G.char.bought = G.char.bought or {}
	local id, have = buy.id, G.ItemCount(buy.id)
	local b = G.char.bought[id]
	local still = b and time() - b.t < 7200 and math.max(0, b.n - math.max(0, have - b.had)) or 0
	G.char.bought[id] = { n = still + buy.n, had = have, t = time() }
	reset()
end)
G.On("AUCTION_HOUSE_CLOSED", function() if buy.state ~= "idle" then reset() end end)

---------------------------------------------------------------------------
-- Kamera: Oberfläche aus, Bild machen, Oberfläche wieder an
---------------------------------------------------------------------------
local shooting = false
local function show(yes)
	if type(SetUIVisibility) == "function" then return (pcall(SetUIVisibility, yes)) end
	return (pcall(yes and UIParent.Show or UIParent.Hide, UIParent))
end
local function finish()
	if not shooting then return end
	shooting = false
	show(true)
	G.Fire("FLASH")
end
function G.Shoot()
	if shooting or type(Screenshot) ~= "function" then return end
	if InCombatLockdown() then G.Print(L.CAM_COMBAT) return end
	shooting = true
	if CloseAllBags then pcall(CloseAllBags) end
	show(false)
	G.After(0.15, function() if not pcall(Screenshot) then finish() end end)
	G.After(2, finish)
end
G.On("SCREENSHOT_SUCCEEDED", function() G.After(0, finish) end)
G.On("SCREENSHOT_FAILED", function() G.After(0, finish) end)
