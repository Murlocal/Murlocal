-- Das Fenster: Shop, Korb (mit Kasse), Aufträge, Werkstatt, Einstellungen, dazu die Anfrage an den Handwerker.
local _, G = ...
local L, C = G.L, G.C
local W, H, CW, CH = 414, 712, 366, 536 -- Gerät (Gehäuse 408 breit), Inhaltsbreite und -höhe (passend zu Media/phone)
local ui, page, pages, cheapest, cat, app, fullTab, rideKind = nil, "home", {}, false, nil, nil, false, "s"
local slotSel, tiers, adjust -- gewählter Platz ("*" = alle Rezepte), alle Stufen, Werte-Knöpfe offen
local refresh, goHome, openTravel
local armed -- teurer Anbieter, vor dem schon gewarnt wurde
local from = {} -- von welcher Seite man auf eine Unterseite kam

local function kindOf(e) return L["SLOT_" .. e.slot] end
local function price(v, key) return v and L[key or "CA"]:format(G.Money(v)) or L.UNKNOWN end
-- Der Preis in Worten: wer die Materialien stellt und was dazukommt. text = Betrag ("0g", "ab 1g")
local function payLine(l, e, buyer, text)
	if e.cd then return L[buyer and "COOL_PAY" or "COOL_GET"]:format(text) end
	if e.svc then return text end
	return L[l.f and "PL_FULL" or buyer and "PL_BUY" or "PL_SELL"]:format(text)
end
local function payAll(lines, total) -- eine Zeile für den ganzen Auftrag, aus Sicht des Käufers
	local own, full = 0, 0
	for _, l in ipairs(lines or {}) do local e = G.bySpell[l.s] if l.f then full = full + 1 elseif not e.svc and not e.cd then own = own + 1 end end
	if own + full == 0 then return nil end
	return L[full == 0 and "PL_BUY" or own == 0 and "PL_FULL" or "PL_MIX"]:format(G.Money(total))
end
local function title(e) return kindOf(e) .. ": " .. G.ShortName(e) end
local function describe(e)
	local fn = C_Spell and C_Spell.GetSpellDescription
	local ok, d
	if fn then ok, d = pcall(fn, e.spell) end
	d = ok and G.Str(d) or nil
	return d and d ~= "" and d:gsub("[\r\n]+", " ") or e.stats
end

local function tip(f, fn) -- Hinweis beim Darüberfahren
	f:SetScript("OnEnter", function()
		if not GameTooltip then return end
		local a, b = fn()
		GameTooltip:SetOwner(f, "ANCHOR_BOTTOM")
		GameTooltip:SetText(a)
		if b then GameTooltip:AddLine(b, 0.65, 0.8, 0.75, true) end
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

---------------------------------------------------------------------------
-- Zeilenarten der Listen
---------------------------------------------------------------------------
local K = {}
K.head = { function(f)
	f.t = G.Text(f, 13, C.head, "LEFT", CW - 20)
	f.t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 6)
end, function(f, it) f.t:SetText(it.text) end }
K.note = { function(f)
	f.a = G.Text(f, 15, C.text, "CENTER", CW - 30)
	f.a:SetPoint("TOP", f, "TOP", 0, -24)
	f.b = G.Text(f, 13, C.muted, "CENTER", CW - 30)
	f.b:SetWordWrap(true)
	f.b:SetPoint("TOP", f, "TOP", 0, -48)
end, function(f, it) f.a:SetText(it.a) f.b:SetText(it.b or "") end }

local function card(f)
	f.bg = G.Fill(f, C.card, "card")
	f.bg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 6)
end

-- Rezept: antippen wählt es aus (dann mit Wirkung und Material), noch einmal antippen nimmt es wieder heraus
local MATS = 6
local function slotHas(slot, e) return not e.svc and (e.slot == slot or slot == "2H" and e.slot == "Weapon") end
local function chosen(slot) for _, c in ipairs(G.char.cart) do if slotHas(slot, G.bySpell[c.s]) then return G.bySpell[c.s], c end end end
local function pick(it)
	local e = it.e
	if G.CartLine(e.spell) then G.CartSet(e.spell, 0) return end
	while it.place and chosen(it.place) do G.CartSet(chosen(it.place).spell, 0) end -- je Platz nur eine
	G.CartSet(e.spell, it.n or 1)
end
K.recipe = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() G.Safe(pick, f.item) refresh() end)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 120)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -6)
	f.sub = G.Text(f, 11, C.muted, "LEFT", CW - 116)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -25)
	f.price = G.Text(f, 13, C.gold, "RIGHT", 92)
	f.price:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -14)
	f.desc = G.Text(f, 12, C.soft, "LEFT", CW - 32)
	f.desc:SetWordWrap(true)
	f.desc:SetJustifyV("TOP")
	f.desc:SetHeight(42)
	f.desc:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -46)
	f.mats = {}
	for i = 1, MATS do
		local m = { icon = G.Icon(f, 16), name = G.Text(f, 12, C.text, "LEFT", 200), n = G.Text(f, 12, C.muted, "RIGHT", 90) }
		m.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -72 - i * 20)
		m.name:SetPoint("LEFT", m.icon, "RIGHT", 6, 0)
		m.n:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -73 - i * 20)
		f.mats[i] = m
	end
end, function(f, it)
	local e = it.e
	local cost, line, open = G.MatsCost(e), G.CartLine(e.spell), it.open
	f.name:SetText(it.slot and title(e) or G.ShortName(e))
	local near = it.tag and 0 or G.HereCount(e)
	f.sub:SetText((line and L.ST_PICK or G.HasMats(e) and L.HAVE_MATS or L.MISSING_MATS) .. (it.tag and " · " .. it.tag or near > 0 and " · " .. L.HERE_N:format(near) or ""))
	f.sub:Tint((line and C.good or C.muted))
	f.price:SetText(price(cost, G.HasBoundMats(e) and "FROM" or nil)) -- seelengebundenes Material hat keinen Marktpreis: "ab"
	f.name:Tint(it.color or C.text)
	f.bg:Color(open and C.sel or C.card)
	f.desc:SetShown(open)
	for i, m in ipairs(f.mats) do
		local d = open and e.mats[i]
		m.icon:SetShown(d and true or false)
		m.name:SetShown(d and true or false)
		m.n:SetShown(d and true or false)
		if d then
			local have, b = G.ItemCount(d.id), G.IsBound(d.id)
			m.icon:SetTexture(G.ItemIcon(d.id))
			m.name:SetText(G.ItemName(d.id))
			m.name:Tint((b and C.orange or C.text))
			m.n:SetText(have .. " / " .. d.n)
			m.n:Tint((have >= d.n and C.good or C.muted))
		end
	end
	if open then
		f.desc:SetText(G.HasBoundMats(e) and L.BOUND or describe(e))
		f.desc:Tint((G.HasBoundMats(e) and C.orange or C.soft))
	end
end }
local function recipeItem(e, slot)
	local open = G.CartLine(e.spell) ~= nil
	return { k = "recipe", e = e, slot = slot, open = open, h = open and 92 + math.min(MATS, #e.mats) * 20 + 14 or 50 }
end

-- Kacheln der Startseite, zwei nebeneinander
K.tiles = { function(f)
	f.c = {}
	local w = (CW - 18) / 2
	for i = 1, 2 do
		local b = G.Panel(f, C.card, w, 68, "Button")
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * (w + 10), 0)
		b.icon = G.Icon(b, 30)
		b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -9)
		b.a = G.Text(b, 14, C.text, "LEFT", w - 56)
		b.a:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
		b.b = G.Text(b, 11, C.muted, "LEFT", w - 20)
		b.b:SetPoint("TOPLEFT", b, "TOPLEFT", 11, -47)
		b:SetScript("OnClick", function() if f.item[i].soon then return end cat = f.item[i].id slotSel = nil pages.shop.frame.list.off = 0 refresh() end)
		f.c[i] = b
	end
end, function(f, it)
	for i, b in ipairs(f.c) do
		b:SetShown(it[i] ~= nil)
		if it[i] then
			b.icon:SetTexture(it[i].tex or G.SpellIcon(it[i].icon))
			b.a:SetText(it[i].name or L["CAT_" .. it[i].id])
			b:SetAlpha(it[i].soon and 0.55 or 1)
			b.b:SetText(it[i].sub)
		end
	end
end }
K.happy = { function(f)
	f.p = G.Panel(f, C.sel, CW - 8, 50)
	f.p:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.a = G.Text(f.p, 14, C.text, "LEFT", CW - 32)
	f.a:SetPoint("TOPLEFT", f.p, "TOPLEFT", 12, -8)
	f.b = G.Text(f.p, 12, C.muted, "LEFT", CW - 32)
	f.b:SetPoint("TOPLEFT", f.p, "TOPLEFT", 12, -28)
end, function(f, it)
	local kind, on, left, start = G.HappyNext()
	if it.kind then kind, on, left, start = it.kind, G.Happy(nil, it.kind) end
	f.p.bg:Color(on and C.mint or C.sel)
	f.a:Tint(on and C.dark or C.text)
	f.b:Tint(on and C.dark or C.muted)
	f.a:SetText(L["HAPPY_" .. kind] .. (on and ", " .. L.HAPPY_LEFT:format(G.Span(left)) or ", " .. L.HAPPY_IN:format(G.Span(left))))
	f.b:SetText(L["HAPPY_" .. kind .. "_S"]:format(("%02d:%02d"):format(math.floor(start / 3600), start / 60 % 60)))
end }
K.running = { function(f) -- laufender Auftrag, antippen öffnet ihn
	f.p = G.Panel(f, C.panel, CW - 8, 50, "Button")
	f.p:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.a = G.Text(f.p, 14, C.on, "LEFT", CW - 60)
	f.a:SetPoint("TOPLEFT", f.p, "TOPLEFT", 12, -8)
	f.b = G.Text(f.p, 12, C.onMuted, "LEFT", CW - 60)
	f.b:SetPoint("TOPLEFT", f.p, "TOPLEFT", 12, -28)
	f.c = G.Text(f.p, 16, C.nav, "RIGHT", 16)
	f.c:SetPoint("RIGHT", f.p, "RIGHT", -12, 0)
	f.c:SetText(">")
	f.p:SetScript("OnClick", function() page = "orders" refresh() end)
end, function(f)
	local o = G.char.order
	f.a:SetText(o and L.ORDER_WITH:format(o.who) or "")
	f.b:SetText(o and (o.state == "wait" and L.ORDER_WAITING or L.ORDER_RUNNING) or "")
end }
K.rank = { function(f)
	f.p = G.Panel(f, C.panel, CW - 8, 78)
	f.p:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	local i = G.Glyph(f.p, "trophy", 34, C.nav)
	i:SetPoint("TOPLEFT", f.p, "TOPLEFT", 14, -12)
	f.a = G.Text(f.p, 18, C.on, "LEFT", 180)
	f.a:SetPoint("TOPLEFT", f.p, "TOPLEFT", 60, -9)
	f.b = G.Text(f.p, 12, C.onMuted, "LEFT", 200)
	f.b:SetPoint("TOPLEFT", f.p, "TOPLEFT", 60, -33)
	f.c = G.Text(f.p, 14, C.on, "RIGHT", 90)
	f.c:SetPoint("TOPRIGHT", f.p, "TOPRIGHT", -12, -12)
	f.track = G.Fill(f.p, C.tab, "bar", "BORDER")
	f.track:SetSize(CW - 32, 12)
	f.track:SetPoint("TOPLEFT", f.p, "TOPLEFT", 12, -56)
	f.bar = G.Fill(f.p, C.nav, "bar", "ARTWORK")
	f.bar:SetSize(12, 12)
	f.bar:SetPoint("TOPLEFT", f.p, "TOPLEFT", 12, -56)
end, function(f)
	local p = G.Points()
	local t = G.TitleFor(p)
	local lo, hi = G.TITLES[t], G.TITLES[t + 1]
	f.a:SetText(L["TITLE_" .. t])
	f.b:SetText(hi and L.POINTS_NEXT:format(hi - p, L["TITLE_" .. t + 1]) or L.POINTS_MAX)
	f.c:SetText(p == 1 and L.POINT or L.POINTS:format(p))
	f.bar:SetWidth(math.max(12, (CW - 32) * (hi and (p - lo) / (hi - lo) or 1)))
end }
K.card = { function(f)
	card(f)
	f.a = G.Text(f, 14, C.text, "LEFT", 190)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.b = G.Text(f, 12, C.muted, "LEFT", CW - 32)
	f.b:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -30)
	f.s = {}
	for i = 1, G.STAMPS do
		f.s[i] = G.Fill(f, C.off, "dot", "BORDER")
		f.s[i]:SetSize(22, 22)
		f.s[i]:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (i - 1) * (CW - 54) / (G.STAMPS - 1), -48)
	end
end, function(f, it) -- ohne who die allgemeine Karte, sonst die eigene Karte eines Anbieters
	local n = it.who and it.n or G.Stamps()
	local full = n >= G.STAMPS
	f.a:SetText(it.who and L.CARD_OF:format((it.who:gsub("%-.*", ""))) or L.CARD)
	f.b:SetText(full and L.CARD_FULL or it.who and L.CARD_N:format(n, G.STAMPS) or L.CARD_HINT)
	f.bg:Color(full and C.sel or C.card)
	for i, s in ipairs(f.s) do s:Color(i <= n and C.mint or C.off) end
end }
-- Anbieter: keine Karte, alle oder nur die eigene
K.stampmode = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 32)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
	f.name:SetText(L.PROMO_stamp)
	f.b = {}
	for i, k in ipairs({ "none", "all", "own" }) do
		local w = (CW - 44) / 3
		f.b[k] = G.Button(f, w, 30, "plain", 12)
		f.b[k]:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (i - 1) * (w + 6), -34)
		f.b[k]:Click(function() G.char.promo.stamp = k ~= "none" and k or nil refresh() end)
	end
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 32)
	f.sub:SetWordWrap(true)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -72)
end, function(f)
	local now = G.char.promo.stamp or "none"
	for k, b in pairs(f.b) do b:Set(L["STAMP_" .. k], k == now and "main" or "plain") end
	f.sub:SetText(L["STAMP_" .. now .. "_S"])
end }
K.feat = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", 210)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -8)
	f.sub = G.Text(f, 11, C.muted, "LEFT", CW - 32)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -27)
	f.num = G.Text(f, 12, C.gold, "RIGHT", 116)
	f.num:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -9)
	f.track = G.Fill(f, C.off, "bar", "BORDER")
	f.track:SetSize(CW - 32, 8)
	f.track:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -45)
	f.bar = G.Fill(f, C.mint, "bar", "ARTWORK")
	f.bar:SetSize(8, 8)
	f.bar:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -45)
