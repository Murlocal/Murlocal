-- Was Leute bei der Stange hält: Erfolge mit Titeln, Happy Hour, Lehrlingsrabatt und Stempelkarte.
local _, G = ...
local L = G.L

---------------------------------------------------------------------------
-- Happy Hour nach Realmzeit, also in Europa, Amerika und Asien jeweils zur selben Uhrzeit am Abend:
--   17:30 bis 18:30: alle Erfolge zählen doppelt
--   Reisen 18:30 bis 20:30, wenn viele raiden: Portale und Beschwörungen kosten bei allen die Hälfte, aber nicht unter 50 Silber
---------------------------------------------------------------------------
local HOUR = 3600
local function serverNow() -- Sekunden in Realmzeit
	local ok, v = pcall(function() return C_DateAndTime.GetServerTimeLocal() end)
	v = ok and G.Num(v) or nil
	if v then return v end
	local h, m = GetGameTime()
	return math.floor(time() / 86400) * 86400 + (G.Num(h) or 0) * HOUR + (G.Num(m) or 0) * 60
end
G.HAPPY = { ench = { 17.5 * HOUR, HOUR }, travel = { 18.5 * HOUR, 2 * HOUR } }
function G.Happy(grace, kind) -- läuft?, Sekunden bis zum Ende oder bis zum nächsten Beginn, Uhrzeit des Beginns
	local now, w = serverNow(), G.HAPPY[kind or "ench"]
	local day = math.floor(now / 86400)
	for d = day, day + 1 do
		local start = d * 86400 + w[1]
		if now < start then return false, start - now, w[1] end
		if now < start + w[2] + (grace or 0) then return true, start + w[2] - now, w[1] end
	end
	return false, 0, 0
end
function G.HappyNext() -- die laufende, sonst die nächste
	local a, b = { G.Happy(nil, "ench") }, { G.Happy(nil, "travel") }
	if a[1] or not b[1] and a[2] <= b[2] then return "ench", unpack(a) end
	return "travel", unpack(b)
end
function G.TravelHalf(tip) return math.min(tip, math.max(5000, math.ceil(tip / 200) * 100)) end -- wer von Hand unter 50 Silber geht, behält seinen Preis
function G.Span(sec) -- "2 Std. 14 Min."
	local m = math.max(1, math.ceil(sec / 60))
	return m >= 60 and L.SPAN_H:format(math.floor(m / 60), m % 60) or L.SPAN_M:format(m)
end

---------------------------------------------------------------------------
-- Aktionen des Anbieters: Preis für genau diesen Kunden
---------------------------------------------------------------------------
-- Allgemeine Stempelkarte: Der Kunde sammelt bei allen Anbietern (je Anbieter einen Stempel am Tag). Mit voller Karte kostet der
-- nächste Auftrag bei jedem, der mitmacht, den halben Tip. Ohne Server kann niemand die Karte prüfen, deshalb nimmt jeder
-- Anbieter vom selben Kunden höchstens alle drei Tage eine volle Karte an.
-- promo.stamp des Anbieters: nil = keine Karte, "all" = nimmt die allgemeine Karte, "own" = eigene Karte. Bei "own" zählt der Anbieter
-- selbst mit (char.ownCards) und schickt den Stand mit dem Angebot; diese Aufträge geben keinen allgemeinen Stempel.
-- Aufträge nur aus Rezepten mit seelengebundenen Mats zählen nirgends.
G.STAMPS = 10
local REDEEM = 3 * 86400
function G.Stamps() return G.db.fun.card or 0 end
function G.CardFull() return G.Stamps() >= G.STAMPS end
local function accepts(who) local t = G.char.stamped and G.char.stamped[who] return not t or time() - t >= REDEEM end
function G.OwnStamps(who) local c = G.char.ownCards and G.char.ownCards[who] return c and c.n or 0 end
local function stampable(lines) for _, l in ipairs(lines) do if not G.HasBoundMats(G.bySpell[l.s]) then return true end end return false end
-- Lehrlingsangebot: nur für Charaktere, die in einem herstellenden Beruf noch Skillpunkte bekommen. Sammelberufe zählen nicht.
-- Ausgelernte können es nicht einschalten, sonst käme man damit unverdient in der Suche nach oben.
local CRAFT = { [164] = true, [165] = true, [171] = true, [197] = true, [202] = true, [333] = true } -- Schmied, Lederer, Alchemist, Schneider, Ingenieur, Verzauberer
function G.CanLearn()
	if type(GetProfessions) ~= "function" then return false end
	local a, b = GetProfessions()
	for _, i in pairs({ a or 0, b or 0 }) do
		local r = { pcall(GetProfessionInfo, i) }
		local skill = r[1] and CRAFT[G.Num(r[8]) or 0] and G.Num(r[4]) or nil
		if skill and skill > 0 and skill < 300 then return true end
	end
	return false
