-- Netzwerk ohne Server. Kassenfrage über einen versteckten Kanal, alles andere als verstecktes Flüstern.
--   "1~Sitzung~Art~Feld~Feld..."
--   Q Kassenfrage: Frage, Karte, Rezeptnummern, s = volle Stempelkarte, Bereich von und bis (siehe Crowd.lua), Sprache   F dasselbe als Flüstern an Lieblingsanbieter   O Angebot: Frage, Karte, kann, Vorrat, Tips, Sterne*10, Stimmen, Aufträge, Kunden, Ø Extra-TG, Wartezeit, Tempo*10, Minuten seit dem letzten Auftrag, gesperrte Rezepte, die er schon kann, Stufe,
--     Skillpunkt je Rezept, Aktionen (h Happy Hour, s Stempelkarte voll, o eigene Karte voll), Karte (1 = nimmt die allgemeine, oN = eigene mit N Stempeln), Titel, Sprache
--   R Auftrag: Nummer, Zeilen, Summe, s = Karte einlösen, Sprache   A angenommen   N abgelehnt (Grund)   X beendet (f = alles erledigt)
--     Rezeptnummer mit angehängtem V = mit den Mats des Anbieters; dafür schickt O am Ende seine Preise (x = passt gerade nicht, leer = automatisch)
--   P, J: Beschwörungen, siehe Summon.lua
--   T Häkchen: Nummer, Schritt, 1/0
--   W wer hilft mit der Datenbank? (Kanal): Tage seit dem letzten Abgleich   H ich: Anzahl   G schick: Tage   V Einträge: 1 = letzte, "Name,Rezeptliste,Sprache,Tage;..."
--   S Ansage (Kanal): Karte, Rezeptliste, Sprache, Minuten bis zur nächsten, Standardgebühr, eigene Gebühren "Rezept,Gebühr", Aktionen (h s o),
--     Sterne*10.Stimmen.Aufträge.Kunden.Extra.Titel, bereite Abklingzeiten; leere Liste = nicht mehr da
--   C wer hat eine Abklingzeit frei? (Kanal): Frage, Karte, Bereich von und bis, Sprache   D Antwort: Frage, Karte, "Rezept,Trinkgeld.Rezept,Trinkgeld"
local _, G = ...
local L = G.L
local PREFIX, PROTO, MAX_BYTES = "Murlocal", "1", 250
local sid, queue, tokens, lastTick, loginAt = nil, {}, 6, 0, 0
local ready = false

-- Ein Kanal je Fraktion und Hauptstadt. Lässt das Spiel uns nicht hinein (voll), kommt der nächste mit angehängtem b, c ...
local over, joined = 0, nil
local function channelName()
	return (UnitFactionGroup("player") == "Horde" and "MurlocalH" or "MurlocalA") .. (G.City() or 0) .. (over > 0 and ("abcdefgh"):sub(over + 1, over + 1) or "")
end
local function channelIndex()
	local ok, id = pcall(GetChannelName, channelName())
	id = ok and G.Num(id) or 0
	return id > 0 and id or nil
end
G.ChannelReady = channelIndex
function G.LeaveChannel() -- anderer Ort oder nicht mehr gebraucht: Platz machen
	if joined and LeaveChannelByName then pcall(LeaveChannelByName, joined) end
	joined, over = nil, 0
end