end, function(f, it)
	local x = it.f
	local t, c = G.FeatTier(x), G.FeatCount(x.id)
	local goal = x.n[t + 1] or x.n[#x.n]
	local function show(n) return x.money and G.Money(n) or tostring(n) end
	f.name:SetText(L["FEAT_" .. x.id] .. (t > 0 and " (" .. t .. "/" .. #x.n .. ")" or ""))
	f.sub:SetText(L["FEAT_" .. x.id .. "_S"])
	f.num:SetText(show(math.min(c, goal)) .. " / " .. show(goal))
	f.num:Tint(t == #x.n and C.good or C.gold)
	f.bar:Color(t == #x.n and C.good or C.mint)
	f.bar:SetWidth(math.max(8, (CW - 32) * math.min(1, c / goal)))
	f.bar:SetShown(c > 0)
end }
-- Für wen es nichts kostet
K.free = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 32)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
	f.name:SetText(L.FREE_FOR)
	f.b = {}
	for i, k in ipairs({ "guildFree", "friendFree" }) do
		local w = (CW - 38) / 2
		f.b[k] = G.Button(f, w, 30, "plain", 12)
		f.b[k]:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (i - 1) * (w + 6), -34)
		f.b[k]:Click(function() G.char[k] = not G.char[k] or nil refresh() end)
	end
end, function(f)
	f.b.guildFree:Set(L.SLOT_Sign, G.char.guildFree and "main" or "plain")
	f.b.friendFree:Set(L.FRIENDS, G.char.friendFree and "main" or "plain")
end }
-- Großes rotes Schild, kein Knopf (eine Meldefunktion kann später dazukommen)
K.early = { function(f)
	f.p = G.Panel(f, C.card, CW - 8, 92, nil, "btn")
	f.p:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -6)
	f.p.bg:Color("b3261e")
	f.a = G.Text(f.p, 28, "ffffff", "CENTER", CW - 24)
	f.a:SetPoint("CENTER", f.p, "CENTER", 0, 0)
	f.a:SetText("EARLY ACCESS")
	f.b = G.Text(f, 13, C.text, "CENTER", CW - 40)
	f.b:SetWordWrap(true)
	f.b:SetPoint("TOP", f.p, "BOTTOM", 0, -10)
	f.b:SetText(L.EARLY_S)
end, function() end }
K.bullet = { function(f)
	f.dot = G.Text(f, 13, C.head, "LEFT", 12)
	f.dot:SetPoint("TOPLEFT", f, "TOPLEFT", 6, 0)
	f.dot:SetText("•")
	f.a = G.Text(f, 13, C.text, "LEFT", CW - 40)
	f.a:SetWordWrap(true)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 20, 0)
end, function(f, it) f.a:SetText(it.text) end }
K.promo = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 90)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 90)
	f.sub:SetWordWrap(true)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -30)
	f.sw = G.Switch(f, function() local k = f.item.id G.char.promo[k] = not G.char.promo[k] or nil refresh() end)
	f.sw:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -12)
end, function(f, it)
	f.name:SetText(L["PROMO_" .. it.id])
	f.sub:SetText(L["PROMO_" .. it.id .. "_S"])
	f.sw:Set(G.char.promo[it.id] == true)
end }
K.go = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() f.item.fn() end)
	f.icon = G.Icon(f, 46)
	f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -20)
	f.rim = f:CreateTexture(nil, "OVERLAY")
	f.rim:SetTexture(G.MEDIA .. "a_frame")
	f.rim:SetSize(62, 62)
	f.rim:SetPoint("CENTER", f.icon, "CENTER", 0, 0)
	f.name = G.Text(f, 18, C.head, "LEFT", CW - 116)
	G.Fancy(f.name, 22, true)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 90, -14)
	f.a = G.Text(f, 12, C.text, "LEFT", CW - 106)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 90, -41)
	f.b = G.Text(f, 12, C.gold, "LEFT", CW - 106)
	f.b:SetPoint("TOPLEFT", f, "TOPLEFT", 90, -59)
end, function(f, it)
	f.icon:SetTexture(G.SpellIcon(it.icon))
	f.name:SetText(it.name)
	f.a:SetText(it.a)
	f.b:SetText(it.b)
end }
K.ride = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() G.ride = f.item.o.key refresh() end)
	f.name = G.Text(f, 14, C.text, "LEFT", 230)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -8)
	f.price = G.Text(f, 15, C.gold, "RIGHT", 100)
	f.price:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -8)
	f.where = G.Text(f, 12, C.soft, "LEFT", CW - 32)
	f.where:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -28)
	f.info = G.Text(f, 12, C.muted, "LEFT", 222)
	f.info:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -46)
	f.state = G.Text(f, 12, C.good, "RIGHT", 150)
	f.state:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -46)
end, function(f, it)
	local o = it.o
	f.bg:Color(G.ride == o.key and C.sel or C.card)
	f.name:SetText((o.name:gsub("%-.*", "")) .. (G.Foreign(o.lang) and " (" .. G.LangTag(o.lang) .. ")" or ""))
	f.name:Tint(o.tier == 3 and C.good or o.tier == 2 and C.head or C.text)
	f.price:SetText(G.Money(o.total))
	f.where:SetText(o.port and L.TO:format(o.zone) .. (o.sub ~= "" and " (" .. o.sub .. ")" or "") or o.zone .. (o.sub ~= "" and o.sub ~= o.zone and ", " .. o.sub or ""))
	f.info:SetText((o.tier == 3 and L.SLOT_Sign .. ", " or o.tier == 2 and L.FRIEND .. ", " or "") .. (o.votes > 0 and L.RATING:format(("%.1f"):format(o.stars), o.votes) or L.NEW_SHORT))
	f.state:SetText(o.busy and L.FREE_IN:format(math.ceil(o.wait / 60)) or o.gift and L.B_FREE or (o.port or o.helpers >= 2) and L.RIDE_READY or L.RIDE_FREE)
	f.state:Tint(o.busy and C.orange or (o.port or o.helpers >= 2) and C.good or C.soft)
end }
K.cool = { function(f)
	card(f)
	f.icon = G.Icon(f, 34)
	f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -14)
	f.name = G.Text(f, 14, C.text, "LEFT", 190)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -6)
	f.mats = G.Text(f, 11, C.muted, "LEFT", CW - 76)
	f.mats:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -24)
	f.sub = G.Text(f, 11, C.good, "LEFT", 190)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -44)
	f.tip = G.Text(f, 14, C.gold, "RIGHT", 98)
	f.tip:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -6)
	f.go = G.Button(f, 92, 26, "main", 12)
	f.go:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -38)
	f.go:Click(function() G.CartAdd(f.item.e.spell, false) end)
end, function(f, it)
	local e, line = it.e, G.CartLine(it.e.spell)
	local n, low, high = G.CoolOf(e)
	f.icon:SetTexture(G.ItemIcon(e.out))
	f.name:SetText(G.ShortName(e))
	f.name:Tint(n > 0 and C.text or C.muted)
	f.mats:SetText(G.MatsText(e))
	f.mats:Tint(n > 0 and not G.HasMats(e) and C.orange or C.muted)
	local free = n > 1 and L.COOL_N:format(n) or n == 1 and L.COOL_1 or L.COOL_NOT
	f.sub:SetText(n > 0 and e.spell == 18560 and L.COOL_WELL:format(free) or free)
	f.sub:Tint(n > 0 and C.good or C.muted)
	f.tip:SetText(n > 0 and (low < high and L.FROM:format(G.Money(low)) or G.Money(low)) or "")
	f.go:SetShown(n > 0 or line ~= nil)
	f.go:Set(line and L.ST_PICK or L.CHOOSE, line and "plain" or "main")
end }
-- Dienst mit Menge gleich in der Zeile
local function stepper(f, x, y, change)
	f.plus = G.Button(f, 30, 30, "main", 16)
	f.plus:SetPoint("TOPRIGHT", f, "TOPRIGHT", x, y)
	f.plus:Set("+")
	f.plus:Click(function() change(1) end)
	f.q = G.Text(f, 15, C.text, "CENTER", 28)
	f.q:SetPoint("RIGHT", f.plus, "LEFT", 0, 0)
	f.minus = G.Button(f, 30, 30, "plain", 16)
	f.minus:SetPoint("RIGHT", f.q, "LEFT", 0, 0)
	f.minus:Set("-")
	f.minus:Click(function() change(-1) end)
end
K.want = { function(f)
	card(f)
	f.icon = G.Icon(f, 34)
	f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -11)
	f.name = G.Text(f, 14, C.text, "LEFT", 192)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -11)
	f.sub = G.Text(f, 11, C.muted, "LEFT", 192)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -31)
	stepper(f, -10, -13, function(d)
		local c = G.CartLine(f.item.e.spell)
		G.CartSet(f.item.e.spell, math.max(0, math.min(f.item.max, (c and c.q or 0) + d)))
	end)
end, function(f, it)
	local c = G.CartLine(it.e.spell)
	local n = c and c.q or 0
	f.bg:Color(n > 0 and C.sel or C.card)
	f.icon:SetTexture(it.tex)
	f.name:SetText(it.a)
	f.sub:SetText(it.b)
	f.q:SetText(tostring(n))
	f.q:Tint(n > 0 and C.text or C.muted)
	f.minus:On(n > 0, "plain")
	f.plus:On(n < it.max, "main")
end }
-- Trennzeile: ein Platz der eigenen Ausrüstung, antippen zeigt alle Rezepte dafür
K.slot = { function(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() slotSel = f.item.x.slot pages.shop.frame.list.off = 0 refresh() end)
	f.line = G.Fill(f, C.line, "flat", "ARTWORK")
	f.line:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 4)
	f.line:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 4)
	f.line:SetHeight(1)
	f.name = G.Text(f, 15, C.head, "LEFT", 150)
	f.name:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 9)
	f.st = G.Text(f, 12, C.good, "LEFT", 70)
	f.st:SetPoint("LEFT", f.name, "RIGHT", 4, 0)
	f.go = G.Text(f, 12, C.soft, "RIGHT", 110)
	f.go:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 10)
	f.go:SetText(L.SHOW_ALL .. "  >")
end, function(f, it)
	local x = it.x
	f.name:SetText((x.n > 1 and x.n .. "x " or "") .. L["SLOT_" .. x.slot])
	f.st:SetText(x.miss > 0 and L.ST_MISS or L.ST_DONE)
	f.st:Tint(x.miss == 0 and C.good or C.orange)
end }
-- Vorschlag darunter, der Rang steht in der Farbe
K.sug = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f.bg)
	f.hit:SetScript("OnClick", function() G.Safe(pick, f.item) refresh() end)
	tip(f.hit, function() return G.ShortName(f.item.e), describe(f.item.e) end)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 136)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -5)
	f.sub = G.Text(f, 11, C.muted, "LEFT", CW - 136)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -23)
	f.price = G.Text(f, 13, C.gold, "RIGHT", 96)
	f.price:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -13)
end, function(f, it)
	local on = G.CartLine(it.e.spell) ~= nil
	f.bg:Color(on and C.sel or C.card)
	f.name:SetText(G.ShortName(it.e))
	f.name:Tint(it.color or C.text)
	f.sub:SetText(on and (it.tag and it.tag .. " · " or "") .. L.ST_PICK or it.tag or "")
	f.sub:Tint(on and C.good or C.muted)
	f.price:SetText(price(G.MatsCost(it.e), G.HasBoundMats(it.e) and "FROM" or nil))
end }
-- Material, das noch fehlt
K.miss = { function(f)
	f.icon = G.Icon(f, 18)
	f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -3)
	f.name = G.Text(f, 13, C.text, "LEFT", 230)
	f.name:SetPoint("LEFT", f.icon, "RIGHT", 8, 0)
	f.n = G.Text(f, 13, C.orange, "RIGHT", 80)
	f.n:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -5)
end, function(f, it)
	f.icon:SetTexture(G.ItemIcon(it.x.id))
	f.name:SetText(G.ItemName(it.x.id))
	f.n:SetText(it.x.have .. " / " .. it.x.need)
end }
K.sort = { function(f)
	f.best = G.Button(f, (CW - 14) / 2, 28, "main", 12)
	f.best:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.best:Click(function() cheapest = false refresh() end)
	f.cheap = G.Button(f, (CW - 14) / 2, 28, "plain", 12)
	f.cheap:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.cheap:Click(function() cheapest = true refresh() end)
end, function(f)
	f.best:Set(L.BEST, cheapest and "plain" or "main")
	f.cheap:Set(L.CHEAPEST, cheapest and "main" or "plain")
end }
K.cart = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", 216)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.sub = G.Text(f, 12, C.muted, "LEFT", 216)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -29)
	stepper(f, -10, -11, function(d) G.CartQty(f.item.c.s, d) end)
end, function(f, it)
	local c, e = it.c, G.bySpell[it.c.s]
	f.name:SetText(title(e))
	local text = price(G.Estimate(c), c.f and "CA" or "FROM")
	f.sub:SetText(not e.svc and G.HasBoundMats(e) and L.MATS_BOUND or text)
	f.sub:Tint(not e.svc and G.HasBoundMats(e) and C.orange or C.gold)
	f.q:SetText(tostring(c.q))
	f.minus:On(true, "plain")
	f.plus:On(c.q < (e.max or G.MAX_QTY), "main")
end }
K.offer = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() G.mine = true G.pick = f.item.o.name G.Verify(G.pick) refresh() end)
	f.name = G.Text(f, 15, C.text, "LEFT", 192)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 36, -8)
	f.star = CreateFrame("Button", nil, f)
	f.star:SetSize(28, 26)
	f.star:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -3)
	f.star:SetFrameLevel(f.hit:GetFrameLevel() + 2)
	f.star.i = G.Glyph(f.star, "star", 16, C.line)
	f.star.i:SetPoint("CENTER", f.star, "CENTER", 0, 0)
	f.star:SetScript("OnClick", function() G.ToggleFav(f.item.o.name) refresh() end)
	tip(f.star, function() return L.FAV end)
	f.price = G.Text(f, 15, C.gold, "RIGHT", 100)
	f.price:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -8)
	f.info = G.Text(f, 12, C.muted, "LEFT", CW - 32)
	f.info:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -29)
	f.can = G.Text(f, 12, C.good, "LEFT", 200)
	f.can:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -46)
	f.badge = G.Text(f, 12, C.head, "RIGHT", 140)
	f.badge:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -63)
	f.time = G.Text(f, 12, C.muted, "LEFT", 200)
	f.time:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -63)
	f.extra = G.Text(f, 12, C.muted, "RIGHT", 118)
	f.extra:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -46)
	f.pay = G.Text(f, 12, C.gold, "LEFT", CW - 32)
	f.pay:SetWordWrap(true)
	f.pay:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -80)
end, function(f, it)
	f.pay:SetText(payAll(it.o.lines, it.o.total) or "")
	local o, n = it.o, #(G.Basket())
	f.bg:Color(G.pick == o.name and C.sel or C.card)
	f.name:SetText(G.Foreign(o.lang) and o.name .. " (" .. G.LangTag(o.lang) .. ")" or o.name)
	local tier = G.Tier(o.name)
	f.name:Tint(tier == 3 and C.good or tier == 2 and C.head or C.text)
	f.star.i:Tint(o.fav and C.mint or C.line)
	f.time:SetText(o.guess and L.SEEN:format(math.max(1, math.ceil((time() - (o.heard or time())) / 60))) or o.busy and L.FREE_IN:format(math.ceil(o.wait / 60)) or L.FREE_NOW:format(math.ceil(o.takes / 60)))
	f.time:Tint((o.guess and C.muted or o.busy and C.orange or C.soft))
	f.price:SetText(o.guess and L.CA:format(G.Money(o.total)) or G.Money(o.total))
	f.badge:SetText(o.gift and L.B_FREE or o.min and L.B_MIN:format(G.Money(o.min)) or o.happy and L.B_HAPPY or (o.stampDue or o.ownDue) and L.B_STAMP_DUE or (o.learns or o.low) and L.B_LEARN or o.takesCard and L.B_STAMP or o.ownCard and L.B_OWN:format(o.ownCard, G.STAMPS) or o.fresh and L.B_FRESH or "")
	local title = (o.title or 0) > 1 and L["TITLE_" .. o.title] .. ", " or ""
	f.info:SetText((tier == 3 and L.SLOT_Sign .. ", " or tier == 2 and L.FRIEND .. ", " or "") .. title .. (o.votes > 0 and L.SELLER_LINE:format(("%.1f"):format(o.stars), o.orders, o.customers) or L.NEW))
	local can = o.over and L.OVER:format(o.over) or not o.stock and L.NO_STOCK or o.all and L.CAN_ALL:format(n) or L.CAN_SOME:format(o.can, n)
	f.can:SetText(can)
	f.can:Tint((o.all and o.stock and not o.over and C.good or C.orange))
	f.extra:SetText(o.orders > 0 and L.EXTRA_AVG:format(G.Money(o.extra)) or "")