end
function G.Learns(spell) return G.char.promo.learn and G.char.skill[spell] == true and G.EnchLow() or false end
-- Preis, "l" (Lehrling), "h" (Happy Hour), "s" (allgemeine Karte voll), "o" (eigene Karte voll), "g" (Gilde oder Freund, kostenlos) oder nil. Rezepte mit seelengebundenen Mats bleiben beim vollen Preis.
function G.FreeFor(who) return who and (G.char.guildFree and G.InGuild(who) or G.char.friendFree and G.IsFriend(who)) or false end
-- Mindestbetrag je Auftrag: gilt für die Summe der Gebühren, nicht bei kostenlos, Lehrling oder eingelöster Karte
function G.MinFee(sum, why, travel) return not travel and sum > 0 and why ~= "s" and why ~= "o" and math.max(sum, G.char.minFee or 0) or sum end -- nicht für reine Reisen
function G.PriceFor(spell, who, grace, card) -- card: der Kunde will eine volle Karte einlösen
	local tip, p = G.Tip(spell), G.char.promo
	if tip > 0 and G.FreeFor(who) then return 0, "g" end
	if G.CapOf(G.bySpell[spell]) then -- Reisen: eigene Happy Hour bei allen, sonst keine Aktionen auf den Preis
		if tip > 0 and G.Happy(grace, "travel") then return G.TravelHalf(tip), "h" end
		return tip
	end
	if tip == 0 or G.HasBoundMats(G.bySpell[spell]) then return tip end
	if G.Learns(spell) then return 0, "l" end
	local half = math.ceil(tip / 200) * 100
	if half > tip then half = tip end
	if p.stamp == "all" and card and accepts(who) then return half, "s" end
	if p.stamp == "own" and G.OwnStamps(who) >= G.STAMPS then return half, "o" end
	return tip
end
-- Skillpunkte: beim offenen Berufsfenster merken, welche Rezepte noch Punkte bringen
local function learnSkill()
	local T = C_TradeSkillUI
	if not T or not T.GetRecipeInfo then return end
	for _, fn in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember" }) do
		if T[fn] then local ok, v = pcall(T[fn]) if ok and G.Plain(v) then return end end
	end
	local info = T.GetBaseProfessionInfo and T.GetBaseProfessionInfo()
	if type(info) ~= "table" or G.Num(info.professionID) ~= 333 then return end
	for _, e in ipairs(G.byIndex) do
		local ok, r = pcall(T.GetRecipeInfo, e.spell)
		if ok and type(r) == "table" and G.Plain(r.learned) == true then G.char.skill[e.spell] = G.Plain(r.canSkillUp) == true or nil end
	end
	G.Fire("CHANGED")
end
local wait
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE" }) do
	G.On(e, function() if not wait then wait = true G.After(1, function() wait = false learnSkill() end) end end)
end

