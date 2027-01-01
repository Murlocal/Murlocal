-- Während eines Auftrags: Gruppe, Einladung und Verzaubern direkt im Handelsfenster.
local _, G = ...
local L = G.L
local function full(unit)
	local ok, a, b = pcall(UnitName, unit)
	a, b = ok and G.Str(a), ok and G.Str(b)
	return a and (b and b ~= "" and a .. " " .. b or a) or nil, a
end
G.UnitFull = full
-- Handel mit dem Partner des Auftrags öffnen, nur aus einem Klick. Einlegen und annehmen macht der Spieler im Spiel selbst.
function G.TradeUnit(o)
	return o and (G.PartyToken(o.who) or UnitExists("target") and G.SameName(full("target"), o.who) and "target") or nil
end
function G.OpenTrade()
	local unit = G.TradeUnit(G.char.order)
	if unit and type(InitiateTrade) == "function" then return (pcall(InitiateTrade, unit)) end
	G.Print(L.TS_INVITED)
	return false
end
function G.TradeOpen() return G.trade ~= nil and not G.trade.closed end
function G.PartyToken(who)
	for i = 1, 4 do if UnitExists("party" .. i) and G.SameName(full("party" .. i), who) then return "party" .. i end end
end

---------------------------------------------------------------------------
-- Einladung des eigenen Anbieters annehmen, sonst keine
---------------------------------------------------------------------------
local function hideInvite()
	for i = 1, 4 do
		local p = _G["StaticPopup" .. i]
		if p and p:IsShown() and p.which == "PARTY_INVITE" then
			p.inviteAccepted = true -- sonst lehnt das Schließen des Fensters die Einladung wieder ab
			p:Hide()
		end
	end
end
G.On("PARTY_INVITE_REQUEST", function(name)
	local o = G.char.order
	if G.char.noAccept or not o or o.role ~= "buyer" or not G.SameName(G.Str(name), o.who) or type(AcceptGroup) ~= "function" then return end
	if not pcall(AcceptGroup) then return end
	hideInvite()
	G.After(0.2, hideInvite)
	G.After(1, hideInvite)
end)

---------------------------------------------------------------------------
-- Was liegt im Handel?
---------------------------------------------------------------------------
G.trade = nil -- { who, first, money, item, ench, cast }
local SLOT = { INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest", INVTYPE_CLOAK = "Cloak", INVTYPE_WRIST = "Bracer", INVTYPE_HAND = "Gloves", INVTYPE_FEET = "Boots", INVTYPE_NECK = "Necklace",
	INVTYPE_SHIELD = "Shield", INVTYPE_HOLDABLE = "Offhand", INVTYPE_2HWEAPON = "2H", INVTYPE_WEAPON = "Weapon", INVTYPE_WEAPONMAINHAND = "Weapon", INVTYPE_WEAPONOFFHAND = "Weapon" }
local function read()
	local t, o = G.trade, G.char.order
	if not t then return end
	local buyer = o and o.role == "buyer"
	local ok, v = pcall(buyer and GetPlayerTradeMoney or GetTargetTradeMoney)
	v = ok and G.Num(v) or 0
	if v > 0 or not t.closed then t.money = v end
	if t.closed then return end
	t.given = {} -- was der Anbieter hineingelegt hat
	for i = 1, 6 do
		local okI, l = pcall(buyer and GetTradeTargetItemLink or GetTradePlayerItemLink, i)
		local id = okI and G.Str(l) and tonumber(l:match("item:(%d+)"))
		if id then t.given[id] = true end
	end
	local okL, link = pcall(buyer and GetTradePlayerItemLink or GetTradeTargetItemLink, 7)
	link = okL and G.Str(link) or nil
	t.item = link
	t.ench = false
	if link then -- sechster Wert beim anderen, fünfter bei mir selbst: der Name der aufgelegten Verzauberung
		local r = { pcall(buyer and GetTradePlayerItemInfo or GetTradeTargetItemInfo, 7) }
		local e = G.Str(r[buyer and 6 or 7])
		t.ench = r[1] and e ~= nil and e ~= "" or false
	else t.cast = nil end
end
G.On("TRADE_SHOW", function()
	local who, first = full("NPC")
	G.trade = who and { who = who, first = first, money = 0 } or nil
	read()
	G.Fire("CHANGED")
end)
for _, e in ipairs({ "TRADE_MONEY_CHANGED", "PLAYER_TRADE_MONEY", "TRADE_ACCEPT_UPDATE", "TRADE_TARGET_ITEM_CHANGED", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_UPDATE" }) do
	G.On(e, function() read() G.Fire("CHANGED") end)
end
G.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
	if G.trade and unit == "player" and G.Num(spell) and G.bySpell[spell] and not G.bySpell[spell].svc then G.trade.cast = spell G.After(0.3, function() read() G.Fire("CHANGED") end) end
end)
-- Der Handel ist durch: Die Erfolgsmeldung kann vor oder nach dem Schließen kommen
G.On("UI_INFO_MESSAGE", function(_, msg)
	local t = G.trade
	if not t or not G.Str(msg) or msg ~= ERR_TRADE_COMPLETE then return end
	G.trade = nil
	G.Fire("TRADED", t)
	G.Fire("CHANGED")
end)
G.On("TRADE_CLOSED", function()
	local t = G.trade
	if t then t.closed = true end
	G.After(3, function() if G.trade == t then G.trade = nil G.Fire("CHANGED") end end)
	G.Fire("CHANGED")
end)

---------------------------------------------------------------------------
-- "Verzaubern" im Handy: geht es gerade? -> bereit, Hinweis
---------------------------------------------------------------------------
function G.EnchantState(e, price)
	local o, t = G.char.order, G.trade
	if not o or not t or t.closed then return false, L.E_OPEN end
	if not G.SameName(t.who, o.who) then return false, L.E_OTHER end
	if not t.item then return false, G.HasMats(e) and L.E_ITEM or L.E_MATS end
	local fn = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local r = { pcall(fn, t.item) }
	local slot = SLOT[r[1] and G.Str(r[5]) or ""]
	if not slot or not G.SlotMatches(e, slot) then return false, slot and L.E_WRONG:format(L["SLOT_" .. slot], L["SLOT_" .. e.slot]) or L.E_CANT end
	if t.ench then return false, L.E_DONE end
	if not G.HasMats(e) then return false, L.E_MATS end
	local old = t.item:match("item:%d+:(%d*)")
	if old and old ~= "" and old ~= "0" then return true, L.E_REPLACE end
	if t.money < price then return true, L.E_PAY:format(G.MoneyExact(price - t.money)) end
	return true, L.E_READY
end
function G.Enchant(e) -- nur aus einem Klick
	if not (C_TradeSkillUI and C_TradeSkillUI.CraftEnchant and TradeRecipientItem7ItemButton) then return G.Print(L.E_FAIL) end
	C_TradeSkillUI.CraftEnchant(e.spell, 1, nil, nil)
	TradeRecipientItem7ItemButton:Click()
end