end }

K.more = { function(f)
	f.b = G.Button(f, CW - 8, 32, "plain", 12)
	f.b:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -2)
	f.b:Click(function() f.item.fn() end)
end, function(f, it) f.b:Set(it.text) end }
K.line = { function(f)
	f.a = G.Text(f, 13, C.text, "LEFT", CW - 20)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -2)
	f.b = G.Text(f, 12, C.gold, "LEFT", CW - 20)
	f.b:SetWordWrap(true)
	f.b:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -19)
end, function(f, it)
	f.a:SetText((it.l.q > 1 and it.l.q .. "x " or "") .. title(G.bySpell[it.l.s]))
	f.b:SetText(payLine(it.l, G.bySpell[it.l.s], it.buyer, G.MoneyExact(it.l.p)))
end }
-- ein Handel pro Verzauberung; das Häkchen setzt jeder für sich
K.step = { function(f)
	card(f)
	f.tick = G.Button(f, 28, 28, "plain", 13)
	f.tick:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -14)
	f.tick:Click(function()
		G.Tick(f.item.i)
		refresh()
	end)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 68)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 50, -9)
	f.pay = G.Text(f, 12, C.gold, "LEFT", CW - 68)
	f.pay:SetWordWrap(true)
	f.pay:SetPoint("TOPLEFT", f, "TOPLEFT", 50, -29)
	f.why = G.Text(f, 12, C.muted, "LEFT", CW - 180)
	f.why:SetPoint("TOPLEFT", f, "TOPLEFT", 50, -65)
	f.go = G.Button(f, 106, 32, "main", 13)
	f.go:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 14)
	f.go:Click(function() if not G.TradeOpen() then G.OpenTrade() elseif f.item.ench then G.Enchant(f.item.e) end end)
end, function(f, it)
	local done = G.char.order and G.char.order.done and G.char.order.done[it.i]
	f.tick:Set(done and "OK" or tostring(it.i), done and "main" or "plain")
	f.name:SetText((it.q > 1 and it.q .. "x " or "") .. title(it.e) .. (it.place and ", " .. it.place or ""))
	f.name:Tint((done and C.muted or C.text))
	local can = it.ench and not done
	f.go:SetShown(can or false)
	f.why:SetShown(can or false)
	if it.deal and not done then -- Kunde und alle übrigen Dienste: derselbe Knopf, nur zum Öffnen
		f.go:Show()
		f.why:Show()
		f.go:Set(L.TRADE_NOW)
		f.go:On(not G.TradeOpen(), "main")
		local unit = G.TradeUnit(G.char.order)
		f.why:SetText(not unit and L.TS_INVITED or G.OtherLayer(unit) and L.TS_LAYER or "")
		f.why:Tint(C.muted)
	end
	if it.e.casts and not it.buyer and not done then f.why:Show() f.why:SetText(L.CASTS:format(it.e.casts * it.q)) f.why:Tint(C.good) end
	if can then
		local ok, why = G.EnchantState(it.e, it.p)
		local open = G.TradeOpen()
		f.go:Set(open and L.ENCHANT or L.TRADE_NOW)
		local unit = G.TradeUnit(G.char.order)
		if not open then ok, why = true, not unit and L.TS_INVITED or G.OtherLayer(unit) and L.TS_LAYER or "" end -- erst handeln, dann verzaubern
		f.go:On(ok, "main")
		f.why:SetText(why)
		f.why:Tint(not open and C.muted or ok and why ~= L.E_READY and C.orange or (ok or why == L.E_DONE) and C.good or C.muted)
	end
	local m = G.MoneyExact(it.p)
	f.pay:SetText((it.e.svc and not it.e.cd and (it.buyer and L.ORDER_TRADE or L.ORDER_GET) .. ": " or "") .. payLine(it, it.e, it.buyer, m))
end }
local function steps(order)
	local out, sum = {}, 0
	for _, l in ipairs(order.lines) do
		local n = G.StepCount(l)
		for _ = 1, n do
			local ench = order.role == "seller" and not G.bySpell[l.s].svc
			local deal = not ench and not G.CapOf(G.bySpell[l.s]) and not (order.done and order.done[#out + 1]) -- Reisen haben ihr eigenes Fenster
			out[#out + 1] = { k = "step", h = (ench or deal) and 100 or 62, ench = ench, deal = deal, i = #out + 1, e = G.bySpell[l.s], f = l.f, q = l.q / n, p = math.floor(l.p / n), buyer = order.role == "buyer", place = order.place }
			sum = sum + l.p / n
		end
	end
	return out, sum
end

K.tip = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 86)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -7)
	f.sub = G.Text(f, 11, C.muted, "LEFT", CW - 232)
	f.sub:SetWordWrap(true)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -29)
	f.sw = G.Switch(f, function()
		local s = f.item.e.fee or f.item.e.spell
		G.char.off[s] = not G.char.off[s] or nil
		refresh()
	end)
	f.sw:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -20)
	f.e = G.MoneyInput(f, 28)
	f.e.box:SetPoint("TOPRIGHT", f, "TOPRIGHT", -62, -27)
	f.e:SetScript("OnEditFocusGained", function() G.focus = f.e f.spell, f.full, f.was = f.item.e.spell, f.item.full, f.e:GetText() end)
	f.e:SetScript("OnEditFocusLost", function()
		G.focus = nil
		local s, t = f.spell, f.e:GetText()
		if not s then return end
		if t == f.was then -- nur hineingeklickt: nichts festschreiben
		elseif f.full then G.SetFull(s, G.ParseMoney(t))
		elseif t:gsub("%s", "") == "" then G.char.tips[G.FeeKey(s)] = nil -- leer: wieder der Standard
		else
			local v = G.ParseMoney(t)
			local cap = G.CapOf(G.bySpell[s])
			if v and cap and v > cap then v = cap G.Print(L.CAP_HIT:format(G.Money(cap))) end
			if v and v ~= G.Tip(s) then G.char.tips[G.FeeKey(s)] = v end
		end
		f.spell = nil
		refresh()
	end)
end, function(f, it)
	local e, s = it.e, it.e.spell
	local on, rest = G.Willing(s), e.cd and G.CdLeft(e)
	f.name:SetText(e.fee and L["CAT_" .. e.slot] or G.ShortName(e))
	f.name:Tint((on and C.text or C.muted))
	f.sw:Set(on)
	if it.full then
		local p, ok = G.FullState(e)
		local low, mid, high = G.FairFull(e)
		f.sub:SetText(not on and L.NOT_OFFERED or low and L.BAND:format(G.Money(low), G.Money(high), G.Money(mid)) or L.BAND_NONE)
		f.sub:Tint(on and p and not ok and C.orange or C.muted)
		if not f.e:HasFocus() then f.e:SetText(p and G.MoneyExact(p) or mid and G.MoneyExact(G.MatsCost(e) + G.Tip(s)) or "") end
		f.e:Tint(G.char.full[s] and (ok and C.gold or C.orange) or p and C.head or C.muted) -- Gold: von Hand, Kopffarbe: Aufschlag
		return
	end
	f.sub:SetText(not on and L.NOT_OFFERED or e.cd and (not rest and L.CD_UNKNOWN or rest > 0 and L.CD_LEFT:format(G.Span(rest)) or L.CD_FREE) or e.fee and (e.fee == "Food" and L.PER_STACK or L.PER_BOX) or G.HasBoundMats(e) and L.BOUND or G.CapOf(e) and L.CAP_S:format(G.Money(G.CapOf(e))) or G.char.rare and G.char.tips[s] and G.char.rare[s] == G.char.tips[s] and (select(2, G.RareFee(e)) and L.RARE_TIP or L.RARE_UNKNOWN) or G.char.tips[s] and L.OWN_TIP or L.STANDARD_TIP)
	f.sub:Tint(on and (e.cd and rest == 0 and C.good or (e.cd and not rest or G.HasBoundMats(e)) and C.orange) or C.muted)
	f.sw:Set(on)
	if not f.e:HasFocus() then f.e:SetText(G.MoneyExact(G.Tip(s))) end
	f.e:Tint((G.char.tips[G.FeeKey(s)] and C.gold or C.muted))
end }

K.info = { function(f)
	f.a = G.Text(f, 12, C.muted, "LEFT", CW - 14)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
end, function(f, it) f.a:SetText(it.text) end }
-- Wer bringt das Material? Zwei Knöpfe, darunter was es bedeutet
K.who = { function(f)
	f.me = G.Button(f, (CW - 14) / 2, 34, "main", 14)
	f.me:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.me:Set(L.MATS_ME)
	f.me:Click(function() G.SetMats(false) refresh() end)
	f.them = G.Button(f, (CW - 14) / 2, 34, "plain", 14)
	f.them:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.them:Set(L.MATS_THEM)
	f.them:Click(function() G.SetMats(true) refresh() end)
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 20)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -41)
end, function(f, it)
	f.me:Style(it.them and "plain" or "main")
	f.them:SetShown(it.choice)
	f.them:Style(it.them and "main" or "plain")
	f.sub:SetText(it.them and L.MATS_THEM_S or L.MATS_ME_S)
end }
K.spec = { function(f)
	card(f)
	f.sub = G.Text(f, 12, C.muted, "LEFT", 200)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.name = G.Text(f, 15, C.text, "LEFT", 200)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -27)
	f.b = G.Button(f, 100, 34, "plain")
	f.b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -11)
	f.b:Set(L.CHANGE)
	f.b:Click(G.CycleSpec)
end, function(f)
	local _, name, how = G.Spec()
	f.sub:SetText(how == "manual" and L.CHOSEN or L.DETECTED)
	f.name:SetText(name or "?")
end }
K.design = { function(f)
	card(f)
	f.sub = G.Text(f, 12, C.muted, "LEFT", 200)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.name = G.Text(f, 15, C.text, "LEFT", 200)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -27)
	f.b = G.Button(f, 100, 34, "main")
	f.b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -11)
	f.b:Click(function() from[f.item.to] = page page = f.item.to refresh() end)
end, function(f, it)
	f.sub:SetText(it.a)
	f.name:SetText(it.b)
	f.b:Set(it.go or L.CHOOSE)
end }
-- Größe des Handys
K.size = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 32)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
	f.name:SetText(L.SIZE)
	f.b = {}
	for i, k in ipairs({ "small", "normal", "big" }) do
		f.b[i] = G.Button(f, 60, 30, "plain", 12)
		f.b[i]:Click(function() G.db.size = k G.Resize() refresh() end)
		f.b[i].key = k
	end
end, function(f)
	local n = 3
	local w, now = (CW - 32 - (n - 1) * 6) / n, G.db.size or "normal"
	for i, b in ipairs(f.b) do
		b:SetShown(i <= n)
		b:SetWidth(w)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (i - 1) * (w + 6), -34)
		b:Set(L["SIZE_" .. b.key], b.key == now and "main" or "plain")
	end
end }
K.toggle = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 90)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 90)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -29)
	f.sw = G.Switch(f, function() local k, t = f.item.key, f.item.t or f.item.own and G.db or G.char t[k] = not t[k] or nil if f.item.fn then f.item.fn() end refresh() end)
	f.sw:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -15)
end, function(f, it) f.name:SetText(it.a) f.sub:SetText(it.b) if it.plus then f.sw:Set(G.char[it.key] == true) elseif it.own then f.sw:Set(G.db[it.key] == true) else f.sw:Set(not (it.t or G.char)[it.key]) end end }
K.minfee = { function(f)
	card(f)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 176)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 176)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -29)
	f.e = G.MoneyInput(f, 28)
	f.e.box:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -14)
	f.e:SetScript("OnEditFocusGained", function() G.focus = f.e end)
	f.e:SetScript("OnEditFocusLost", function()
		G.focus = nil
		local v = G.ParseMoney(f.e:GetText()) or 0
		G.char.minFee = v > 0 and math.min(v, 99999999) or nil
		refresh()
	end)
end, function(f)
	f.name:SetText(L.MIN_FEE)
	f.sub:SetText(L.MIN_FEE_S)
	if not f.e:HasFocus() then f.e:SetText(G.MoneyExact(G.char.minFee or 0)) end
end }
-- zwei kleine Vorschauen nebeneinander, gemalt in den Farben des jeweiligen Designs
K.themes = { function(f)
	f.c = {}
	local w = (CW - 18) / 2
	for i = 1, 2 do
		local b = CreateFrame("Button", nil, f)
		b:SetSize(w, 92)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * (w + 10), 0)
		b.edge = G.Fill(b, C.mint)
		b.edge:SetAllPoints(b)
		local function part(layer, x, y, pw, ph)
			local t = G.Fill(b, "ffffff", "flat", layer)
			t:SetSize(pw, ph)
			t:SetPoint("TOPLEFT", b, "TOPLEFT", x, -y)
			return t
		end
		b.screen = part("BORDER", 3, 3, w - 6, 86)
		b.top = part("ARTWORK", 3, 3, w - 6, 28)
		b.card = part("ARTWORK", 10, 36, w - 20, 22)
		b.go = part("ARTWORK", 10, 63, w - 20, 20)
		b.t = b:CreateFontString(nil, "OVERLAY")
		b.t:SetFont(G.Font(), 12, "")
		b.t:SetPoint("CENTER", b.top, "CENTER", 0, 0)
		b.n = b:CreateFontString(nil, "OVERLAY")
		b.n:SetFont(G.Font(), 10, "")
		b.n:SetPoint("LEFT", b.card, "LEFT", 8, 0)
		b.p = b:CreateFontString(nil, "OVERLAY")
		b.p:SetFont(G.Font(), 10, "")
		b.p:SetPoint("RIGHT", b.card, "RIGHT", -8, 0)
		b.g = b:CreateFontString(nil, "OVERLAY")
		b.g:SetFont(G.Font(), 10, "")
		b.g:SetPoint("CENTER", b.go, "CENTER", 0, 0)
		b:SetScript("OnClick", function() G.Safe(G.SetTheme, f.item[i][1]) end)
		f.c[i] = b
	end
end, function(f, it)
	for i, b in ipairs(f.c) do
		local t = it[i]
		b:SetShown(t ~= nil)
		if t then
			local p, on = t.pal, G.db.theme == t[1]
			b.edge:Color(on and C.mint or C.line, on and 1 or 0.55)
			b.screen:Color(p.screen)
			b.top:Color(p.dim and p.foot or p.top)
			b.card:Color(p.card)
			b.go:Color(p.mint)
			b.t:SetTextColor(G.RGB(p.on))
			b.n:SetTextColor(G.RGB(p.text))
			b.p:SetTextColor(G.RGB(p.gold))
			b.g:SetTextColor(G.RGB(p.dark))
			b.t:SetText(G.ThemeName(t[1]))
			b.n:SetText(L.SLOT_Weapon)
			b.p:SetText("2" .. L.G .. " 50" .. L.S)
			b.g:SetText(on and L.CHOSEN_ONE or G.Locked(t) and L.LOCKED:format(t.need) or L.CHOOSE)
		end
	end
end }
K.chips = { function(f)
	f.c = {}
	for i = 1, 3 do
		local b = G.Button(f, (CW - 20) / 3, 30, "plain", 12)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * ((CW - 20) / 3 + 6), 0)
		b:Click(function() G.ToggleWant(f.item[i]) end)
		f.c[i] = b
	end