---------------------------------------------------------------------------
-- Erfolge. n = Stufen, p = Punkte je Stufe. Neue nur anhängen oder ergänzen, die Schlüssel nie ändern.
---------------------------------------------------------------------------
G.FEATS = {
	{ id = "sold", n = { 1, 10, 50, 200, 1000 }, p = { 1, 2, 4, 8, 15 } },
	{ id = "customers", n = { 5, 25, 100 }, p = { 2, 4, 8 } },
	{ id = "crafts", n = { 25, 100, 500 }, p = { 1, 3, 8 } },
	{ id = "bought", n = { 1, 10, 50, 200 }, p = { 1, 2, 4, 8 } },
	{ id = "sellers", n = { 5, 25, 100 }, p = { 2, 4, 8 } },
	{ id = "happy", n = { 1, 10, 50 }, p = { 1, 3, 6 } },
	{ id = "learn", n = { 5, 25, 100 }, p = { 1, 3, 6 } },
	{ id = "helped", n = { 1, 10, 50 }, p = { 1, 3, 6 } }, -- als Kunde bei einem Lehrling bestellt
	{ id = "generous", n = { 10000, 100000, 1000000 }, p = { 1, 3, 6 }, money = true },
	{ id = "thanks", n = { 5, 50, 250 }, p = { 1, 2, 4 } },
	{ id = "sidekick", n = { 1, 10, 50 }, p = { 2, 4, 8 } }, -- Help another guy
	{ id = "Summon", n = { 5, 50, 250 }, p = { 1, 3, 6 } },
	{ id = "Portal", n = { 5, 50, 250 }, p = { 1, 3, 6 } },
	{ id = "Lock", n = { 10, 100, 500 }, p = { 1, 3, 6 } },
	{ id = "Food", n = { 10, 100, 500 }, p = { 1, 3, 6 } },
	{ id = "gear", n = { 1 }, p = { 3 } },
	{ id = "themes", n = { 10 }, p = { 1 } },
}
G.TITLES = { 0, 5, 15, 35, 70, 120 } -- ab so vielen Punkten: Neuling, Lehrling, Geselle, Meister, Großmeister, Legende
local function count(id) return G.db.fun and G.db.fun.n[id] or 0 end
G.FeatCount = count
function G.FeatTier(f) local t, c = 0, count(f.id) for i, n in ipairs(f.n) do if c >= n then t = i end end return t end
function G.Points()
	local sum = 0
	for _, f in ipairs(G.FEATS) do for i = 1, G.FeatTier(f) do sum = sum + f.p[i] end end
	return sum