local function encode(kind, ...)
	local t = { PROTO, sid, kind }
	for i = 1, select("#", ...) do t[#t + 1] = G.Clean((select(i, ...))) end
	return table.concat(t, "~")
end
local function send(chan, target, kind, ...)
	local text = encode(kind, ...)
	if not ready or #text > MAX_BYTES or #queue >= 30 then return false end
	queue[#queue + 1] = { chan = chan, target = target, text = text, tries = 0 }
	return true
end
G.Send = send
function G.SendNow(kind, ...) -- beim Ausloggen: an der Warteschlange vorbei
	local i = channelIndex()
	if ready and i then pcall(C_ChatInfo.SendAddonMessage, PREFIX, encode(kind, ...), "CHANNEL", i) end
end
function G.QueueIdle() return #queue == 0 and tokens >= 3 end
function G.Session() return sid end
local function whisper(target, kind, ...) return send("WHISPER", target, kind, ...) end
local function pump()
	local t = GetTime()
	tokens = math.min(6, tokens + (t - lastTick))
	lastTick = t
	while queue[1] and tokens >= 1 do
		local m = queue[1]
		local target = m.target
		local chan = m.chan
		if chan == "CHANNEL" then target = channelIndex() elseif chan == "TRAVEL" then chan, target = "CHANNEL", G.TravelIndex() end
		local res = 7
		if chan == "GUILD" then target = IsInGuild and IsInGuild() and 0 or nil end
		if target then
			local out = { pcall(C_ChatInfo.SendAddonMessage, PREFIX, m.text, chan, target ~= 0 and target or nil) }
			res = out[1] and G.Plain(out[table.maxn(out)]) or 9
		end
		tokens = tokens - 1
		if (res == 3 or res == 8 or res == 11) and m.tries < 10 then -- zu schnell oder Chat gesperrt: später noch einmal
			m.tries, tokens = m.tries + 1, 0
			return
		end
		table.remove(queue, 1)
	end
end

-- Kanal erst betreten, wenn Allgemein und Handel ihre Plätze haben, und nur, wenn wir ihn brauchen
local joining = false
function G.EnsureChannel()
	if not G.City() or channelIndex() or joining then return end
	if joined and joined ~= channelName() then G.LeaveChannel() end
	joining = true
	local tries = 0
	local function try()
		tries = tries + 1
		if channelIndex() then
			joining, joined = false, channelName()
			if ChatFrame_RemoveChannel and DEFAULT_CHAT_FRAME then pcall(ChatFrame_RemoveChannel, DEFAULT_CHAT_FRAME, channelName()) end
			G.Fire("CHANGED")
			return
		end
		local ok, first = pcall(GetChannelList)
		if (ok and first) or GetTime() - loginAt > 60 then
			if tries % 5 == 1 then pcall(JoinTemporaryChannel or JoinChannelByName, channelName()) end
		else
			tries = 0
		end
		if tries < 14 then G.After(1, try)
		else joining = false if G.City() and over < 7 then over = over + 1 G.EnsureChannel() end end
	end
	try()
end

---------------------------------------------------------------------------
-- Kunde: Kassenfrage
---------------------------------------------------------------------------
function G.Ask()
	local map = G.City()
	if not map or #G.char.cart == 0 then return false end
	if not channelIndex() then G.EnsureChannel() G.Print(L.CANT_CHANNEL) return false end
	G.ClearOffers()
	local ids = {}
	local basket = G.Basket()
	for i, c in ipairs(basket) do ids[i] = G.B36(G.bySpell[c.s].index) .. (c.f and "V" or "") end
	local id = tostring(math.random(100000, 999999))
	local list, card, wanted = table.concat(ids, "."), G.CardFull() and "s" or "", {}
	for i, c in ipairs(basket) do wanted[i] = G.bySpell[c.s] end
	local r = { id = id, wanted = wanted }
	G.asked = r
	function r.stop() return G.asked ~= r end
	function r.ask(from, to) send("CHANNEL", nil, "Q", id, map, list, card, from, to, G.Online()) end
	function r.tell(name) return whisper(name, "F", id, map, list, card, "", "", G.Online()) end
	function r.match(raw) for _, e in ipairs(wanted) do if G.PackHas(raw, e) then return true end end return false end
	function r.count()
		local a, b = 0, 0
		for _, o in ipairs(G.offers) do if G.Foreign(o.lang) then b = b + 1 else a = a + 1 end end
		return a, b
	end
	G.StartRounds(r)
	-- Zweiter Weg: Der Kanal reicht vielleicht nicht auf jeden Server hinter dem Realm, der Gildenchat schon
	send("GUILD", nil, "Q", id, map, list, card, 0, 1000, G.Online())
	return true
end
function G.Searching() return G.asked and GetTime() - G.asked.at < 4.5 end
function G.CanAskMore() return G.asked and not G.Searching() and G.asked.open and G.asked.open() or false end -- es gibt noch Anbieter, die nicht dran waren

local on, answered, askedMe = {}, {}, {}
G.OnMsg = on
local function rare()
	local t = {}
	for spell in pairs(G.HIDDEN) do if G.char.known[spell] and #t < 6 then t[#t + 1] = G.B36(G.bySpell[spell].index) end end
	return table.concat(t, ".")
end
function on.Q(sender, f)
	if not G.char.active or G.Away() or G.db.blocked[sender] then return end
	local map = G.City()
	if not map or tostring(map) ~= f[2] then return end
	if not G.Close(sender) and not G.MyTurn(f[1], f[5], f[6], f[7]) then return end -- der eigenen Gilde antworte ich immer, Freunden auch
	if answered[sender] and GetTime() - answered[sender] < 2 then return end
	local can, stock, tips, any, n = "", "", {}, false, 0
	local learn, flags, used, full, any22 = "", {}, {}, {}, false
	for s in (f[3] or ""):gmatch("[^%.]+") do
		n = n + 1
		if n > G.MAX_LINES then return end
		local code, v = s:match("^(%w-)(V?)$")
		local e = G.byIndex[G.From36(code or "") or 0]
		local yes = e and G.Offers(e.spell)
		if yes and e.group then yes = not used[e.group] used[e.group] = true end -- geteilte Abklingzeit: nur eins davon
		any = any or yes
		can = can .. (yes and "1" or "0")
		stock = stock .. (yes and G.HasMats(e) and "1" or "0")
		local price, why
		if yes then price, why = G.PriceFor(e.spell, sender, nil, f[4] == "s") end
		if why then flags[why] = true end
		full[n] = ""
		if yes and v == "V" and not e.svc then
			local p = G.FullPrice(e.spell, sender, nil, f[4] == "s")
			if p ~= nil then full[n], any22 = p and G.B36(p) or "x", true end
		end
		learn = learn .. (yes and G.Learns(e.spell) and "1" or "0")
		tips[n] = yes and G.B36(price) or ""
	end
	if not any then return end
	answered[sender] = GetTime()
	local s = G.char.stats
	-- leicht zeitversetzt, damit nicht alle zugleich antworten
	G.After(math.random(1, 12) / 10, function()
		local function out(hidden) return whisper(sender, "O", f[1], map, can, stock, table.concat(tips, "."), math.floor(G.Stars() * 10 + 0.5), s.votes, s.orders, G.Customers(), G.B36(G.AvgExtra()),
			G.B36(G.WaitTime()), math.floor((G.char.pace or 1) * 10 + 0.5), math.min(30, math.floor((time() - (G.char.lastOrder or 0)) / 60)), hidden, G.Num(UnitLevel("player")) or 0,
			learn:find("1") and learn or "", (flags.h and "h" or "") .. (flags.s and "s" or "") .. (flags.o and "o" or "") .. (flags.g and "g" or "") .. (G.EnchLow() and "l" or ""), G.char.promo.stamp == "all" and "1" or G.char.promo.stamp == "own" and "o" .. G.OwnStamps(sender) or "", G.TitleFor(G.Points()), G.Online(),
			not flags.s and not flags.o and not flags.g and (G.char.minFee or 0) > 0 and G.B36(G.char.minFee) or "", any22 and table.concat(full, ".") or nil) end
		if not out(rare()) then out("") end -- bei sehr langen Körben ohne die Liste seltener Rezepte
	end)
end
on.F = on.Q
function G.SendLook()
	local id, map = tostring(math.random(100000, 999999)), G.City()
	G.looked, G.lookers = id, {}
	G.StartRounds({ id = id, stop = function() return G.looked ~= id end,
		ask = function(from, to) send("CHANNEL", nil, "C", id, map, from, to, G.Online()) if from == 0 then send("GUILD", nil, "C", id, map, 0, 1000, G.Online()) end end,
		tell = function(name) return whisper(name, "K", id, map, "", "", G.Online()) end,
		match = function(raw) for _, e in ipairs(G.COOLDOWNS) do if G.PackHas(raw, e) then return true end end return false end,
		count = function() local n = 0 for _ in pairs(G.lookers) do n = n + 1 end return n, 0 end })
end
local told = {}
function on.C(sender, f)
	if not G.char.active or G.Away() or G.db.blocked[sender] or tostring(G.City()) ~= f[2] then return end
	if not G.Close(sender) and not G.MyTurn(f[1], f[3], f[4], f[5]) or told[sender] and GetTime() - told[sender] < 10 then return end
	local t = {}
	for _, e in ipairs(G.COOLDOWNS) do if G.Offers(e.spell) then t[#t + 1] = G.B36(e.index) .. "," .. G.B36((G.PriceFor(e.spell, sender))) end end
	if #t == 0 then return end
	told[sender] = GetTime()
	G.After(math.random(1, 15) / 10, function() whisper(sender, "D", f[1], f[2], table.concat(t, ".")) end)
end
on.K = on.C
function on.D(sender, f)
	if not G.looked or f[1] ~= G.looked or tostring(G.City()) ~= f[2] then return end
	G.lookers[sender] = true
	for i, p in (f[3] or ""):gmatch("(%w+),(%w+)") do
		local e, tip = G.byIndex[G.From36(i) or 0], G.From36(p)
		if e and e.cd and tip then G.cool[e.spell] = G.cool[e.spell] or {} G.cool[e.spell][sender] = tip end
	end
	G.Fire("CHANGED")
end
function on.O(sender, f)
	if not G.asked or f[1] ~= G.asked.id or tostring(G.City()) ~= f[2] or G.db.blocked[sender] then return end
	local basket = G.Basket()
	local o, i = { can = {}, stock = {}, tips = {}, full = {} }, 0
	for part in ((f[5] or "") .. "."):gmatch("(.-)%.") do
		i = i + 1
		if i > #basket then break end
		local tip = G.From36(part)
		o.can[i] = (f[3] or ""):sub(i, i) == "1" and tip ~= nil
		o.stock[i] = (f[4] or ""):sub(i, i) == "1"
		o.tips[i] = tip or 0
	end
	local function int(k, max) return math.max(0, math.min(max, math.floor(tonumber(f[k]) or 0))) end
	o.stars, o.votes, o.orders, o.customers, o.extra = int(6, 50) / 10, int(7, 1e6), int(8, 1e6), int(9, 1e6), G.From36(f[10]) or 0
	o.wait = math.min(3600, G.From36(f[11]) or 0)
	o.pace = math.max(5, math.min(30, tonumber(f[12]) or 10)) / 10
	o.idle = int(13, 30)
	o.level = int(15, 100)
	o.learn, o.happy, o.stampDue = {}, (f[17] or ""):find("h") ~= nil, (f[17] or ""):find("s") ~= nil
	if f[22] then local k = 0 for p in (f[22] .. "."):gmatch("(.-)%.") do k = k + 1 if p == "x" then o.full[k] = false else o.full[k] = G.From36(p) end end end
	o.low = (f[17] or ""):find("l") ~= nil
	for k = 1, #basket do o.learn[k] = (f[16] or ""):sub(k, k) == "1" end
	o.gift, o.min = (f[17] or ""):find("g") ~= nil, G.From36(f[21] or "")
	o.takesCard = f[18] == "1"
	o.ownDue = (f[17] or ""):find("o") ~= nil
	o.ownCard = tonumber((f[18] or ""):match("^o(%d%d?)$"))
	if o.ownCard then o.ownCard = math.min(G.STAMPS, o.ownCard) end
	G.db.fun.own = G.db.fun.own or {}
	G.db.fun.own[sender] = o.ownCard and o.ownCard > 0 and { n = o.ownCard, t = time() } or nil -- der Anbieter zählt
	o.title = int(19, #G.TITLES)
	o.lang = G.LANG[f[20] or ""] and f[20] or nil -- ältere Versionen schicken keine
	local got = 0
	for i in (f[14] or ""):gmatch("%w+") do
		local e = G.byIndex[G.From36(i) or 0]
		got = got + 1
		if e and got <= 6 and G.HIDDEN[e.spell] then
			G.db.unlocked = G.db.unlocked or {}
			G.db.unlocked[e.spell] = G.db.unlocked[e.spell] or {}
			G.db.unlocked[e.spell][sender] = true
		end
	end
	local c = G.db.crafters[sender] or {}
	G.db.crafters[sender], c.t, c.m = c, time(), G.City()
	G.AddOffer(sender, o)
end

---------------------------------------------------------------------------
-- Auftrag
---------------------------------------------------------------------------
-- Danke nach dem Auftrag: eigener Text als Käufer und als Verkäufer, Standard schlicht und englisch
G.THANKS = { buyer = "Thank you for your service!", seller = "Thank you for your trust, enjoy!" }
local WORDS = { items = "items", ware = "items", name = "name", me = "me", ich = "me" } -- Platzhalter, deutsch und englisch
function G.CutBytes(text, max) -- kürzen, ohne einen Umlaut zu zerschneiden
	if #text <= max then return text end
	while max > 0 and (text:byte(max + 1) or 0) >= 128 and text:byte(max + 1) < 192 do max = max - 1 end
	return text:sub(1, max)
end
function G.ThanksRaw(role) local t = G.db.thanks and G.db.thanks[role] return t and t ~= "" and t or G.THANKS[role] end
function G.SetThanks(role, text) -- leer oder gleich dem Standard: zurück auf den Standard
	text = tostring(text or ""):gsub("[%c|]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	G.db.thanks = G.db.thanks or {}
	G.db.thanks[role] = text ~= "" and text ~= G.THANKS[role] and G.CutBytes(text, 220) or nil
end
-- Nachrichten gehen in der Online-Sprache des anderen raus. Ist das nicht die Sprache meines Spiels, stehen die Rezepte mit ihrem
-- englischen Namen darin, den versteht man überall.
local function speak(code) code = code or G.Online() return code ~= (G.Lang()) and G.LANG[code] ~= nil and code or nil end
local function nameFor(e, code) return G.Clean(speak(code) and (e.en:gsub("^Enchant ", "")) or G.FullName(e)) end
function G.ThanksText(role, lines, who, raw, code, stars, tip) -- andere Sprache: der englische Standardtext statt des eigenen
	local names = {}
	for i, l in ipairs(lines) do names[i] = (l.q > 1 and l.q .. "x " or "") .. nameFor(G.bySpell[l.s], code) end
	local function short(n) return G.Clean((tostring(n or ""):gsub("%-.*", ""))) end
	raw = raw or G.ThanksRaw(role)
	-- Die Sterne hängen hinten dran, in der Sprache des Textes davor (der Standard ist englisch)
	local T = raw == G.THANKS[role] and G.EN or L
	local tail = (tip and tip > 0 and " " .. T[role == "buyer" and "TIP_GAVE" or "TIP_SAY"]:format(G.MoneyExact(tip)) or "") .. (stars and " " .. T.RATE_SAY:format(stars) or "")
	local max = 250 - #tail
	for show = #names, 0, -1 do
		local t = {}
		for i = 1, show do t[i] = names[i] end
		if show < #names then t[#t + 1] = (speak(code) and G.EN.MORE or L.MORE):format(#names - show) end
		local val = { items = table.concat(t, ", "), name = short(who), me = short(G.Str(UnitName("player"))) }
		local text = raw:gsub("{(%a+)}", function(w) return val[WORDS[w:lower()] or ""] end)
		if #text <= max or show == 0 then return G.CutBytes(text, max) .. tail end
	end
end
-- Trinkgeld: alles, was über dem Preis im Handel lag. Beide nennen den genauen Betrag im Chat, damit nachvollziehbar ist, wofür das Gold war.
function G.TipOf(o) return math.max(0, (o.paid or 0) - (o.total or o.paid or 0)) end
function G.SendThanks(o, stars) pcall(C_ChatInfo.SendChatMessage or SendChatMessage, G.ThanksText(o.role, o.lines, o.who, G.Foreign(o.lang) and G.THANKS[o.role] or nil, o.lang, stars, G.TipOf(o)), "WHISPER", nil, o.who) G.Fire("THANKED") end -- nur aus einem Klick

-- Bewertung: beide Seiten geben sich nach einem fertigen Auftrag 1 bis 5 Sterne. Gezählt wird nur, wer wirklich diesen Auftrag mit
-- mir hatte, einmal je Auftrag. Von jedem Mitspieler zählt nur die letzte Stimme, damit ein Freund keinen Schnitt macht.
G.Listen("FINISHED", function(o)
	if G.Close(o.who) then return end -- Gilde und Freunde: keine Sterne, kein Trinkgeldschnitt, sonst schiebt man sich gegenseitig hoch
	local due = {}
	for id, d in pairs(G.char.due or {}) do if time() - d.t < 3600 then due[id] = d end end
	due[o.id] = { who = o.who, role = o.role, t = time() }
	G.char.due = due
	if o.role ~= "buyer" or (o.paid or 0) < o.total then return end -- reines Extra-Trinkgeld, also nur, was über dem Preis lag
	local s = G.char.stats
	s.buy = s.buy or { stars = 0, votes = 0 }
	s.buy.n, s.buy.tips = (s.buy.n or 0) + 1, (s.buy.tips or 0) + (o.paid or 0) - o.total
end)
function G.TipAverage() local b = G.char.stats.buy return b and b.n and math.floor(b.tips / b.n) or 0 end
function G.Rate(o, stars)
	if o.rated or G.Close(o.who) or type(stars) ~= "number" or stars < 1 or stars > 5 then return end
	o.rated = whisper(o.who, "E", o.id, stars) and true or nil
end
local function bucket(role) -- als Verkäufer und als Käufer getrennt
	local s = G.char.stats
	if role == "seller" then return s end
	s.buy = s.buy or { stars = 0, votes = 0 }
	return s.buy
end
function G.Rating(role) local b = bucket(role) return b.votes > 0 and b.stars / b.votes or 0, b.votes end
function on.E(sender, f)
	local d, n = G.char.due and G.char.due[f[1] or ""], tonumber((f[2] or ""):match("^[1-5]$"))
	if not d or not n or d.who ~= sender or G.Close(sender) then return end
	G.char.due[f[1]] = nil
	local b = bucket(d.role)
	b.rated = b.rated or {}
	local old = b.rated[sender]
	b.stars, b.votes, b.rated[sender] = b.stars + n - (old or 0), b.votes + (old and 0 or 1), n
	G.Print(L.RATED:format(sender, n, ("%.1f"):format((G.Rating(d.role)))))
	G.Fire("CHANGED")
end
local function summary(lines, total, code, place) -- eine Chatzeile hat höchstens 255 Byte
	local function say(key) return speak(code) and G.Say(speak(code), key) or L[key] end
	local money = G.MoneyExact(total)
	if speak(code) then money = money:gsub("k", "c") end -- Kupfer heißt nur im Deutschen k
	local own, full = 0, 0 -- wer bringt die Mats? Davon hängt ab, was der Betrag ist
	for _, l in ipairs(lines) do
		local e = G.bySpell[l.s]
		if l.f then full = full + 1 elseif not e.svc or e.cd then own = own + 1 end
	end
	local pay = own == #lines and "PAY_OWN" or full == #lines and "PAY_FULL" or "PAY_SUM"
	local names = {}
	for i, l in ipairs(lines) do names[i] = (l.q > 1 and l.q .. "x " or "") .. nameFor(G.bySpell[l.s], code) .. (place and " (" .. place .. ")" or "") end
	for show = #names, 0, -1 do
		local t = {}
		for i = 1, show do t[i] = names[i] end
		if show < #names then t[#t + 1] = say("MORE"):format(#names - show) end
		local text = say("WHISPER"):format(table.concat(t, ", "), say(pay):format(money))
		if #text <= 250 then return text end
	end
end
local function myStars() local s, n = G.Rating("buyer") return G.B36(math.floor(s * 10 + 0.5)) .. "." .. G.B36(n) .. "." .. G.B36(G.TipAverage()) end
function G.PlaceOrder(offer) -- nur aus einem Klick
	if G.char.order or not offer or offer.busy or offer.guess or offer.travel and not G.CanAsk(offer.port and "p" or "s") or not offer.travel and not G.PricesOk() then return false end
	local miss = G.Short(offer.total)
	if miss then G.Print(L.GOLD_SHORT:format(G.Money(miss))) return false end
	local id, parts = tostring(math.random(100000, 999999)), {}
	for i, l in ipairs(offer.lines) do parts[i] = G.B36(G.bySpell[l.s].index) .. "," .. l.q .. (l.f and "v" or "m") .. "," .. G.B36(l.p) end
	if not whisper(offer.name, "R", id, table.concat(parts, "."), G.B36(offer.total), offer.stampDue and "s" or "", G.Online(), myStars()) then return false end
	G.lastTravel = offer.travel or false
	G.char.order = { id = id, role = "buyer", who = offer.name, lines = offer.lines, total = offer.total, learner = offer.learns, sidekick = offer.help and offer.low or nil, split = offer.help, place = offer.place, at = offer.port and offer.sub ~= "" and offer.sub or nil, travel = offer.travel, redeem = offer.stampDue or offer.ownDue and "own" or nil, ownCard = offer.ownCard, lang = offer.lang, state = "wait", t = time() }
	pcall(C_ChatInfo.SendChatMessage or SendChatMessage, summary(offer.lines, offer.total, offer.lang, offer.place), "WHISPER", nil, offer.name)
	G.After(45, function()
		local o = G.char.order
		if o and o.id == id and o.state == "wait" then
			whisper(o.who, "X", id)
			G.char.order = nil
			G.DropOffer(o.who)
			G.Print(L.ORDER_NOANSWER:format(offer.name) .. " " .. L.NEXT_SELLER)
			G.Fire("NEXT")
		end
	end)
	G.Fire("CHANGED")
	return true
end
function on.R(sender, f)
	if G.db.blocked[sender] or not f[1] then return end
	if askedMe[sender] and GetTime() - askedMe[sender] < 5 then return end
	askedMe[sender] = GetTime()
	if not G.char.active or G.char.order or G.request then return whisper(sender, "N", f[1], "b") end
	local lines, sum, card, used = {}, 0, f[4] == "s", {}
	for part in (f[2] or ""):gmatch("[^%.]+") do
		local i, q, m, p = part:match("^(%w+),(%d%d?)([vm]),(%w+)$")
		local e, price = G.byIndex[G.From36(i) or 0], G.From36(p)
		q = tonumber(q)
		if not e or not price or not q or q < 1 or q > (e.max or G.MAX_QTY) or #lines >= G.MAX_LINES or not G.Offers(e.spell) or e.group and used[e.group] then return whisper(sender, "N", f[1], "d") end
		if e.group then used[e.group] = true end
		local least = G.PriceFor(e.spell, sender, 300, card)
		if m == "v" then
			local own = G.FullPrice(e.spell, sender, 300, card)
			if own == false then return whisper(sender, "N", f[1], "d") end
			least = own or least
		end
		if price < least * q then return whisper(sender, "N", f[1], "d") end -- unter meinem Tip: der Kunde hat alte Daten
		lines[#lines + 1] = { s = e.spell, q = q, f = m == "v", p = price }
		sum = sum + price
	end
	if #lines == 0 or sum ~= G.From36(f[3]) then return whisper(sender, "N", f[1], "d") end
	-- Gegenprobe mit den eigenen Matspreisen
	local own, full, redeem = 0, false, card or nil
	local fees, half, travel = 0, nil, true
	for _, l in ipairs(lines) do
		local tip, why = G.PriceFor(l.s, sender, 300, card)
		tip = tip * l.q
		if why == "o" then redeem = "own" end
		if not G.CapOf(G.bySpell[l.s]) then travel = false end
		fees, half = fees + tip, (why == "s" or why == "o") and why or half
		if l.f then
			full = true
			local mine = G.FullPrice(l.s, sender, 300, card)
			local c = mine and mine * l.q - tip or G.MatsCost(G.bySpell[l.s], l.q)
			own = own and c and own + tip + c or nil
		elseif own then own = own + tip end
	end
	if own then own = own + G.MinFee(fees, half, travel) - fees end
	if not full and sum < G.MinFee(fees, half, travel) then return whisper(sender, "N", f[1], "d") end -- unter meinem Mindestbetrag
	G.request = { id = f[1], who = sender, lang = G.LANG[f[5] or ""] and f[5] or nil, lines = lines, total = sum, redeem = redeem, own = full and own or nil, full = full }
	local r = G.request
	local s, n, tip = (f[6] or ""):match("^(%w+)%.(%w+)%.(%w+)$") -- Ruf des Käufers
	s, n, tip = G.From36(s or ""), G.From36(n or ""), G.From36(tip or "")
	if tip and tip > 0 and tip < 1e8 then r.tip = tip end
	if s and n and n > 0 then r.stars, r.votes = math.min(5, s / 10), n end
	G.After(40, function()
		if G.request ~= r then return end
		G.request = nil
		G.away = true -- nicht reagiert: keine Kunden mehr schicken, bis er sich wieder rührt
		whisper(r.who, "N", r.id, "a")
		G.Print(L.MISSED:format(r.who))
		G.Fire("REQUEST")
		G.Fire("CHANGED")
	end)
	if G.db.noSound then pcall(PlaySound, SOUNDKIT and SOUNDKIT.READY_CHECK or 8960) else G.Mrgl() end
	G.Fire("REQUEST")
end
function G.Answer(yes) -- nur aus einem Klick
	local r = G.request
	if not r then return end
	G.request = nil
	whisper(r.who, yes and "A" or "N", r.id, "d")
	if yes then
		G.char.order = { id = r.id, role = "seller", who = r.who, lang = r.lang, lines = r.lines, total = r.total, redeem = r.redeem, state = "run", t = time() }
		G.char.lastOrder = time()
		pcall(C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit, r.who)
	end
	G.Fire("REQUEST")
	G.Fire("CHANGED")
end
local function mine(sender, f, state)
	local o = G.char.order
	return o and o.id == f[1] and o.who == sender and (not state or o.state == state) and o or nil
end
function on.A(sender, f)
	local o = mine(sender, f, "wait")
	if not o then -- kam zu spät oder wurde abgebrochen: dem Handwerker Bescheid geben
		local c = G.char.order
		if f[1] and not (c and c.id == f[1]) then whisper(sender, "X", f[1]) end
		return
	end
	o.state, o.t = "run", time()
	for _, l in ipairs(o.lines) do local _, i = G.CartLine(l.s) if i then table.remove(G.char.cart, i) end end
	G.ClearOffers()
	G.Print(L.ORDER_ACCEPTED:format(sender))
	G.Fire("CHANGED")
end
function on.N(sender, f)
	if not mine(sender, f, "wait") then return end
	G.char.order = nil
	G.DropOffer(sender)
	G.Print((f[2] == "b" and L.ORDER_BUSY or f[2] == "a" and L.ORDER_NOANSWER or L.ORDER_DECLINED):format(sender) .. " " .. L.NEXT_SELLER)
	G.Fire("NEXT")
end
function on.X(sender, f)
	if G.request and G.request.who == sender and G.request.id == f[1] then G.request = nil G.Fire("REQUEST") return end
	if not mine(sender, f) then return end
	local o = G.char.order
	G.LearnPace(o)
	G.char.order = nil
	if f[2] == "f" then G.Print(L.ALL_DONE:format(sender)) G.Fire("FINISHED", o)
	else G.Print(L.ORDER_OTHER_ENDED:format(sender)) end
	G.Fire("CHANGED")
end
function G.EndOrder(finished)
	local o = G.char.order
	if not o then return end
	whisper(o.who, "X", o.id, finished and "f" or "")
	G.LearnPace(o)
	G.char.order = nil
	if finished then G.Fire("FINISHED", o) end
	G.Fire("CHANGED")
end
-- Nach einem Handel den passenden offenen Schritt abhaken. Verzauberungen nur, wenn wirklich eine auf dem Gegenstand lag:
-- Bei eigenen Mats gibt es vorher oft einen Handel nur für die Mats. Gold zählt zusammen, Vorauszahlen geht also auch.
function G.TradeDone(t)
	local o = G.char.order
	if not o or o.state ~= "run" or not G.SameName(o.who, t.who) then return end
	o.paid = (o.paid or 0) + t.money
	if G.PortOf(o) then -- Portal: erst bezahlen, fertig ist es, wenn der Kunde durch ist
		if o.paid >= o.total then o.fare = true G.Fire("CHANGED") end
		return
	end
	local due, i, open = 0, 0, {}
	for _, l in ipairs(o.lines) do
		local n = G.StepCount(l)
		for _ = 1, n do
			i = i + 1
			local p = math.floor(l.p / n)
			if o.done and o.done[i] then due = due + p else open[#open + 1] = { i = i, p = p, e = G.bySpell[l.s] } end
		end
	end
	for _, s in ipairs(open) do -- Abklingzeit: zählt, sobald das Ergebnis übergeben wurde
		if s.e.cd and t.given and t.given[s.e.out] then o.got = o.got or {} o.got[s.i] = true break end
	end
	for _, s in ipairs(open) do
		local on = t.ench or t.cast or false -- lag eine Verzauberung auf dem Gegenstand?
		local fits = s.e.cd and o.got and o.got[s.i] or s.e.svc and not s.e.cd and not on or not s.e.svc and on and (not t.cast or t.cast == s.e.spell)
		if fits then
			if o.paid >= due + s.p then G.Tick(s.i) end
			return
		end
	end
end
function G.Tick(i, quiet) -- Häkchen; sind alle gesetzt, ist der Auftrag fertig und der Handwerker wieder frei
	local o = G.char.order
	if not o or o.state ~= "run" then return end
	o.done = o.done or {}
	o.done[i] = not o.done[i] or nil
	if not quiet then whisper(o.who, "T", o.id, i, o.done[i] and 1 or 0) end -- beide Seiten auf demselben Stand halten
	local all, done = G.Progress(o)
	if done >= all then
		G.Print(L.ALL_DONE:format(o.who))
		G.EndOrder(true)
	end
	G.Fire("CHANGED")
end
function on.T(sender, f)
	local o, i = mine(sender, f, "run"), tonumber(f[2])
	if not o or not i or i < 1 or i > (G.Progress(o)) or i ~= math.floor(i) then return end
	if (o.done and o.done[i] or false) ~= (f[3] == "1") then G.Tick(i, true) end
end
-- Gruppe aufgelöst: niemand soll ewig als beschäftigt gelten
G.On("GROUP_LEFT", function() local o = G.char and G.char.order if o and o.state == "run" then G.EndOrder(o.fare) end end)
local function back() if G.away then G.away = nil G.Fire("CHANGED") end end
G.On("PLAYER_STARTED_MOVING", back)
G.Listen("OPENED", back)

---------------------------------------------------------------------------
G.On("CHAT_MSG_ADDON", function(prefix, text, chan, sender)
	if not ready or G.Str(prefix) ~= PREFIX then return end
	text, chan, sender = G.Str(text), G.Str(chan), G.Str(sender)
	if not text or not sender then return end
	local p = {}
	for part in (text .. "~"):gmatch("(.-)~") do p[#p + 1] = part end
	if p[1] ~= PROTO or not p[3] or p[2] == sid then return end
	local open = p[3] == "Q" or p[3] == "C" or p[3] == "S" or p[3] == "W" or p[3] == "P"
	local guild = chan == "GUILD" and (p[3] == "Q" or p[3] == "C" or p[3] == "P") -- Suchen kommen auch über die Gilde, Reisen auch geflüstert
	if not guild and not (p[3] == "P" and chan == "WHISPER") and (open ~= (chan == "CHANNEL") or not open and chan ~= "WHISPER") then return end
	local f = {}
	for i = 4, #p do f[i - 3] = p[i] end
	local c = G.db.contacts and next(G.db.contacts) and G.Contact(sender)
	if c then c.t = time() end -- einem Kontakt begegnet
	if on[p[3]] then on[p[3]](sender, f) end
end)
G.Listen("READY", function()
	loginAt = GetTime()
	sid = tostring(math.random(100000, 999999)) .. tostring(math.random(100, 999))
	pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
	ready = true
	lastTick = GetTime()
	C_Timer.NewTicker(0.25, function() G.Safe(pump) end)
	-- ein alter, nie beantworteter Auftrag hilft nach dem Einloggen niemandem mehr
	local o = G.char.order
	if o and (o.state == "wait" or time() - o.t > 3 * 3600) then G.char.order = nil end
end)
-- Handwerker, die aktiv sind, hören in der Hauptstadt zu; Kunden erst mit offenem Fenster
local function listen() if G.char and G.char.active and G.City() then G.EnsureChannel() end end
G.On("PLAYER_ENTERING_WORLD", function() G.After(5, listen) end)
G.On("ZONE_CHANGED_NEW_AREA", function() G.After(2, listen) G.ClearOffers() G.Fire("CHANGED") end)
G.Listen("ACTIVE", listen)