end, function(f, it)
	for i, b in ipairs(f.c) do
		b:SetShown(it[i] ~= nil)
		if it[i] then
			b:Set(L["T_" .. it[i]], "plain")
			b.bg:Color(G.Wants(it[i]) and C.panel or C.card)
			b.label:Tint((G.Wants(it[i]) and C.on or C.muted))
		end
	end
end }

---------------------------------------------------------------------------
-- Seiten. make(f) baut einmal, show(f) füllt.
---------------------------------------------------------------------------
local function list(f, top, bottom)
	local l = G.List(f, CW, K)
	l:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)
	l:SetSize(CW, f.h - top - bottom)
	return l
end
local function heading(f)
	f.title = G.Text(f, 20, C.text, "LEFT", CW - 10)
	f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
end

-- Apps auf der Startseite, wie beim Handy in einer Reihe
local APPS = {
	{ id = "market", tex = "Interface\\Icons\\INV_Misc_Bag_10", name = "Professions" },
	{ id = "port", icon = 10059, name = "Travel" },
	{ id = "svc", icon = 587, name = "Services", page = "services" },
	{ id = "notes", tex = "Interface\\Icons\\INV_Misc_Book_09", page = "notes" },
}
local function openApp(a)
	goHome()
	pages.shop.frame.list.off = 0
	if a.id == "market" then G.UseCart("ench") elseif a.id == "svc" then G.UseCart("svc") end
	app, page = a, a.page or "shop"
	refresh()
end
-- Hauptberufe: Verzauberkunst läuft, die anderen kommen später. Namen und Symbole kommen aus dem Spiel.
local SOON = { 2259, 2018, 2108, 3908, 4036 }
local function profession(id)
	local ok, n = pcall(function() return C_Spell.GetSpellName(id) end)
	return { id = "soon", soon = true, icon = id, name = ok and G.Str(n) or "?", sub = L.SOON }
end
-- Die drei Schritte einer Bestellung: Was? Material? Wer?
local function toStep(i)
	if i == 1 then app, cat, page = APPS[1], cat or "ench", "shop" else page = "cart" end
	refresh()
end
local function stepbar(f, now)
	f.steps = {}
	for i = 1, 3 do
		local b = G.Button(f, (CW - 12) / 3, 24, i == now and "main" or "plain", 12)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * ((CW - 12) / 3 + 6), 0)
		b:Set(i .. "  " .. (i == 2 and L.CART or L["STEP_" .. i]))
		if i < now then b:Click(function() toStep(i) end) elseif i > now then b:SetAlpha(0.5) b:EnableMouse(false) end
		f.steps[i] = b
	end
end
local function titleAt(f, y) f.title:ClearAllPoints() f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 4, y) end
function openTravel(kind)
	rideKind, page, cat, app = kind, "summon", nil, APPS[2]
	local f = pages.summon.frame
	f.e:SetText("")
	f.e:Hint()
	f.list.off = 0
	G.FindRides(kind)
	refresh()
end
G.OpenTravel = function(kind) G.Open("summon") openTravel(kind) end
local SECTIONS, sec = { "phone", "me", "sell", "priv", "ver" }, "phone"
local RED = "b3261e" -- fest, in jedem Design gleich
pages.home = { function(f)
	f.happy = CreateFrame("Frame", nil, f)
	f.happy:SetSize(CW, 58)
	f.happy:SetPoint("TOPLEFT", f, "TOPLEFT", 4, 0)
	K.happy[1](f.happy)
	f.run = CreateFrame("Frame", nil, f)
	f.run:SetSize(CW, 58)
	f.run:SetPoint("TOPLEFT", f, "TOPLEFT", 4, 0)
	K.running[1](f.run)
	local dock = G.Panel(f, C.card, CW, 88)
	dock:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -58)
	f.a = {}
	local w = CW / #APPS
	for i, a in ipairs(APPS) do
		local b = CreateFrame("Button", nil, dock)
		b:SetSize(w, 88)
		b:SetPoint("TOPLEFT", dock, "TOPLEFT", (i - 1) * w, 0)
		b.icon = G.Icon(b, 40) -- Symbole aus dem Spiel, darum ein Goldrahmen
		b.icon:SetTexture(a.tex or G.SpellIcon(a.icon))
		b.icon:SetPoint("TOP", b, "TOP", 0, -12)
		b.rim = b:CreateTexture(nil, "OVERLAY")
		b.rim:SetTexture(G.MEDIA .. "a_frame")
		b.rim:SetSize(54, 54)
		b.rim:SetPoint("CENTER", b.icon, "CENTER", 0, 0)
		b.t = G.Text(b, 13, C.text, "CENTER", w - 4)
		b.t:SetPoint("BOTTOM", b, "BOTTOM", 0, 10)
		b.t:SetText(a.name or L.NOTEBOOK)
		b:SetScript("OnClick", function() openApp(a) end)
		f.a[i] = b
	end
	f.early = G.Button(f, 132, 24, "plain", 12) -- noch in Arbeit; antippen zeigt die Version
	f.early:SetPoint("TOP", f, "TOP", 0, -154)
	f.early:Set("EARLY ACCESS")
	f.early.bg:Color(RED)
	f.early.label:Tint("ffffff")
	f.early:Click(function() G.Open("settings") sec = "ver" refresh() end)
	-- Der Händler winkt unten am Stand
	f.hero = G.Murloc(f, "h_idle")
	f.hero:SetFrameLevel(f:GetFrameLevel() + 2)
	f.hero:EnableMouse(true) -- anstupsen: er winkt und ruft
	f.hero:SetScript("OnMouseDown", function() f.hero.Greet() G.Mrgl() end)
	f.crew = {}
	for i = 1, 2 do -- zwei Freunde neben dem Stand
		local m = G.Murloc(f, nil, G.CREW[i], i == 1 and 0.45 or -0.45)
		m:SetSize(80, 88)
		m:SetPoint("BOTTOM", f, "BOTTOM", i == 1 and -146 or 146, -4)
		m:SetFrameLevel(f:GetFrameLevel() + 6)
		m:EnableMouse(true)
		m:SetScript("OnMouseDown", function() m.Greet() G.Mrgl() end)
		f.crew[i] = m
	end
	f:SetScript("OnShow", function() G.After(0.6, f.hero.Greet) end)
	f.hero:SetSize(126, 126)
	f.hero:SetPoint("BOTTOM", f, "BOTTOM", 0, 62)
	local front = CreateFrame("Frame", nil, f)
	front:SetAllPoints(f)
	front:SetFrameLevel(f:GetFrameLevel() + 5)
	f.stall = front:CreateTexture(nil, "ARTWORK")
	f.stall:SetTexture(G.MEDIA .. "h_stall")
	f.stall:SetSize(296, 296)
	f.stall:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
end, function(f)
	local run = G.char.order ~= nil
	f.happy:SetShown(not run)
	f.run:SetShown(run)
	if run then K.running[2](f.run) else K.happy[2](f.happy, {}) end
end }
pages.shop = { function(f)
	stepbar(f, 1)
	heading(f)
	f.back = G.Button(f, 90, 26, "plain", 12)
	f.back:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -31)
	f.back:Set(L.BACK)
	f.back:Click(function() if slotSel then slotSel = nil elseif cat then cat = nil else goHome() return end f.list.off = 0 refresh() end)
	f.e = G.Input(f, CW, 30, L.SEARCH)
	local go = G.Fill(f.e.box, C.mint, "btn", "BORDER") -- Lupe auf Bernstein am rechten Rand
	go:SetSize(40, 30)
	go:SetPoint("RIGHT", f.e.box, "RIGHT", 0, 0)
	local lens = G.Glyph(f.e.box, "search", 15, C.dark)
	lens:SetPoint("CENTER", go, "CENTER", 0, 0)
	f.e:SetPoint("BOTTOMRIGHT", f.e.box, "BOTTOMRIGHT", -46, 0)
	f.e:SetScript("OnTextChanged", function() f.e:Hint() if f.list then f.list.off = 0 refresh() end end)
	f.e:SetScript("OnEditFocusLost", function() f.e:Hint() end)
	f.go = G.Button(f, CW, 44, "main", 15)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.go:Click(function() page = "cart" refresh() end)
	f.list = list(f, 100, 52)