end
function G.TitleFor(points) local t = 1 for i, n in ipairs(G.TITLES) do if points >= n then t = i end end return t end
local function bump(id, by, set)
	local f
	for _, x in ipairs(G.FEATS) do if x.id == id then f = x end end
	if not f then return end
	local before, title = G.FeatTier(f), G.TitleFor(G.Points())
	if not set and id ~= "happy" and G.Happy(600, "ench") then by = by * 2 end -- Happy Hour: alle Erfolge doppelt
	G.db.fun.n[id] = set and math.max(count(id), by) or count(id) + by
	local after = G.FeatTier(f)
	if after > before then
		G.Fire("TOAST", L.FEAT_DONE, L["FEAT_" .. id] .. (#f.n > 1 and " " .. ("I"):rep(after):gsub("IIIII", "V"):gsub("IIII", "IV") or ""))
		local now = G.TitleFor(G.Points())
		if now > title then G.Fire("TOAST", L.NEW_TITLE, L["TITLE_" .. now]) end
	end
end
G.Bump = bump
local function meet(set, who) -- neue Person? merkt sich höchstens 300 Namen
	local t = G.db.fun[set]
	if t[who] then return false end
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	if n < 300 then t[who] = true end
	return true
end
G.Listen("READY", function()
	local db, ch = G.db, G.char
	db.fun = db.fun or {}
	for _, k in ipairs({ "n", "met", "from", "themes", "own" }) do db.fun[k] = db.fun[k] or {} end
	ch.promo, ch.skill, ch.ownCards = ch.promo or {}, ch.skill or {}, ch.ownCards or {}
	if ch.learnMax then ch.learnMax, ch.promo.learn = nil, true end -- 0.11.6 hat es bei 300 ausgeschaltet
	if not ch.learnSet then ch.learnSet, ch.promo.learn = true, true end -- Lehrlingsangebot: von Anfang an an
	if ch.promo.stamp == true then ch.promo.stamp = "all" end -- bis 0.3.2 nur an oder aus
end)
-- Ein Auftrag ist fertig. Damit niemand mit dem eigenen Twink punktet, zählen je Person höchstens drei Aufträge am Tag.
G.Listen("FINISHED", function(o)
	local seller = o.role == "seller"
	local extra = math.max(0, (o.paid or 0) - o.total)
	if seller then
		local s = G.char.stats
		s.orders = s.orders + 1
		local recent = {} -- Aufträge der letzten 24 Stunden, für die Fairness in den Listen
		for _, t in ipairs(G.char.recent or {}) do if time() - t < 86400 then recent[#recent + 1] = t end end
		recent[#recent + 1] = time()
		G.char.recent = recent
		if (o.paid or 0) > 0 then s.extra = s.extra + extra end
		s.customers[o.who] = true
		if o.redeem == true then
			G.char.stamped = G.char.stamped or {}
			for n, t in pairs(G.char.stamped) do if time() - t >= REDEEM then G.char.stamped[n] = nil end end
			G.char.stamped[o.who] = time()
		end
	end
	local fun, day = G.db.fun, math.floor(time() / 86400)
	if not fun.day or fun.day.d ~= day then fun.day = { d = day, who = {} } end
	local today = (fun.day.who[o.who] or 0) + 1
	fun.day.who[o.who] = today
	if not seller then
		fun.own = fun.own or {}
		if o.redeem == "own" then fun.own[o.who] = nil
		elseif o.redeem then fun.card = 0 -- eingelöst, von vorn
		elseif today > 1 or not stampable(o.lines) then -- kein Stempel
		elseif o.ownCard then
			local n = math.min(G.STAMPS, o.ownCard + 1)
			fun.own[o.who] = { n = n, t = time() }
			G.Fire("TOAST", L.CARD_OF:format((o.who:gsub("%-.*", ""))), n >= G.STAMPS and L.CARD_FULL or L.CARD_N:format(n, G.STAMPS), true)
		elseif G.Stamps() < G.STAMPS then
			fun.card = G.Stamps() + 1
			G.Fire("TOAST", L.CARD, G.CardFull() and L.CARD_FULL or L.CARD_N:format(fun.card, G.STAMPS), true)
		end
	end
	if seller then
		local own = G.char.ownCards
		if o.redeem == "own" then own[o.who] = nil
		elseif G.char.promo.stamp == "own" and today == 1 and stampable(o.lines) then
			for n, c in pairs(own) do if time() - c.t > 180 * 86400 then own[n] = nil end end
			own[o.who] = { n = math.min(G.STAMPS, G.OwnStamps(o.who) + 1), t = time() }
		end
	end
	if today > 3 then return end
	local steps, learned, travel = 0, 0, false
	for _, l in ipairs(o.lines) do if G.bySpell[l.s].svc and G.CapOf(G.bySpell[l.s]) then travel = true end end
	local add = bump
	for _, l in ipairs(o.lines) do
		local e = G.bySpell[l.s]
		steps = steps + G.StepCount(l)
		if seller and e.svc and (e.slot == "Portal" or e.slot == "Summon" or e.slot == "Lock" or e.slot == "Food") then add(e.slot, l.q) end
		if seller and G.Learns(l.s) then learned = learned + l.q end
	end
	if G.Happy(600, "ench") or travel and G.Happy(600, "travel") then bump("happy", 1) end
	if seller then
		add("sold", 1)
		add("crafts", steps)
		if learned > 0 then add("learn", learned) end
		if meet("met", o.who) then bump("customers", 1) end
	else
		add("bought", 1)
		if o.learner then add("helped", 1) end
		if o.sidekick then add("sidekick", 1) end
		if extra > 0 then bump("generous", extra) end
		if meet("from", o.who) then bump("sellers", 1) end
	end
end)
G.Listen("THANKED", function() bump("thanks", 1) end)
G.Listen("THEMED", function(id)
	G.db.fun.themes[id] = true
	local n = 0
	for _ in pairs(G.db.fun.themes) do n = n + 1 end
	bump("themes", n, true)
end)
local function gear() -- alles verzaubert? Zählt nur mit angelegter Ausrüstung
	if not G.db or not G.db.fun or count("gear") > 0 or (G.Num(UnitLevel("player")) or 1) < 60 then return end
	local worn = 0
	for _, s in ipairs({ 5, 8, 9, 10, 15, 16 }) do local ok, l = pcall(GetInventoryItemLink, "player", s) if ok and G.Str(l) then worn = worn + 1 end end
	if worn == 6 and #G.MissingSlots() == 0 then bump("gear", 1) end
end
G.On("PLAYER_EQUIPMENT_CHANGED", function() G.After(1, gear) end)
G.On("PLAYER_ENTERING_WORLD", function() G.After(8, gear) end)

---------------------------------------------------------------------------
-- Mitteilungen: kleine Karte oben, eine nach der anderen
---------------------------------------------------------------------------
local toast, queue, busy = nil, {}, false
local function nextToast()
	local t = table.remove(queue, 1)
	if not t then busy = false if toast then toast:Hide() end return end
	busy = true
	if not toast then
		local C = G.C
		toast = CreateFrame("Frame", "MurlocalToast", UIParent)
		toast:SetSize(300, 60)
		toast:SetFrameStrata("TOOLTIP")
		toast:SetPoint("TOP", UIParent, "TOP", 0, -40)
		local edge = G.Fill(toast, C.mint, "card")
		edge:SetAllPoints(toast)
		local bg = G.Fill(toast, C.panel, "card", "BORDER")
		bg:SetPoint("TOPLEFT", toast, "TOPLEFT", 2, -2)
		bg:SetPoint("BOTTOMRIGHT", toast, "BOTTOMRIGHT", -2, 2)
		local i = G.Glyph(toast, "trophy", 28, C.nav)
		i:SetPoint("LEFT", toast, "LEFT", 14, 0)
		toast.a = G.Text(toast, 12, C.onMuted, "LEFT", 236)
		toast.a:SetPoint("TOPLEFT", toast, "TOPLEFT", 54, -11)
		toast.b = G.Text(toast, 15, C.on, "LEFT", 236)
		toast.b:SetPoint("TOPLEFT", toast, "TOPLEFT", 54, -29)
	end
	toast.a:SetText(t[1])
	toast.b:SetText(t[2])
	toast:Show()
	if PlaySound and not t[3] then pcall(PlaySound, SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST or 31578) end
	G.After(4.5, nextToast)
end
G.Listen("TOAST", function(a, b, quiet) queue[#queue + 1] = { a, b, quiet } if not busy then nextToast() end end)
-- Beginn der Happy Hour ansagen (einmal, abschaltbar)
local told
local function announce()
	if not G.db or not G.db.fun or G.char.noHappy then return end
	local kind, on, left, start = G.HappyNext()
	local key = on and math.floor(serverNow() / 86400) .. ":" .. start
	if on and told ~= key and left > 300 then told = key G.Fire("TOAST", L["HAPPY_" .. kind], L.HAPPY_LEFT:format(G.Span(left)), true) end
end
G.On("PLAYER_ENTERING_WORLD", function() G.After(10, function() announce() if not G.ticking then G.ticking = true C_Timer.NewTicker(30, function() G.Safe(announce) end) end end) end)