end, function(f)
	local travel = app and app.id == "port"
	local q = travel and "" or f.e:GetText():lower()
	local function hit(e) return q == "" or G.FullName(e):lower():find(q, 1, true) or e.en:lower():find(q, 1, true) end
	local function all(want, slotName) -- Rezepte nach Plätzen, das für mich Stärkste zuerst
		local out = {}
		for _, slot in ipairs(G.SLOTS) do
			local part, rank = {}, {}
			for _, e in ipairs(G.byIndex) do if e.slot == slot and not G.IsHidden(e) and want(e) and hit(e) then part[#part + 1] = e rank[e] = G.Fits(e) and G.Score(e) or 0 end end
			table.sort(part, function(a, b) if rank[a] ~= rank[b] then return rank[a] > rank[b] end if a.skill ~= b.skill then return a.skill > b.skill end return a.index < b.index end)
			if #part > 0 and slotName then out[#out + 1] = { k = "head", h = 28, text = L["SLOT_" .. slot] } end
			for _, e in ipairs(part) do out[#out + 1] = recipeItem(e) end
		end
		return out
	end
	local items, tileView = {}, not cat and q == ""
	local function suggest(x, make) -- Beste, Zweitbeste, Preis-Leistung für einen Platz; ist etwas anderes gewählt, steht es darunter
		local s, v, w = G.Suggestions(nil, { x.slot })[1], G.Suggestions("second", { x.slot })[1], G.Suggestions("cheap", { x.slot })[1]
		local seen = {}
		local function row(e, tag, color)
			local it = make(e)
			it.tag, it.color, it.place, it.n = tag, color, x.slot, math.max(1, x.miss)
			seen[e] = true
			items[#items + 1] = it
		end
		if s then
			row(s.e, w.priced and w.e == s.e and L.SUG_BOTH or L.SUG_BEST, C.best)
			if v.e ~= s.e and v.e ~= w.e then row(v.e, L.SUG_SECOND_N:format(v.share), C.value) end
			if w.e ~= s.e then row(w.e, (w.e == v.e and L.SUG_TWO or L.SUG_SHARE):format(w.share), w.e == v.e and C.value or C.cheap) end
		end
		local mine = chosen(x.slot)
		if mine and not seen[mine] then row(mine) end
		return seen
	end
	local gear = G.GearSlots()
	if travel then
		items[1] = { k = "go", h = 92, icon = 698, name = G.NAME .. " Summon", a = L.SUMMON_A, b = L.CAP_S:format(G.Money(G.CAP.Summon)), fn = function() openTravel("s") end }
		items[2] = { k = "go", h = 92, icon = 10059, name = G.NAME .. " Port", a = L.PORT_A, b = L.CAP_S:format(G.Money(G.CAP.Portal)), fn = function() openTravel("p") end }
	elseif cat == "Cool" then
		G.Look()
		local free, busy = {}, {}
		for _, e in ipairs(G.COOLDOWNS) do if hit(e) then local t = G.CoolOf(e) > 0 and free or busy t[#t + 1] = { k = "cool", h = 76, e = e } end end
		items[1] = { k = "info", h = 26, text = not G.City() and L.NOT_CITY or #free == 0 and G.Looking() and L.COOL_LOOK or L.COOL_HINT }
		if #free > 0 then items[#items + 1] = { k = "head", h = 28, text = L.COOL_NOW } end
		for _, x in ipairs(free) do items[#items + 1] = x end
		if #busy > 0 then items[#items + 1] = { k = "head", h = 28, text = L.COOL_NOT } end
		for _, x in ipairs(busy) do items[#items + 1] = x end
	elseif q ~= "" or slotSel == "*" then items = all(function() return true end, true)
	elseif tileView then
		local n, tiles = 0, {}
		for _, e in ipairs(G.byIndex) do if not G.IsHidden(e) then n = n + 1 end end
		tiles[1], tiles[2] = { id = "ench", icon = 7411, sub = L.N_RECIPES:format(n) }, { id = "Cool", icon = 17187, sub = L.SUB_Cool }
		for _, id in ipairs(SOON) do tiles[#tiles + 1] = profession(id) end
		for i = 1, #tiles, 2 do items[#items + 1] = { k = "tiles", h = 76, tiles[i], tiles[i + 1] } end
	elseif slotSel then
		local x = { n = 1, miss = 1 }
		for _, g in ipairs(gear) do if g.slot == slotSel then x = g end end
		local seen = suggest(x, recipeItem)
		for _, it in ipairs(all(function(e) return slotHas(slotSel, e) and not seen[e] end)) do
			it.place, it.n = slotSel, math.max(1, x.miss)
			items[#items + 1] = it
		end
	else
		for _, open in ipairs({ true, false }) do -- erst was fehlt, dann die fertigen Plätze (nur die Zeile)
			for _, x in ipairs(gear) do
				if (x.miss > 0) == open then
					items[#items + 1] = { k = "slot", h = 38, x = x }
					if open or chosen(x.slot) then suggest(x, function(e) return { k = "sug", h = 48, e = e } end) end
				end
			end
		end
		if #gear == 0 then items[1] = { k = "note", h = 90, a = L.NO_GEAR } end
		items[#items + 1] = { k = "more", h = 40, text = L.ALL, fn = function() slotSel = "*" f.list.off = 0 refresh() end }
	end
	if #items == 0 then items[1] = { k = "note", h = 90, a = L.EMPTY_LIST } end
	if G.char.order then table.insert(items, 1, { k = "running", h = 58 }) end
	local flow, top = not travel and not tileView, 0
	for _, b in ipairs(f.steps) do b:SetShown(flow) end
	f.title:SetShown(flow)
	f.back:SetShown(flow)
	titleAt(f, -33)
	f.title:SetText(q ~= "" and L.SEARCH or cat == "Cool" and L.CAT_Cool or slotSel == "*" and L.ALL or slotSel and L["SLOT_" .. slotSel] or L.GEAR_TITLE)
	if flow then top = 64 end
	f.e.box:SetShown(not travel)
	f.e.box:ClearAllPoints()
	f.e.box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)
	if not travel then top = top + 38 end
	local n = #G.char.cart
	f.go:SetShown(flow)
	f.go:Set(n > 0 and L.NEXT_N:format(n) or L.PICK_FIRST)
	f.go:On(n > 0, "main")
	f.list:ClearAllPoints()
	f.list:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)
	f.list:SetHeight(f.h - top - (flow and 50 or 0))
	f.list:Set(items)
end }

-- Wasser und Brot, Kisten, Unterschriften: Menge gleich hier wählen, dann Anbieter suchen
pages.services = { function(f)
	f.go = G.Button(f, CW, 46, "main", 15)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.go:Click(function() page = "checkout" if #G.offers == 0 then G.Ask() end refresh() end)
	f.hint = G.Text(f, 12, C.muted, "CENTER", CW - 8)
	f.hint:SetPoint("BOTTOM", f, "BOTTOM", 0, 54)
	f.hint:SetText(L.SVC_HINT)
	f.list = list(f, 0, 74)
end, function(f)
	local items, level = {}, G.Num(UnitLevel("player")) or 60
	if G.char.order then items[1] = { k = "running", h = 58 } end
	items[#items + 1] = { k = "head", h = 28, text = L.CAT_Food }
	local more = { k = "more", h = 40, text = (tiers and "-  " or "+  ") .. L.OTHER_TIERS, fn = function() tiers = not tiers refresh() end }
	for pass = 1, 2 do -- erst die beste Stufe für mich, darunter auf Wunsch die anderen
		for _, drink in ipairs({ true, false }) do
			local ranks, best = G.FoodTiers(drink)
			for _, e in ipairs(ranks) do
				if pass == 1 and e == best or pass == 2 and e ~= best and (tiers or G.CartLine(e.spell)) then
					items[#items + 1] = { k = "want", h = 62, e = e, max = e.max, tex = G.ItemIcon(e.item), a = (G.ShortName(e):gsub(" %(20%)$", "")), b = (pass == 1 and L.FOOD_BEST or L.FOOD_FROM):format(pass == 1 and level or e.use) }
				end
			end
		end
		if pass == 1 then items[#items + 1] = more end
	end
	items[#items + 1] = { k = "head", h = 28, text = L.CAT_Lock }
	local boxes = G.Boxes()
	for _, x in ipairs(boxes) do
		items[#items + 1] = { k = "want", h = 62, e = x.e, max = math.min(x.n, x.e.max), tex = G.SpellIcon(1804), a = x.n .. "x " .. table.concat(x.names, ", "), b = L.BOX_NEED:format(x.e.box) }
	end
	if #boxes == 0 then items[#items + 1] = { k = "info", h = 28, text = L.NO_BOXES } end
	f.list:Set(items)
	local where = (select(2, G.City()))
	f.go:Set(#G.char.cart == 0 and L.PICK_FIRST or not where and L.NOT_CITY or L.FIND)
	f.go:On(#G.char.cart > 0 and where, "main")
	f.go.label:SetFont(G.Font(), #G.char.cart > 0 and not where and 12 or 15, "")
end }

local function city() local _, n = G.City() return n end
pages.cart = { function(f)
	stepbar(f, 2)
	heading(f)
	titleAt(f, -33)
	f.list = list(f, 64, 172)
	f.scan = G.Panel(f, C.panel, CW, 52)
	f.scan:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 112)
	f.scan.a = G.Text(f.scan, 13, C.on, "LEFT", CW - 118)
	f.scan.a:SetPoint("TOPLEFT", f.scan, "TOPLEFT", 12, -8)
	f.scan.b = G.Text(f.scan, 11, C.onMuted, "LEFT", CW - 118)
	f.scan.b:SetPoint("TOPLEFT", f.scan, "TOPLEFT", 12, -29)
	f.scan.go = G.Button(f.scan, 86, 34, "main", 13)
	f.scan.go:SetPoint("RIGHT", f.scan, "RIGHT", -8, 0)
	f.scan.go:Set(L.CHECK)
	f.scan.go:Click(function() G.Scan((G.FullMats())) end)
	f.buy = G.Panel(f, C.panel, CW, 52)
	f.buy.a = G.Text(f.buy, 13, C.on, "LEFT", CW - 118)
	f.buy.a:SetPoint("TOPLEFT", f.buy, "TOPLEFT", 12, -8)
	f.buy.b = G.Text(f.buy, 11, C.onMuted, "LEFT", CW - 118)
	f.buy.b:SetPoint("TOPLEFT", f.buy, "TOPLEFT", 12, -29)
	f.buy.go = G.Button(f.buy, 86, 34, "main", 13)
	f.buy.go:SetPoint("RIGHT", f.buy, "RIGHT", -8, 0)
	f.buy.go:Set(L.BUY)
	f.buy.go:Click(function() G.BuyStart() page = "buy" refresh() end)
	f.est = G.Text(f, 14, C.soft, "LEFT", 190)
	f.est:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 80)
	f.sum = G.Text(f, 20, C.gold, "RIGHT", 160)
	f.sum:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 78)
	f.hint = G.Text(f, 11, C.muted, "LEFT", CW - 8)
	f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 58)
	f.go = G.Button(f, CW, 46, "main", 16)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.go:Click(function()
		if #G.char.cart == 0 then toStep(1) return end
		page = "checkout"
		if #G.offers == 0 then G.Ask() end
		refresh()
	end)
end, function(f)
	f.title:SetText(L.CART)
	local items, choice, them, ench = {}, false, true, false
	for _, c in ipairs(G.char.cart) do
		local e = G.bySpell[c.s]
		if not e.svc or e.cd then ench = true end
		if not e.svc and not G.HasBoundMats(e) then choice = true them = them and c.f end
	end
	them = choice and them
	if ench then
		items[1] = { k = "head", h = 26, text = L.MATS_Q }
		items[2] = { k = "who", h = 62, them = them, choice = choice }
	end
	if #G.char.cart > 0 then items[#items + 1] = { k = "head", h = 28, text = L.YOUR_PICK } end
	for _, c in ipairs(G.char.cart) do items[#items + 1] = { k = "cart", h = 58, c = c } end
	local miss, cost, blind = G.Missing()
	if #miss > 0 then
		items[#items + 1] = { k = "head", h = 28, text = L.MATS_LIST }
		for _, x in ipairs(miss) do items[#items + 1] = { k = "miss", h = 26, x = x } end
	elseif ench and not them then items[#items + 1] = { k = "info", h = 28, text = L.MATS_ALL } end
	local any = #items > 0
	if G.SmallCount() > 0 then items[#items + 1] = { k = "toggle", h = 60, key = "helpOut", plus = true, a = "Help another guy", b = L.HELP_OUT_S, fn = G.ClearOffers } end
	if not any then items[1] = { k = "note", h = 110, a = L.CART_EMPTY, b = L.CART_HINT } end
	f.list:Set(items)
	local ids, age = G.FullMats()
	f.scan:SetShown(#ids > 0)
	f.buy:SetShown(#miss > 0)
	f.buy:ClearAllPoints()
	f.buy:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, #ids > 0 and 170 or 112)
	f.buy.a:SetText(L.BUY_MISSING:format(#miss))
	f.buy.b:SetText(blind and L.BUY_NOPRICE or L.CA:format(G.Money(cost)))
	f.list:SetSize(CW, f.h - 64 - (112 + (#ids > 0 and 58 or 0) + (#miss > 0 and 58 or 0)))
	local i, n = G.ScanProgress()
	local fresh = G.PricesOk() and age
	if i then f.scan.a:SetText(L.SCANNING:format(i, n)) f.scan.b:SetText("")
	elseif fresh then
		f.scan.a:SetText(L.PRICES_FRESH:format(math.floor(age / 60)))
		f.scan.b:SetText(L.PRICES_LEFT:format(math.max(1, math.floor((G.FRESH - age) / 60))))
	else f.scan.a:SetText(L.PRICES_OLD) f.scan.b:SetText(L.PRICES_OLD_HINT) end
	f.scan.go:On(not i, "main")
	local sum, unknown = G.CartEstimate()
	f.est:SetText(any and L.ESTIMATE:format(G.CartCount()) or "")
	f.sum:SetText(any and (unknown and L.UNKNOWN or L.FROM:format(G.Money(sum))) or "")
	local short = any and G.Short(sum + cost)
	f.hint:SetText(short and L.GOLD_WARN:format(G.Money(short)) or any and L.ESTIMATE_HINT or "")
	f.hint:Tint(short and C.orange or C.muted)
	local where, ok = city(), G.PricesOk()
	f.go:Set(any and not ok and L.NEED_CHECK or any and not where and L.NOT_CITY or L.NEXT)
	f.go:On(any and ok and where and not i, "main")
	if not any then f.go:Set(L.FIND_ENCH) f.go:On(true, "main") end -- leer: gleich zum Aussuchen
	f.go.label:SetFont(G.Font(), any and ok and not where and 13 or 16, "")
end }

pages.summon = { function(f)
	heading(f)
	f.back = G.Button(f, 90, 28, "plain", 12)
	f.back:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
	f.back:Set(L.BACK)
	f.back:Click(function() app, cat, page = APPS[2], nil, "shop" refresh() end)
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 8)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -34)
	f.e = G.Input(f, CW, 30, L.RIDE_SEARCH)
	f.e.box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -54)
	f.e:SetScript("OnTextChanged", function() f.e:Hint() if f.list then f.list.off = 0 refresh() end end)
	f.e:SetScript("OnEditFocusLost", function() f.e:Hint() end)
	f.list = list(f, 92, 104)
	f.hint = G.Text(f, 12, C.muted, "LEFT", CW - 8)
	f.hint:SetWordWrap(true)
	f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 70)
	f.go = G.Button(f, CW, 34, "main", 13)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 34)
	f.go:Click(function()
		local o = G.ride and G.rides[G.ride]
		if o and G.PlaceOrder(o) then page = "orders" end
		refresh()
	end)
	f.again = G.Button(f, CW, 28, "plain", 12)
	f.again:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.again:Set(L.AGAIN)
	f.again:Click(function() if G.CanAsk(rideKind) then G.FindRides(rideKind, true) refresh() else openTravel("p") end end)
end, function(f)
	local port, may = rideKind == "p", G.CanAsk(rideKind)
	local function text(key) return L[(port and "PORT_" or "RIDE_") .. key] end
	f.title:SetText(port and L.PORT_WHERE or L.RIDE_WHERE)
	local all = G.SortedRides(f.e:GetText():lower())
	local items, last = {}, nil
	for _, o in ipairs(all) do
		local group = o.tier > 0 and L.RIDE_FRIENDS or o.zone
		if group ~= last then last = group items[#items + 1] = { k = "head", h = 28, text = group } end
		items[#items + 1] = { k = "ride", h = 72, o = o }
	end
	if not may then items[1] = { k = "note", h = 110, a = L.RIDE_CITY, b = L.RIDE_CITY_S }
	elseif #all == 0 then items[1] = { k = "note", h = 110, a = G.RidesLooking() and text("LOOK") or text("NONE"), b = G.RidesLooking() and "" or text("NONE_S") } end
	if G.RidesMore() then items[#items + 1] = { k = "more", h = 40, text = L.RIDE_MORE, fn = function() G.MoreRides() refresh() end } end
	f.list:Set(items)
	f.sub:SetText(#all > 0 and text("N"):format(G.RideCount()) or "")
	local o = G.ride and G.rides[G.ride]
	f.go:Set(not o and text("PICK") or L.RIDE_GO:format(o.zone, G.Money(o.total)))
	local miss = o and G.Short(o.total)
	f.go:On(o and not o.busy and not G.char.order and not miss or false, "main")
	f.hint:SetText(miss and L.GOLD_SHORT:format(G.Money(miss)) or may and text("HINT") or "")
	f.hint:Tint(miss and C.orange or C.muted)
	f.again:Set(may and L.AGAIN or G.NAME .. " Port")
	f.again:On(not may or not G.RidesLooking(), may and "plain" or "main")
end }

pages.checkout = { function(f)
	stepbar(f, 3)
	heading(f)
	f.sub = G.Text(f, 13, C.muted, "LEFT", CW - 8)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -30)
	f.list = list(f, 82, 128)
	f.hint = G.Text(f, 12, C.muted, "LEFT", CW - 8)
	f.hint:SetWordWrap(true)
	f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 90)
	f.go = G.Button(f, CW, 46, "main", 15)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 38)
	f.go:Click(function()
		for _, o in ipairs(G.offers) do if o.name == G.pick then
			if o.over and not G.PricesOk() then G.Scan((G.FullMats())) -- alte Preise: erst nachsehen, ob er wirklich zu teuer ist
			elseif o.over and armed ~= o.name .. o.total then armed = o.name .. o.total G.Print(L.OVER_WARN:format(o.name, o.over)) -- erst warnen, der zweite Klick bestellt
			elseif G.PlaceOrder(o) then page, armed = "orders", nil end
			break
		end end
		refresh()
	end)
	f.back = G.Button(f, CW / 2 - 3, 30, "plain", 12)
	f.back:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.back:Set(L.BACK)
	f.back:Click(function() page = G.char.cartKind == "svc" and "services" or "cart" refresh() end)
	f.again = G.Button(f, CW / 2 - 3, 30, "plain", 12)
	f.again:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	f.again:Set(L.AGAIN)
	f.again:Click(function() G.Ask() refresh() end)
end, function(f)
	f.title:SetText(L.WHO)
	local svc = G.char.cartKind == "svc"
	local top = svc and 0 or 29
	for _, b in ipairs(f.steps) do b:SetShown(not svc) end
	titleAt(f, -4 - top)
	f.sub:ClearAllPoints()
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -30 - top)
	f.list:ClearAllPoints()
	f.list:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -54 - top)
	f.list:SetHeight(f.h - 54 - top - 128)
	local where, items, pick = city(), {}, nil
	if not G.asked or f.asked ~= G.asked.id then f.asked, f.all = G.asked and G.asked.id, false end -- neue Suche: wieder nur die eigene Sprache
	local offers, hidden = G.SortedOffers(cheapest, f.all)
	local split
	if offers[1] and G.pick ~= offers[1].name and (not G.pick or not G.mine and G.Searching()) then G.pick = offers[1].name G.Verify(G.pick) end -- der Empfohlene ist schon ausgewählt; nach der Suche springt nichts mehr um
	for i, o in ipairs(offers) do
		if o.name == G.pick then pick = o end
		if not split and i > 1 and G.Foreign(o.lang) then split = true items[#items + 1] = { k = "head", h = 28, text = L.OTHER_HEAD } end
		local pay, full = payAll(o.lines, o.total), false
		for _, l in ipairs(o.lines or {}) do full = full or l.f end
		items[#items + 1] = { k = "offer", h = not pay and 88 or full and 118 or 104, o = o }
	end
	if #offers > 1 then table.insert(items, 1, { k = "sort", h = 38 }) end
	if #items == 0 then
		items[1] = { k = "note", h = 110, a = not where and L.NOT_CITY or G.Searching() and L.SEARCHING:format(where) or L.NOBODY,
			b = where and not G.Searching() and L.NOBODY_HINT or "" }
		local known = where and not G.Searching() and G.asked and G.KnownFor(G.asked.match) or 0
		if known > 0 then items[1].b = L.KNOWN_AWAY:format(known) end
		local n = 0
		for _ in pairs(G.dry) do n = n + 1 end
		if n > 0 and where then
			local more = G.Searching() or G.asked and G.asked.list and not G.asked.idle
			items[1].a, items[1].b = more and L.DRY_SEARCH or L.DRY, L.DRY_S:format(n)
			if not more then
				items[2] = { k = "more", h = 40, text = L.DRY_OWN, fn = function()
					G.SetMats(false)
					G.Ask()
					refresh()
				end }
			end
		end
		f.sub:SetText("")
	else f.sub:SetText(L.ACTIVE_IN:format(#offers + hidden, where or "?")) end
	local basket, part = G.Basket()
	if part then f.sub:SetText(L.HELP_PART:format(#basket, #G.char.cart)) end
	if hidden > 0 then items[#items + 1] = { k = "more", h = 40, text = L.OTHER_LANG:format(hidden), fn = function() f.all = true refresh() end } end
	if #offers > 0 and G.CanAskMore() then items[#items + 1] = { k = "more", h = 40, text = L.MORE_50:format(G.BATCH), fn = function() G.asked.more() refresh() end } end
	f.list:Set(items)
	local free = not G.char.order
	f.go:Set(pick and pick.guess and L.ASKING:format(pick.name) or pick and pick.busy and L.BUSY_BUTTON:format(pick.name, math.ceil(pick.wait / 60)) or pick and L.ORDER_AT:format(pick.name, G.Money(pick.total)) or L.PICK_SELLER)
	f.go:On(pick and not pick.guess and pick.stock and not pick.busy and free and G.PricesOk() and where, "main")
	local hint = pick and L.ORDER_HINT:format(pick.name) or ""
	if pick and pick.over and not pick.guess then
		local i = G.ScanProgress()
		if not G.PricesOk() then
			hint = L.OVER_OLD
			f.go:Set(i and L.SCANNING:format(G.ScanProgress()) or L.CHECK_ALL)
			f.go:On(not i, "main")
		else
			hint = L.OVER_WARN:format(pick.name, pick.over)
			if armed == pick.name .. pick.total then f.go:Set(L.OVER_GO:format(G.Money(pick.total))) end
		end
	end
	local miss = pick and not pick.guess and G.Short(pick.total)
	local later = not miss and pick and not pick.guess and G.Short(pick.total + (select(2, G.Missing())))
	if miss then
		hint = L.GOLD_SHORT:format(G.Money(miss))
		f.go:On(false)
	elseif later and not pick.over then hint = L.GOLD_WARN:format(G.Money(later)) end
	f.hint:SetText(hint)
	f.hint:Tint(pick and (pick.over or miss or later) and C.orange or C.muted)
	f.again:On(where and not G.Searching(), "plain")
end }

pages.orders = { function(f)
	heading(f)
	f.sub = G.Text(f, 13, C.gold, "LEFT", CW - 8)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -30)
	f.list = list(f, 54, 90)
	f.hint = G.Text(f, 12, C.muted, "LEFT", CW - 8)
	f.hint:SetWordWrap(true)
	f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 46)
	f.go = G.Button(f, CW, 38, "quiet", 13)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.go:Set(L.ORDER_END)
	f.go:Click(function() G.EndOrder() end)
end, function(f)
	local o = G.char.order
	f.go:SetShown(o ~= nil)
	if not o then
		f.title:SetText(L.ORDERS)
		f.sub:SetText("")
		f.hint:SetText("")
		return f.list:Set({ { k = "note", h = 110, a = L.ORDER_NONE, b = L.ORDER_NONE_HINT } })
	end
	f.title:SetText(L.ORDER_WITH:format(o.who))
	local buyer = o.role == "buyer"
	local here = G.PartyToken(o.who) or G.trade and G.SameName(G.trade.who, o.who)
	-- Der Kunde sieht erst, was in den Handel kommt, wenn der Anbieter angenommen hat und beide in der Gruppe sind.
	-- Klappt die Einladung nicht, geht es nach 40 Sekunden trotzdem weiter.
	local ready = o.state == "run" and (not buyer or here or time() - o.t > 40)
	f.go:Set(o.state == "wait" and L.ORDER_CANCEL or L.ORDER_END)
	if not ready then
		f.sub:SetText(o.state == "wait" and L.ORDER_WAIT:format(o.who) or L.ORDER_JOIN)
		f.hint:SetText(o.state == "wait" and "" or L.ORDER_JOIN_S)
		local items = { { k = "head", h = 28, text = L.ORDER_ITEMS .. ", " .. G.MoneyExact(o.total) } }
		for _, l in ipairs(o.lines) do items[#items + 1] = { k = "line", h = l.f and 54 or 40, l = l, buyer = buyer } end
		return f.list:Set(items)
	end
	f.sub:SetText(not buyer and not here and L.ORDER_INVITED:format(o.who) or L.ORDER_TOTAL .. ": " .. G.MoneyExact(o.total))
	local hint = L.ORDER_HOLD -- der erste offene Schritt entscheidet, welcher Hinweis hilft
	local i = 0
	for _, l in ipairs(o.lines) do
		i = i + G.StepCount(l)
		if not (o.done and o.done[i]) then local e = G.bySpell[l.s] if e.svc then hint = L["HINT_" .. e.slot] end break end
	end
	f.hint:SetText(buyer and hint or "")
	f.list:Set((steps(o)))
end }

pages.workshop = { function(f)
	heading(f)
	f.act = G.Panel(f, C.panel, CW, 52)
	f.act:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -36)
	f.act.a = G.Text(f.act, 15, C.on, "LEFT", CW - 80)
	f.act.a:SetPoint("TOPLEFT", f.act, "TOPLEFT", 12, -8)
	f.act.b = G.Text(f.act, 12, C.onMuted, "LEFT", CW - 80)
	f.act.b:SetPoint("TOPLEFT", f.act, "TOPLEFT", 12, -29)
	f.act.sw = G.Switch(f.act, function() G.char.active = not G.char.active G.Fire("ACTIVE") refresh() end)
	f.act.sw:SetPoint("RIGHT", f.act, "RIGHT", -10, 0)
	f.t = G.Text(f, 15, C.text, "LEFT", 104)
	f.t:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -103)
	f.std = G.Text(f, 12, C.muted, "RIGHT", 116)
	f.std:SetPoint("TOPRIGHT", f, "TOPRIGHT", -146, -104)
	f.e = G.MoneyInput(f, 30)
	f.e.box:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -96)
	f.e:SetScript("OnEditFocusGained", function() G.focus = f.e end)
	f.e:SetScript("OnEditFocusLost", function()
		G.focus = nil
		local v = G.ParseMoney(f.e:GetText())
		if v then G.char.defTip = v end
		refresh()
	end)
	f.tab = {}
	for i = 1, 2 do
		f.tab[i] = G.Button(f, CW / 2 - 3, 30, "plain", 12)
		f.tab[i]:SetPoint(i == 1 and "TOPLEFT" or "TOPRIGHT", f, i == 1 and "TOPLEFT" or "TOPRIGHT", 0, -134)
		f.tab[i]:Click(function() fullTab = i == 2 f.list.off = 0 refresh() end)
	end
	f.scan = G.Button(f, CW / 2 - 3, 30, "main", 12)
	f.scan:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -170)
	f.scan:Click(function() G.Scan(G.WorkIds()) refresh() end)
	f.rare = G.Button(f, CW / 2 - 3, 30, "plain", 12)
	f.rare:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -170)
	f.rare:Set(L.RARE_FILL)
	f.rare:Click(function() if G.focus then G.focus:ClearFocus() end G.FillRare() refresh() end)
	f.up = {}
	for i, v in ipairs({ 0, 0.1, 0.2, 0.3 }) do
		local b = G.Button(f, 43, 30, "plain", 12)
		b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(4 - i) * 46, -170)
		b:Click(function() if G.focus then G.focus:ClearFocus() end G.char.markup = v > 0 and v or nil refresh() end)
		b.v = v
		f.up[i] = b
	end
	f.list = list(f, 208, 22)
	f.foot = G.Text(f, 11, C.muted, "LEFT", CW - 8)
	f.foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 2)
end, function(f)
	local on, where = G.char.active, city()
	f.title:SetText(L.WORKSHOP)
	f.act.bg:Color(on and C.panel or C.idle)
	f.act.a:SetText(on and L.ACTIVE or L.PAUSED)
	f.act.b:SetText(not on and L.PAUSED_HINT or G.Away() and L.AWAY_HINT or where and L.ACTIVE_HINT:format(where) or G.Offers(G.SUMMON) and L.CAT_Summon .. ": " .. L.ACTIVE or L.ACTIVE_NOCITY)
	f.act.sw:Set(on)
	f.t:SetText(L.TIP_PER)
	local craft, rare = false, false -- kennt er überhaupt Verzauberungen, und welche mit eigener Formel?
	for _, e in ipairs(G.byIndex) do if not e.svc and G.char.known[e.spell] then craft = true rare = rare or not e.trainer end end
	if not craft then fullTab = false end
	f.std:SetText(craft and L.STANDARD or L.STD_FEE)
	if not f.e:HasFocus() then f.e:SetText(G.MoneyExact(G.char.defTip or 0)) end
	f.tab[1]:SetShown(craft)
	f.tab[2]:SetShown(craft)
	f.scan:SetShown(craft)
	f.list:ClearAllPoints()
	f.list:SetPoint("TOPLEFT", f, "TOPLEFT", 0, craft and -208 or -136)
	f.list:SetHeight(f.h - (craft and 208 or 136) - 22)
	f.tab[1]:Set(L.TAB_FEE, fullTab and "plain" or "main")
	f.tab[2]:Set(L.TAB_FULL, fullTab and "main" or "plain")
	local at, of = G.ScanProgress()
	f.scan:Set(at and L.SCANNING:format(at, of) or L.CHECK_ALL, "main")
	f.scan:On(not at, "main")
	f.rare:SetShown(rare and not fullTab)
	for _, b in ipairs(f.up) do
		b:SetShown(fullTab)
		b:Set(b.v == 0 and L.UP_OFF or "+" .. math.floor(b.v * 100 + 0.5) .. "%", (G.char.markup or 0) == b.v and "main" or "plain")
	end
	local items = {}
	local slots, taught = {}, false
	if not fullTab then
		for _, s in ipairs(G.SVC_SLOTS) do slots[#slots + 1] = s end
		table.insert(slots, 2, "Summon")
	end
	for _, s in ipairs(G.SLOTS) do slots[#slots + 1] = s end
	for _, slot in ipairs(slots) do
		local first = true
		for _, e in ipairs(G.SERVICES) do
			if e.slot == slot and G.char.known[e.spell] and G.OffersArea(slot) and not (e.fee and not first) then
				if first and not (e.fee and slots.svc) then items[#items + 1] = { k = "head", h = 28, text = e.fee and "Services" or L["CAT_" .. slot] } end
				if e.fee then slots.svc = true end
				first = false
				items[#items + 1] = { k = "tip", h = 68, e = e }
			end
		end
		for i = #G.byIndex, 1, -1 do
			local e = G.byIndex[i]
			local mine = e.slot == slot and G.char.known[e.spell] and G.OffersArea("ench")
			taught = taught or mine and e.trainer or false
			if mine and not e.trainer and (not fullTab or G.HasFull(e)) then
				if first then items[#items + 1] = { k = "head", h = 28, text = L["SLOT_" .. slot] } first = false end
				items[#items + 1] = { k = "tip", h = 68, e = e, full = fullTab }
			end
		end
	end
	if fullTab and #items > 0 then table.insert(items, 1, { k = "wrap", h = 50, text = (G.char.markup and L.UP_HINT:format(math.floor(G.char.markup * 100 + 0.5)) or L.FULL_HINT:format()) }) end
	if not fullTab and taught then table.insert(items, 1, { k = "toggle", h = 60, key = "noTrainer", a = L.TAUGHT, b = L.TAUGHT_S }) end
	if #items > 0 and not craft then items[#items + 1] = { k = "wrap", h = 46, text = L.ENCH_HINT } end
	if #items == 0 then
		local knows = next(G.char.known) ~= nil
		items[1] = { k = "note", h = 120, a = knows and L.NOTHING_OFFERED or L.KNOWN:format(0), b = knows and L.NOTHING_HINT or L.LEARN_HINT }
	end
	if not fullTab and G.CanArea("Cool") then table.insert(items, 1, { k = "toggle", h = 60, t = G.char.noOffer, key = "Cool", a = L.COOL_OFFER, b = L.COOL_OFFER_S }) end
	f.list:Set(items)
	local avg, votes = G.Rating("seller")
	f.foot:SetText(L.KNOWN:format(G.KnownCount()) .. (votes > 0 and "  ·  " .. L.RATING:format(("%.1f"):format(avg), votes) or ""))
end }

-- Einstellungen: oben nur Rubriken, die Schalter stehen dahinter
K.menu = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() from[f.item.to] = page page = f.item.to refresh() end)
	f.dot = G.Fill(f, C.tab, "btn", "BORDER")
	f.dot:SetSize(38, 38)
	f.dot:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetSize(20, 20)
	f.icon:SetPoint("CENTER", f.dot, "CENTER", 0, 0)
	G.Painted(f.icon, function() f.icon:SetVertexColor(G.RGB(C.nav)) end)
	f.icon:Repaint()
	f.name = G.Text(f, 15, C.text, "LEFT", CW - 100)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -12)
	f.sub = G.Text(f, 12, C.muted, "LEFT", CW - 100)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -33)
	f.go = G.Text(f, 16, C.muted, "RIGHT", 16)
	f.go:SetPoint("RIGHT", f, "RIGHT", -14, 3)
	f.go:SetText(">")
end, function(f, it)
	f.icon:SetTexture(G.MEDIA .. "i_" .. it.icon)
	f.name:SetText(it.a)
	f.sub:SetText(it.b)
end }
K.lang = { function(f)
	card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function()
		if G.db.lang == f.item.code then return end
		G.db.lang = f.item.code
		local fn = C_UI and C_UI.Reload or ReloadUI
		fn()
	end)
	f.ring = G.Fill(f, C.line, "dot", "BORDER")
	f.ring:SetSize(18, 18)
	f.ring:SetPoint("LEFT", f, "LEFT", 14, 3)
	f.name = G.Text(f, 14, C.text, "LEFT", CW - 60)
	f.name:SetPoint("LEFT", f, "LEFT", 44, 3)
end, function(f, it)
	local on = G.db.lang == it.code
	f.bg:Color(on and C.sel or C.card)
	f.ring:Color(on and C.mint or C.line)
	f.name:SetFont(it.font or G.Font(), 14, "")
	f.name:SetText(it.a)
end }
local function sub(title, fill) -- Unterseite mit Zurück-Knopf und Liste
	return { function(f)
		heading(f)
		f.back = G.Button(f, 90, 28, "plain", 12)
		f.back:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
		f.back:Set(L.BACK)
		f.back:Click(function() page = "settings" refresh() end)
		f.list = list(f, 38, 0)
	end, function(f)
		f.title:SetText(title())
		local items = {}
		fill(items)
		f.list:Set(items)
	end }
end
-- Eine Seite, vier Abschnitte. Die Knöpfe oben schalten um.
pages.settings = { function(f)
	heading(f)
	f.jump = {}
	local len, all = {}, 0 -- Breite nach Textlänge, die Reiter sind verschieden lang
	for i, id in ipairs(SECTIONS) do
		local n = 0
		for ch in L["SEC_" .. id]:gmatch("[^\128-\191]") do n = n + (ch:byte() >= 227 and 2 or 1) end
		len[i], all = n, all + n
	end
	local x = 0
	for i, id in ipairs(SECTIONS) do
		local w = 18 + (CW - 16 - 5 * 18) * len[i] / all
		local b = G.Button(f, w, 28, "plain", 11)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -34)
		b.label:SetWidth(w - 2)
		b:Set(L["SEC_" .. id])
		b:Click(function() if G.focus then G.focus:ClearFocus() end sec = id f.list.off = 0 refresh() end)
		f.jump[i], x = b, x + w + 4
	end
	f.list = list(f, 70, 0)
end, function(f)
	f.title:SetText(L.SETTINGS)
	local t = {}
	local function add(it) t[#t + 1] = it end
	for i, id in ipairs(SECTIONS) do f.jump[i]:Style(id == sec and "main" or "plain") end
	if sec == "phone" then
	add({ k = "design", h = 62, to = "themes", a = L.DESIGN, b = G.ThemeName() })
	add({ k = "size", h = 82 })
	add({ k = "design", h = 62, to = "lang", a = L.LANG, b = G.LangName((G.Lang())) })
	add({ k = "toggle", h = 60, key = "top", own = true, a = L.TOP_SET, b = L.TOP_SET_S })
	add({ k = "toggle", h = 60, key = "noHappy", a = L.HAPPY_TELL, b = L.HAPPY_TELL_S })
	add({ k = "toggle", h = 60, key = "noIntro", t = G.db, a = L.INTRO, b = L.INTRO_S })
	add({ k = "toggle", h = 60, key = "noSound", t = G.db, a = L.SOUND, b = L.SOUND_S })
	elseif sec == "me" then
	add({ k = "spec", h = 62 })
	add({ k = "more", h = 40, text = (adjust and "-  " or "+  ") .. L.ADJUST, fn = function() adjust = not adjust refresh() end })
	if adjust then
		add({ k = "head", h = 26, text = L.VALUES })
		for i = 1, #G.TAGS, 3 do add({ k = "chips", h = 36, G.TAGS[i], G.TAGS[i + 1], G.TAGS[i + 2] }) end
		add({ k = "wrap", h = 30, text = L.ONLY_CHAR .. " " .. L.META:format(G.META_DATE:match("%d+$") .. "." .. G.META_DATE:match("%-(%d+)%-") .. "." .. G.META_DATE:sub(1, 4)) })
	end
	elseif sec == "sell" then
	add({ k = "minfee", h = 60 })
	add({ k = "free", h = 82 })
	if G.CanLearn() then add({ k = "promo", h = 112, id = "learn" }) end -- ausgelernt oder kein herstellender Beruf: gibt es nicht
	add({ k = "stampmode", h = G.char.promo.stamp and 146 or 102 })
	add({ k = "toggle", h = 60, key = "noAccept", a = L.ACCEPT_SET, b = L.ACCEPT_SET_S })
	if G.CanBuff() then add({ k = "toggle", h = 60, key = "noBuff", a = L.BUFF_SET, b = L.BUFF_SET_HINT }) end
	add({ k = "design", h = 62, to = "thanks", a = L.THANKS_SET, b = G.char.noThanks and L.STATE_OFF or L.STATE_ON, go = L.EDIT })
	elseif sec == "ver" then
	add({ k = "design", h = 62, to = "changes", a = "Murlocal", b = L.VERSION:format(G.VERSION), go = L.CHANGES })
	add({ k = "early", h = 176 })
	else
	add({ k = "toggle", h = 60, key = "visible", own = true, a = L.VISIBLE, b = L.VISIBLE_S })
	add({ k = "toggle", h = 60, t = G.db, key = "noMsgs", a = L.MSG_ON, b = L.MSG_ON_S })
	if not G.db.noMsgs then add({ k = "toggle", h = 60, t = G.db, key = "noKeep", a = L.MSG_KEEP, b = L.MSG_KEEP_S }) end
	end
	f.list:Set(t)
end }
local ruler, tall = nil, {}
local function bulletHeight(text)
	if not ruler then
		ruler = G.Text(ui, 13, C.text, "LEFT", CW - 40)
		ruler:SetWordWrap(true)
		ruler:SetPoint("TOPLEFT", ui, "TOPLEFT", 0, 0)
		ruler:Hide()
	end
	if not tall[text] then ruler:SetText(text) tall[text] = math.max(16, G.Num(ruler:GetStringHeight()) or 16) + 5 end
	return tall[text]
end
pages.changes = sub(function() return L.CHANGES end, function(t)
	local de = G.Lang() == "deDE"
	for _, c in ipairs(G.CHANGES) do
		t[#t + 1] = { k = "head", h = 32, text = L.VERSION:format(c[1]) }
		for _, x in ipairs(de and c.de or c.en) do t[#t + 1] = { k = "bullet", h = bulletHeight(x), text = x } end
	end
end)
pages.lang = sub(function() return L.LANG end, function(t)
	local _, client = G.Lang()
	t[1] = { k = "lang", h = 46, a = L.LANG_AUTO:format((G.LangName(client))) }
	for _, l in ipairs(G.LANGS) do t[#t + 1] = { k = "lang", h = 46, code = l[1], a = l[2], font = G.LangFont(l[1]) } end
	t[#t + 1] = { k = "wrap", h = 46, text = L.LANG_HINT }
	t[#t + 1] = { k = "head", h = 30, text = L.ONLINE:format((G.LangName(G.Online()))) }
	t[#t + 1] = { k = "wrap", h = 60, text = L.ONLINE_S }
end)
K.wrap = { function(f)
	f.a = G.Text(f, 12, C.muted, "LEFT", CW - 20)
	f.a:SetWordWrap(true)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -6)
end, function(f, it) f.a:SetText(it.text) end }

pages.themes = { function(f)
	heading(f)
	f.back = G.Button(f, 90, 28, "plain", 12)
	f.back:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
	f.back:Set(L.BACK)
	f.back:Click(function() page = from.themes or "settings" refresh() end)
	f.list = list(f, 38, 0)
end, function(f)
	f.title:SetText(L.DESIGN)
	local items = {}
	for i = 1, #G.THEMES, 2 do items[#items + 1] = { k = "themes", h = 98, G.THEMES[i], G.THEMES[i + 1] } end
	f.list:Set(items)
end }

pages.thanks = { function(f)
	heading(f)
	f.back = G.Button(f, 90, 28, "plain", 12)
	f.back:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
	f.back:Set(L.BACK)
	f.back:Click(function() if G.focus then G.focus:ClearFocus() end page = from.thanks or "settings" refresh() end)
	f.on = G.Panel(f, C.card, CW, 48)
	f.on:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -40)
	local t = G.Text(f.on, 14, C.text, "LEFT", CW - 80)
	t:SetPoint("LEFT", f.on, "LEFT", 12, 0)
	t:SetText(L.THANKS_ON)
	f.sw = G.Switch(f.on, function() G.char.noThanks = not G.char.noThanks or nil refresh() end)
	f.sw:SetPoint("RIGHT", f.on, "RIGHT", -12, 0)
	f.box = {}
	local sample = { { s = 20034, q = 1 } } -- Kreuzfahrer als Beispiel
	for i, role in ipairs({ "buyer", "seller" }) do
		local y = -106 - (i - 1) * 164
		local h = G.Text(f, 14, C.head, "LEFT", 230)
		h:SetPoint("TOPLEFT", f, "TOPLEFT", 4, y)
		h:SetText(L["THANKS_AS_" .. role])
		local e = G.Input(f, CW, 64)
		e.box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, y - 28)
		e:ClearAllPoints()
		e:SetPoint("TOPLEFT", e.box, "TOPLEFT", 10, -9)
		e:SetSize(CW - 20, 46)
		e:SetMultiLine(true)
		e:SetMaxLetters(180)
		e.prev = G.Text(f, 12, C.muted, "LEFT", CW - 8)
		e.prev:SetWordWrap(true)
		e.prev:SetPoint("TOPLEFT", f, "TOPLEFT", 4, y - 98)
		local reset = G.Button(f, 84, 24, "plain", 11)
		reset:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, y + 3)
		reset:Set(L.RESET)
		reset:Click(function() e:ClearFocus() G.SetThanks(role, "") refresh() end)
		e:SetScript("OnTextChanged", function()
			local raw = e:GetText()
			e.prev:SetText(L.PREVIEW:format(G.ThanksText(role, sample, "Tilda", raw:gsub("%s", "") ~= "" and raw:gsub("[%c|]", " ") or G.THANKS[role])))
		end)
		e:SetScript("OnEditFocusGained", function() G.focus = e end)
		e:SetScript("OnEditFocusLost", function() G.focus = nil G.SetThanks(role, e:GetText()) refresh() end)
		f.box[role] = e
	end
	f.help = G.Text(f, 12, C.muted, "LEFT", CW - 8)
	f.help:SetWordWrap(true)
	f.help:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -440)
	f.help:SetText(L.THANKS_HELP)
end, function(f)
	f.title:SetText(L.THANKS_PAGE)
	f.sw:Set(not G.char.noThanks)
	for role, e in pairs(f.box) do if not e:HasFocus() then e:SetText(G.ThanksRaw(role)) end end
end }
pages.club = { function(f)
	f.list = list(f, 0, 0)
end, function(f)
	local items = { { k = "rank", h = 86 }, { k = "card", h = 88 } }
	local own = {}
	for who, c in pairs(G.db.fun.own or {}) do own[#own + 1] = { k = "card", h = 88, who = who, n = c.n, t = c.t } end
	table.sort(own, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.t > b.t end) -- die vollsten zuerst
	for i = 1, math.min(5, #own) do items[#items + 1] = own[i] end
	items[#items + 1] = { k = "head", h = 28, text = L.FEATS }
	for _, x in ipairs(G.FEATS) do items[#items + 1] = { k = "feat", h = 66, f = x } end
	f.list:Set(items)
end }
-- Bausteine für weitere Seiten (Pages.lua)
G.Ui = { pages = pages, K = K, CW = CW, CH = CH, list = list, heading = heading, card = card, refresh = function() refresh() end, frame = function() return ui end,
	page = function() return page end, shown = function() return ui ~= nil and ui:IsShown() end, go = function(p) page = p refresh() end }

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local SUB = { settings = true, themes = true, thanks = true, lang = true, changes = true } -- Seiten hinter dem Zahnrad
local HOME = { "home", "TAB_HOME", "home" }
local TABS = { { HOME, { "contacts", "CONTACTS", "person" }, { "messages", "MESSAGES", "chat" }, { "club", "CLUB", "trophy" } },
	{ HOME, { "cart", "CART", "cart" }, { "orders", "ORDERS", "orders" }, { "workshop", "WORKSHOP", "work" } } } -- überall, und in den Apps mit Korb
local WORK = { shop = true, services = true, cart = true, checkout = true, buy = true, orders = true, workshop = true }
local PARENT = { checkout = "cart", buy = "cart", contact = "contacts", thread = "messages", shop = "home", summon = "home", services = "home", notes = "home", note = "home", ask = "home" }


-- Statusleiste: echte Werte aus dem Spiel
local function cvar(name)
	local ok, v = pcall(C_CVar and C_CVar.GetCVar or GetCVar, name)
	return ok and G.Plain(v) == "1"
end
function G.Clock() -- wie die Uhr an der Minikarte: Serverzeit oder Ortszeit, 12 oder 24 Stunden
	local h, m = GetGameTime()
	h, m = G.Num(h) or 0, G.Num(m) or 0
	if cvar("timeMgrUseLocalTime") then h, m = tonumber(date("%H")) or h, tonumber(date("%M")) or m end
	if not cvar("timeMgrUseMilitaryTime") and GetLocale() == "enUS" then h = (h + 11) % 12 + 1 end
	return ("%02d:%02d"):format(h, m)
end
function G.Signal() -- Balken 1 bis 4, Verzögerung in ms
	local ok, _, _, home, world = pcall(GetNetStats)
	local ms = ok and math.max(G.Num(home) or 0, G.Num(world) or 0) or 0
	return ms < 70 and 4 or ms < 140 and 3 or ms < 280 and 2 or 1, ms
end
function G.Durability() -- 0 bis 1 über die ganze Ausrüstung
	local cur, max = 0, 0
	for slot = 1, 18 do
		local ok, c, m = pcall(GetInventoryItemDurability, slot)
		c, m = ok and G.Num(c), ok and G.Num(m)
		if c and m and m > 0 then cur, max = cur + c, max + m end
	end
	return max > 0 and cur / max or 1
end
local status
local function paintStatus()
	if not status or not ui:IsShown() then return end
	status.clock:SetText(G.Clock())
	local bars = G.Signal()
	local col = bars >= 3 and "ffffff" or bars == 2 and C.warn or C.bad
	for i, b in ipairs(status.bars) do
		local r, g, bl = G.RGB(i <= bars and col or "ffffff")
		b:SetColorTexture(r, g, bl, i <= bars and 1 or 0.28)
	end
	local d = G.Durability()
	status.fill:SetWidth(math.max(1, 18 * d))
	status.fill:SetColorTexture(G.RGB(d > 0.5 and "ffffff" or d > 0.2 and C.warn or C.bad))
	status.pct:SetText(math.floor(d * 100 + 0.5) .. "%")
end
local function buildStatus()
	status = { bars = {} }
	status.clock = G.Text(ui, 14, "ffffff", "CENTER", 60)
	status.clock:SetPoint("CENTER", ui, "TOPLEFT", 66, -31)
	local net = CreateFrame("Frame", nil, ui)
	net:SetSize(20, 18)
	net:SetPoint("CENTER", ui, "TOPRIGHT", -116, -30)
	net:EnableMouse(true)
	for i = 1, 4 do
		local b = net:CreateTexture(nil, "ARTWORK")
		b:SetSize(3, 2 + i * 2.5)
		b:SetPoint("BOTTOMLEFT", net, "BOTTOMLEFT", (i - 1) * 4.5, 3)
		status.bars[i] = b
	end
	tip(net, function() local _, ms = G.Signal() return L.SIGNAL:format(ms) end)
	local bat = CreateFrame("Frame", nil, ui)
	bat:SetSize(70, 18)
	bat:SetPoint("LEFT", net, "RIGHT", 6, 0)
	bat:EnableMouse(true)
	local case = bat:CreateTexture(nil, "ARTWORK")
	case:SetTexture(G.MEDIA .. "battery")
	case:SetSize(26, 13)
	case:SetPoint("LEFT", bat, "LEFT", 0, 0)
	case:SetVertexColor(1, 1, 1, 0.75)
	status.fill = bat:CreateTexture(nil, "OVERLAY")
	status.fill:SetSize(18, 7)
	status.fill:SetPoint("LEFT", bat, "LEFT", 3, 0)
	status.pct = G.Text(bat, 11, "ffffff", "LEFT", 36)
	status.pct:SetPoint("LEFT", case, "RIGHT", 4, 0)
	tip(bat, function() return L.BATTERY:format(math.floor(G.Durability() * 100 + 0.5)) end)
	C_Timer.NewTicker(5, function() G.Safe(paintStatus) end)
end
-- Größe: "Normal" ist 657 hoch, nie größer als der Bildschirm.
local BASE, SIZES = 657 / H, { small = 0.8, normal = 1, big = 1.25 }
local function place(s) -- gespeicherte Stelle in der jetzigen Größe
	local p = G.db.pos
	ui:ClearAllPoints()
	if p then ui:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", p[1] * (p[3] or 1) / s, p[2] * (p[3] or 1) / s)
	else ui:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end
end
function G.Resize()
	if not ui then return end
	local s = BASE * (SIZES[G.db.size] or 1)
	local high = G.Num(UIParent:GetHeight()) or 0
	if high > 0 then s = math.min(s, (high - 8) / H) end
	if math.abs((ui:GetScale() or 1) - s) > 0.001 then ui:SetScale(s) place(s) end
end
function goHome()
	if G.focus then G.focus:ClearFocus() end
	page, cat, app, slotSel, tiers = "home", nil, nil, nil, false
	local f = pages.shop.frame
	f.e:SetText("")
	f.e:Hint()
	f.list.off = 0
	refresh()
end
local function build()
	ui = CreateFrame("Frame", "MurlocalFrame", UIParent)
	ui:SetSize(W, H)
	ui:SetFrameStrata(G.db.top and "FULLSCREEN_DIALOG" or "DIALOG")
	ui:SetToplevel(true)
	place(1)
	G.Resize()
	ui:SetMovable(true)
	ui:SetClampedToScreen(true)
	ui:EnableMouse(true)
	ui:RegisterForDrag("LeftButton")
	ui:SetScript("OnDragStart", function() ui:StartMoving() end)
	ui:SetScript("OnDragStop", function() ui:StopMovingOrSizing() G.db.pos = { ui:GetLeft(), ui:GetBottom(), ui:GetScale() } end)
	ui:Hide()
	table.insert(UISpecialFrames, "MurlocalFrame") -- Esc schließt
	-- Display in Schichten, damit jedes Design nur Farben braucht: Grund, zwei Lichter, Zahnräder, Leisten, darüber das Gerät
	for i, n in ipairs({ "screen", "glow", "glow2", "gears", "top", "foot", "metal" }) do
		local t = ui:CreateTexture(nil, n == "metal" and "BORDER" or "BACKGROUND", nil, n == "metal" and 0 or i - 8)
		t:SetTexture(G.MEDIA .. "p_" .. n)
		t:SetAllPoints(ui)
		G.Painted(t, function()
			if n == "gears" then t:SetTexture(G.MEDIA .. "p_" .. (G.pal.wall or "gears")) end
			local r, g, b = G.RGB(C[n])
			t:SetVertexColor(r, g, b, G.pal[n .. "A"] or 1)
		end)
		t:Repaint()
	end
	ui.lagoon = ui:CreateTexture(nil, "BACKGROUND", nil, 0) -- Bild der Startseite, über allen Schichten des Designs
	ui.lagoon:SetTexture(G.MEDIA .. "p_lagoon")
	ui.lagoon:SetAllPoints(ui)
	buildStatus()
	local logo = ui:CreateTexture(nil, "ARTWORK")
	logo:SetTexture(G.MEDIA .. "logo")
	logo:SetSize(30, 30)
	logo:SetPoint("TOPLEFT", ui, "TOPLEFT", 28, -50)
	local name = G.Text(ui, 21, C.on, "LEFT", 190)
	name:SetPoint("LEFT", logo, "RIGHT", 8, 0)
	G.Fancy(name, 23)
	ui.name = name
	local function round(icon, x, fn)
		local b = G.Button(ui, 32, 32, "tab")
		b:SetPoint("TOPRIGHT", ui, "TOPRIGHT", x, -49)
		b.icon = G.Glyph(b, icon, 16, C.on)
		b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:Click(fn)
		return b
	end
	local cam = CreateFrame("Button", nil, ui) -- die Kamera im Gehäuse macht ein Bild
	cam:SetSize(30, 30)
	cam:SetPoint("CENTER", ui, "TOP", 0, -30)
	cam:SetFrameLevel(ui:GetFrameLevel() + 40)
	cam:SetScript("OnClick", function() G.Safe(G.Shoot) end)
	tip(cam, function() return L.CAMERA end)
	ui.cam = cam
	local flash = CreateFrame("Frame", nil, ui)
	flash:SetPoint("TOPLEFT", ui, "TOPLEFT", 14, -14)
	flash:SetPoint("BOTTOMRIGHT", ui, "BOTTOMRIGHT", -14, 14)
	flash:SetFrameLevel(ui:GetFrameLevel() + 58)
	flash:Hide()
	local white = flash:CreateTexture(nil, "OVERLAY")
	white:SetAllPoints(flash)
	white:SetColorTexture(1, 1, 1, 1)
	G.Listen("FLASH", function()
		local t0 = GetTime()
		G.After(0.6, function() flash:SetScript("OnUpdate", nil) flash:Hide() end)
		flash:Show()
		flash:SetScript("OnUpdate", function()
			local a = 0.8 - (GetTime() - t0) * 2
			if a <= 0 then flash:SetScript("OnUpdate", nil) flash:Hide() else flash:SetAlpha(a) end
		end)
	end)
	round("close", -26, function() ui:Hide() end)
	ui.set = round("gear", -64, function() pages.settings.frame.list.off = 0 page = (SUB[page]) and "home" or "settings" refresh() end)
	tip(ui.set, function() return L.SETTINGS end)
	for _, def in pairs(pages) do
		local f = CreateFrame("Frame", nil, ui)
		f.h = CH
		f:SetSize(CW, CH)
		f:SetPoint("TOPLEFT", ui, "TOPLEFT", 24, -90)
		def[1](f)
		def.frame = f
		f:Hide()
	end
	ui.tabs = {}
	local tw = CW / 4
	for i = 1, 4 do
		local b = CreateFrame("Button", nil, ui)
		b:SetSize(tw, 50)
		b:SetPoint("TOPLEFT", ui, "TOPLEFT", 24 + (i - 1) * tw, -634)
		b.pill = G.Fill(b, C.tab)
		b.pill:SetSize(54, 28)
		b.pill:SetPoint("TOP", b, "TOP", 0, -2)
		b.icon = G.Glyph(b, "home", 19)
		b.icon:SetPoint("CENTER", b.pill, "CENTER", 0, 0)
		b.t = G.Text(b, 11, C.onMuted, "CENTER", tw)
		b.t:SetPoint("BOTTOM", b, "BOTTOM", 0, 4)
		b.badge = G.Fill(b, C.bad, "dot", "OVERLAY")
		b.badge:SetSize(20, 20)
		b.badge:SetPoint("CENTER", b.pill, "TOPRIGHT", -8, -4)
		b.n = b:CreateFontString(nil, "OVERLAY")
		b.n:SetFont(G.Font(), 11, "")
		b.n:SetTextColor(1, 1, 1)
		b.n:SetPoint("CENTER", b.badge, "CENTER", 0, 0)
		b:SetScript("OnClick", function()
			if G.focus then G.focus:ClearFocus() end
			if b.to == "home" then goHome() return end
			page = b.to == "cart" and G.char.cartKind == "svc" and "services" or b.to
			if page == "contacts" then G.AskContacts() end
			refresh()
		end)
		ui.tabs[i] = b
	end
	local home = CreateFrame("Button", nil, ui) -- der Strich unten führt zur Startseite, wie beim Handy
	home:SetSize(130, 14)
	home:SetPoint("BOTTOM", ui, "BOTTOM", 0, 13)
	home:SetScript("OnClick", function() goHome() end)
	tip(home, function() return L.GO_HOME end)
	local glass = CreateFrame("Frame", nil, ui) -- Spiegelung über allem, lässt Klicks durch
	glass:SetAllPoints(ui)
	glass:EnableMouse(false)
	glass:SetFrameLevel(ui:GetFrameLevel() + 60)
	local shine = glass:CreateTexture(nil, "OVERLAY")
	shine:SetTexture(G.MEDIA .. "glass")
	shine:SetAllPoints(glass)
	ui:SetScript("OnShow", function() G.Resize() if G.City() then G.EnsureChannel() end refresh() G.Safe(G.Intro, ui) end)
	ui:SetScript("OnHide", function() G.StopIntro() if G.focus then G.focus:ClearFocus() end end)
end
function refresh()
	if not ui or not ui:IsShown() then return end
	for key, def in pairs(pages) do def.frame:SetShown(key == page) end
	local at = PARENT[page] or page
	for i, t in ipairs(TABS[WORK[page] and 2 or 1]) do
		local n = t[1] == "cart" and G.CartCount() or t[1] == "orders" and G.char.order and 1 or t[1] == "messages" and math.min(99, G.Unread()) or 0
		local b, on = ui.tabs[i], at == t[1]
		if b.to ~= t[1] then
			b.to = t[1]
			b.icon:SetTexture(G.MEDIA .. "i_" .. t[3])
			b.t:SetText(L[t[2]])
		end
		b.pill:SetShown(on)
		b.icon:Tint((on and C.nav or C.onMuted))
		b.t:Tint((on and C.nav or C.onMuted))
		b.badge:SetShown(n > 0)
		b.n:SetText(n > 0 and tostring(n) or "")
	end
	ui.set:Style((SUB[page]) and "main" or "tab")
	ui.set.icon:Tint(((SUB[page]) and C.dark or C.on))
	local name = page == "summon" and G.NAME .. (rideKind == "p" and " Port" or " Summon") or (page == "shop" or page == "services") and app and app.name and G.NAME .. " " .. app.name or G.NAME
	ui.name:SetFont(G.Font(), #name > 15 and 17 or 21, "")
	G.Fancy(ui.name, #name > 15 and 18 or 23)
	ui.name:SetText(name)
	ui.lagoon:SetShown(page == "home")
	paintStatus()
	G.Safe(pages[page][2], pages[page].frame)
end
-- Fragt das Spiel selbst etwas ("Einladung annehmen?"), macht das Handy so lange Platz
local level
C_Timer.NewTicker(0.2, function()
	if not ui or not ui:IsShown() then return end
	G.Safe(G.Resize)
	local asked = false
	for i = 1, 4 do local p = _G["StaticPopup" .. i] if p and p:IsShown() then asked = true end end
	local want = asked and "HIGH" or G.db.top and "FULLSCREEN_DIALOG" or "DIALOG"
	if want ~= level then level = want ui:SetFrameStrata(want) end
end)
local waiting
local function later() -- viele Meldungen auf einmal: nur einmal neu zeichnen
	if waiting or not ui or not ui:IsShown() then return end
	waiting = true
	G.After(0.1, function() waiting = false refresh() end)
end
function G.Open(p)
	if not G.db then return end
	if not ui then build() end
	if p == "shop" then app = APPS[1] slotSel = nil G.UseCart("ench") elseif p == "services" then app = APPS[3] G.UseCart("svc") end
	if p == "settings" then sec = "phone" pages.settings.frame.list.off = 0 end
	if p == "contacts" then G.AskContacts() end
	page = p or page
	if page == "home" and not G.db.asked then page = "ask" end
	G.Fire("OPENED")
	if ui:IsShown() then refresh() else ui:Show() end
end
function G.Toggle() if ui and ui:IsShown() then ui:Hide() else -- immer bei Home anfangen, nur ein laufender Auftrag geht vor
	if ui then goHome() end
	G.Open(G.char and G.char.order and "orders" or "home")
end end
function Murlocal_Toggle() G.Safe(G.Toggle) end
G.Listen("FINISHED", function(o) -- Help another guy: jetzt der Rest bei einem Ausgelernten
	if o.role == "buyer" and o.split and #G.char.cart > 0 then G.Print(L.HELP_NEXT) page = G.char.cartKind == "svc" and "services" or "cart" refresh() end
end)
G.Listen("NEXT", function() if G.lastTravel and page == "orders" then page = "summon" end if page == "orders" and #G.offers > 0 then page = "checkout" end refresh() end) -- gleich den nächsten aussuchen
for _, m in ipairs({ "CHANGED", "SCAN" }) do G.Listen(m, later) end
for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "TRAIT_CONFIG_UPDATED", "SKILL_LINES_CHANGED" }) do G.On(e, later) end

---------------------------------------------------------------------------
-- Anfrage beim Handwerker
---------------------------------------------------------------------------
local ask
local function buildAsk()
	ask = CreateFrame("Frame", "MurlocalRequest", UIParent)
	ask:SetSize(CW + 32, 361)
	ask:SetFrameStrata("TOOLTIP") -- immer über dem Handy
	ask:SetPoint("TOP", UIParent, "TOP", 0, -140)
	ask:EnableMouse(true)
	local edge = G.Fill(ask, C.mint, "big")
	edge:SetAllPoints(ask)
	local body = G.Fill(ask, C.screen, "big", "BORDER")
	body:SetPoint("TOPLEFT", ask, "TOPLEFT", 2, -2)
	body:SetPoint("BOTTOMRIGHT", ask, "BOTTOMRIGHT", -2, 2)
	ask.a = G.Text(ask, 18, C.head, "LEFT", CW)
	ask.a:SetPoint("TOPLEFT", ask, "TOPLEFT", 18, -16)
	ask.a:SetText(L.NEW_ORDER)
	ask.b = G.Text(ask, 13, C.text, "LEFT", CW - 8)
	ask.b:SetWordWrap(true)
	ask.b:SetPoint("TOPLEFT", ask, "TOPLEFT", 18, -42)
	ask.s = G.Text(ask, 12, C.gold, "LEFT", CW - 8)
	ask.s:SetPoint("TOPLEFT", ask, "TOPLEFT", 18, -76)
	ask.t = G.Text(ask, 12, C.gold, "LEFT", CW - 8)
	ask.t:SetPoint("TOPLEFT", ask, "TOPLEFT", 18, -91)
	ask.list = G.List(ask, CW, K)
	ask.list:SetPoint("TOPLEFT", ask, "TOPLEFT", 16, -111)
	ask.list:SetSize(CW, 128)
	ask.c = G.Text(ask, 12, C.muted, "LEFT", CW - 8)
	ask.c:SetPoint("TOPLEFT", ask, "TOPLEFT", 18, -249)
	ask.d = G.Text(ask, 12, C.muted, "LEFT", CW - 8)
	ask.d:SetWordWrap(true)
	ask.d:SetPoint("TOPLEFT", ask, "TOPLEFT", 18, -267)
	ask.d:SetText(L.ACCEPT_HINT)
	ask.no = G.Button(ask, CW / 2 - 3, 42, "plain", 14)
	ask.no:SetPoint("BOTTOMLEFT", ask, "BOTTOMLEFT", 16, 14)
	ask.no:Set(L.DECLINE)
	ask.no:Click(function() G.Answer(false) end)
	ask.yes = G.Button(ask, CW / 2 - 3, 42, "main", 14)
	ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOMRIGHT", -16, 14)
	ask.yes:Set(L.ACCEPT)
	ask.yes:Click(function() G.Answer(true) G.Open("orders") end)
end
G.Listen("REQUEST", function()
	local r = G.request
	if not r then if ask then ask:Hide() end return end
	if not ask then buildAsk() end
	local n, items = 0, {}
	for i, l in ipairs(r.lines) do n = n + l.q items[i] = { k = "line", h = l.f and 54 or 40, l = l } end
	ask.b:SetText(L.NEW_ORDER_FROM:format(G.Foreign(r.lang) and r.who .. " (" .. G.LangTag(r.lang) .. ")" or r.who, n, G.MoneyExact(r.total)))
	local rep, tip = r.votes and L.RATING:format(("%.1f"):format(r.stars), r.votes), r.tip and L.TIP_AVG:format(G.Money(r.tip))
	ask.s:SetText(rep or tip or "")
	ask.t:SetText(rep and tip or "")
	ask.c:SetText(not r.full and "" or r.own and L.PRICE_DIFF:format(G.Money(r.own)) or L.PRICE_NOCHECK)
	ask.c:Tint((r.own and r.own > r.total * 1.1 and C.orange or C.muted))
	ask:Show()
	ask.list:Set(items, true)
end)

---------------------------------------------------------------------------
-- Minikarte und Befehl
---------------------------------------------------------------------------
G.Listen("READY", function()
	if Minimap then
		local b = CreateFrame("Button", "MurlocalMinimapButton", Minimap)
		b:SetSize(31, 31)
		b:SetFrameStrata("MEDIUM")
		local t = b:CreateTexture(nil, "ARTWORK")
		t:SetTexture(G.MEDIA .. "minimap")
		t:SetSize(22, 22)
		t:SetPoint("CENTER", b, "CENTER", 0, 0)
		local ring = b:CreateTexture(nil, "OVERLAY") -- derselbe goldene Rand wie bei anderen Addons
		ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
		ring:SetSize(50, 50)
		ring:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		local function place()
			local a = math.rad(G.db.angle or 200)
			local r = Minimap:GetWidth() / 2 + 8
			b:ClearAllPoints()
			b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
		end
		place()
		b:RegisterForDrag("LeftButton")
		b:SetScript("OnClick", function() Murlocal_Toggle() end)
		b:SetScript("OnDragStart", function()
			b:SetScript("OnUpdate", function()
				local x, y = GetCursorPosition()
				local mx, my = Minimap:GetCenter()
				local s = Minimap:GetEffectiveScale()
				G.db.angle = math.deg(math.atan2(y / s - my, x / s - mx))
				place()
			end)
		end)
		b:SetScript("OnDragStop", function() b:SetScript("OnUpdate", nil) end)
	end
	G.Print(L.LOADED)
end)
SLASH_MURLOCAL1, SLASH_MURLOCAL2 = "/murlocal", "/mrgl"
SlashCmdList.MURLOCAL = function(msg)
	if not G.db then return end
	local cmd, who = tostring(msg or ""):match("^%s*(%a+)%s+(.-)%s*$")
	if tostring(msg):match("^%s*scan") then return G.ScanReport() end
	if cmd == "block" and who ~= "" then G.db.blocked[who] = true G.Print("block: " .. who)
	elseif cmd == "unblock" and who ~= "" then G.db.blocked[who] = nil G.Print("unblock: " .. who)
	else Murlocal_Toggle() end
end
