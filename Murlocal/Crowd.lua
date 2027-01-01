-- Damit es auch mit Hunderten Anbietern in einer Stadt funktioniert:
-- 1. Jeder aktive Anbieter sagt ab und zu im versteckten Kanal, was er kann. Das ist eine einzige kurze Nachricht für alle, daraus
--    baut sich jeder seine eigene Datenbank. Niemand gibt Daten über andere weiter, falsche Einträge sind so nicht möglich.
-- 2. Bei vielen Anbietern flüstert der Käufer die passenden aus seiner Datenbank direkt an, der Kanal bleibt frei.
-- 3. Sind es wenige oder kennt er noch niemanden: Eine Suche geht als eine Nachricht an alle, es antworten aber nur etwa 50. Wer dran ist, lost jeder für sich aus:
--    Aus Suchnummer und eigener Sitzung ergibt sich ein Platz von 0 bis 999, die Suche nennt den Bereich, der antworten soll.
--    Dieselbe Online-Sprache liegt vorn (0 bis 499), wer lange keinen Auftrag hatte, rückt etwas vor.
local _, G = ...
local L = G.L
local PROBE = 20 -- Stichprobe: 20 von 500 Plätzen
local BATCH, ENOUGH = 50, 10 -- Antworten je Runde; darunter wird von selbst nachgelegt
G.BATCH = BATCH

---------------------------------------------------------------------------
-- Rezeptliste als kurze Zeichenkette: sechs Rezepte je Zeichen. Erst die Verzauberungen, dann die Dienste ab 5001
---------------------------------------------------------------------------
local ABC = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_-"
local VAL = {}
for i = 1, 64 do VAL[ABC:byte(i)] = i - 1 end
local function place(e) return e.index > 5000 and #G.byIndex + e.index - 5000 or e.index end
function G.PackRecipes()
	local v, last = {}, 0
	local function add(e)
		if not G.Willing(e.spell) or e.slot == "Summon" then return end -- Beschwörungen haben ihren eigenen Kanal
		local p = place(e) - 1
		local c = math.floor(p / 6) + 1
		v[c] = (v[c] or 0) + 2 ^ (p % 6)
		last = math.max(last, c)
	end
	for _, e in ipairs(G.byIndex) do add(e) end
	for _, e in ipairs(G.SERVICES) do add(e) end
	local t = {}
	for i = 1, last do t[i] = ABC:sub((v[i] or 0) + 1, (v[i] or 0) + 1) end
	return table.concat(t)
end
function G.PackHas(raw, e)
	local p = place(e) - 1
	local v = VAL[raw:byte(math.floor(p / 6) + 1) or 0] or 0
	return math.floor(v / 2 ^ (p % 6)) % 2 == 1
end

---------------------------------------------------------------------------
-- Datenbank: G.db.crafters[Name] = { t = zuletzt gehört, m = Stadt, r = Rezeptliste, l = Online-Sprache, x = gilt als da bis }
---------------------------------------------------------------------------
local function here(c, map, now) return c.r and c.x and c.x > now and c.m == map end
function G.Crowd(match) -- Anbieter in dieser Stadt: mit meiner Online-Sprache, mit anderer Sprache
	local map, now, same, other = G.City(), time(), 0, 0
	if not map then return 0, 0 end
	for name, c in pairs(G.db.crafters) do
		if here(c, map, now) and not G.db.blocked[name] and (not match or match(c.r)) then
			if G.Foreign(c.l) then other = other + 1 else same = same + 1 end
		end
	end
	return same, other
end
local counts, countedAt = {}, -100
function G.HereCount(e) -- für die Rezeptliste, zehn Sekunden lang gemerkt
	if GetTime() - countedAt > 10 then counts, countedAt = {}, GetTime() end
	if not counts[e] then local a, b = G.Crowd(function(r) return G.PackHas(r, e) end) counts[e] = a + b end
	return counts[e]
end
local present, people, peopleAt = {}, 0, -100 -- alle, die ich hier höre, auch die, die nicht in die Datenbank kommen
function G.People()
	if GetTime() - peopleAt > 10 then
		local now, map = time(), G.City()
		people, peopleAt = 0, GetTime()
		for name, p in pairs(present) do if p.x < now then present[name] = nil elseif p.m == map then people = people + 1 end end
	end
	return people
end
local heard = nil -- seit wann ich in dieser Stadt mithöre
function G.CrowdKnown() return heard ~= nil and GetTime() - heard > 780 end -- dann hat sich jeder mindestens einmal gemeldet, bei sehr vielen genug

function G.OnMsg.S(sender, f)
	local map, raw = tonumber(f[1]), f[2] or ""
	if G.db.blocked[sender] or not map or #raw > 60 or raw:find("[^%w_%-]") then return end
	local c = G.db.crafters[sender] or {}
	G.db.crafters[sender] = c
	c.t, c.m = time(), map
	if raw == "" then c.x, present[sender] = 0, nil return end -- macht Pause, verlässt die Stadt oder loggt aus
	c.h = nil
	c.r, c.l = raw, G.LANG[f[3] or ""] and f[3] or nil
	c.x = time() + math.max(5, math.min(120, tonumber(f[4]) or 5)) * 150 -- zweieinhalb Runden lang nichts gehört: weg
	present[sender] = { x = c.x, m = map }
	c.f, c.o = G.From36(f[5]) or nil, nil -- Standardgebühr, eigene Gebühren
	for i, p in (f[6] or ""):gmatch("(%w+),(%w+)") do
		local a, b = G.From36(i), G.From36(p)
		if a and b then c.o = c.o or {} c.o[a] = b end
	end
	c.z = (f[7] or ""):match("^[hsol]+$") -- l lernt Verzauberkunst noch, h Happy Hour, s nimmt jede Stempelkarte, o eigene Karte
	local stars, votes, orders, customers, extra, title, today = (f[8] or ""):match("^(%w*)%.(%w*)%.(%w*)%.(%w*)%.(%w*)%.(%w*)%.(%w*)$")
	c.n = G.From36(today) or 0 -- Aufträge heute
	c.s = stars and { G.From36(stars) or 0, G.From36(votes) or 0, G.From36(orders) or 0, G.From36(customers) or 0, G.From36(extra) or 0, G.From36(title) or 0 } or nil
	c.e = G.From36(f[10] or "") -- Mindestbetrag je Auftrag
	c.d = nil -- Abklingzeiten, die gerade bereit sind
	for i in (f[9] or ""):gmatch("%w+") do local a = G.From36(i) if a then c.d = c.d or {} c.d[a] = true end end
end
-- Datenbank klein halten: je Rezept reichen 100 Leute in dieser Stadt und 50 von anderswo. Bei seltenen Rezepten bleiben alle.
local NEAR, FAR = 100, 50
-- Wer von den Leuten hier in die Datenbank kommt, lost jeder Client anders aus. So kennt jeder Käufer andere 100.
local salt = math.random(1, 1e6)
local function lot(name) local h = salt for i = 1, #name do h = (h * 131 + name:byte(i)) % 1000003 end return h end
function G.Prune()
	local map, now, list = G.City(), time(), {}
	for name, c in pairs(G.db.crafters) do
		if c.r and c.r ~= "" then
			local near = here(c, map, now)
			list[#list + 1] = { name, c, near, G.Tier(name) * 4e9 + (near and 2e9 or 0) + (G.Foreign(c.l) and 0 or 1e8) + (near and lot(name) or (c.t or 0) % 1e8) }
		end
	end
	if #list <= FAR then return end
	table.sort(list, function(a, b) return a[4] > b[4] end)
	local got = {}
	for _, x in ipairs(list) do
		local keep, max = x[4] >= 4e9, x[3] and NEAR or FAR
		local has = {}
		for p = 1, #x[2].r * 6 do
			local v = VAL[x[2].r:byte(math.floor((p - 1) / 6) + 1)] or 0
			if math.floor(v / 2 ^ ((p - 1) % 6)) % 2 == 1 then has[#has + 1] = p if (got[p] or 0) < max then keep = true end end
		end
		if keep then for _, p in ipairs(has) do got[p] = (got[p] or 0) + 1 end
		else G.db.crafters[x[1]] = nil end
	end
end
C_Timer.NewTicker(300, function() if G.db then G.Safe(G.Prune) end end)

---------------------------------------------------------------------------
-- Ansagen. Wer noch lernt: alle 5 Minuten, wer ausgelernt hat: alle 10. Was es hier schon oft gibt, wird seltener angesagt.
-- Änderungen gehen frühestens nach 5 Minuten raus: Vor einer Bestellung fragt der Käufer sowieso nach dem aktuellen Preis.
---------------------------------------------------------------------------
local GAP = 300
local sent, nextAt, lastAt -- zuletzt gesagt, nächstes Mal, letztes Mal
local function learning() -- hat einer meiner Hauptberufe noch Luft nach oben?
	if type(GetProfessions) ~= "function" then return false end
	local a, b = GetProfessions()
	for _, i in ipairs({ a or 0, b or 0 }) do
		local ok, _, _, skill = pcall(GetProfessionInfo, i)
		skill = ok and G.Num(skill) or nil
		if skill and skill > 0 and skill < 300 then return true end
	end
	return false
end
local function minutes(raw)
	local base = learning() and 5 or 10
	local rarest = math.huge
	for _, l in ipairs({ G.byIndex, G.SERVICES }) do for _, e in ipairs(l) do if G.PackHas(raw, e) then rarest = math.min(rarest, G.HereCount(e)) end end end
	if rarest < 20 then return math.max(base, math.min(20, math.ceil(G.People() / 80))) end -- kann etwas Seltenes
	local often = rarest < 60 and 1 or rarest < 100 and 1.5 or 2
	return math.min(45, math.max(math.ceil(base * often), math.ceil(G.People() / 40)))
end
local function ordersToday() local n = 0 for _, t in ipairs(G.char.recent or {}) do if time() - t < 86400 then n = n + 1 end end return n end
local function payload(raw)
	local def = G.char.defTip or 0
	local own, len = {}, 0
	local function add(e)
		if not G.PackHas(raw, e) then return end
		local tip = G.Learns(e.spell) and not G.HasBoundMats(e) and 0 or G.Tip(e.spell)
		if tip == def then return end
		local t = G.B36(e.index) .. "," .. G.B36(tip)
		if len + #t + 1 <= 120 then own[#own + 1], len = t, len + #t + 1 end
	end
	for _, e in ipairs(G.SERVICES) do add(e) end
	for _, e in ipairs(G.byIndex) do add(e) end
	local s, p, ready = G.char.stats, G.char.promo, {}
	for _, e in ipairs(G.COOLDOWNS) do if G.Offers(e.spell) and #ready < 8 then ready[#ready + 1] = G.B36(e.index) end end
	return G.B36(def), table.concat(own, "."), (p.stamp == "all" and "s" or p.stamp == "own" and "o" or "") .. (G.EnchLow() and "l" or ""),
		table.concat({ G.B36(math.floor(G.Stars() * 10 + 0.5)), G.B36(s.votes), G.B36(s.orders), G.B36(G.Customers()), G.B36(G.AvgExtra()), G.B36(G.TitleFor(G.Points())), G.B36(math.min(99, ordersToday())) }, "."), table.concat(ready, "."), (G.char.minFee or 0) > 0 and G.B36(G.char.minFee) or nil
end
local function announce()
	if not G.char or not G.ChannelReady() then return end
	local map = G.City()
	local raw = G.char.active and map and not G.Away() and G.PackRecipes() or ""
	if raw == "" then
		if sent and sent ~= "" then sent = "" G.Send("CHANNEL", nil, "S", map or 0, "") end
		return
	end
	local a, b, c, d, e, m = payload(raw)
	local key = table.concat({ map, raw, a, b, c, e, m or "" }, "~")
	local moved = not sent or sent == "" or sent:match("^%d+") ~= tostring(map) -- neu hier: gleich melden
	if not moved then
		if GetTime() - (lastAt or 0) < GAP then return end
		if key == sent and GetTime() < (nextAt or 0) then return end
	end
	local every = minutes(raw)
	if G.Send("CHANNEL", nil, "S", map, raw, G.Online(), every, a, b, c, d, e, m) then
		sent, lastAt = key, GetTime()
		nextAt = GetTime() + every * 60 * (0.8 + math.random() * 0.4) -- versetzt, damit nicht alle zugleich reden
	end
end
G.Announce = announce
G.Listen("OPENED", function() if nextAt and lastAt and GetTime() - lastAt >= GAP then nextAt = 0 end G.After(1, announce) end) -- beim Öffnen auffrischen
G.On("PLAYER_LOGOUT", function() -- Abmelden, sonst stehe ich noch eine Weile in den Listen
	if sent and sent ~= "" then G.SendNow("S", G.City() or 0, "") end
end)
local city, seen
C_Timer.NewTicker(12, function()
	if not G.char then return end
	G.Safe(function()
		local now = G.ChannelReady() and G.City() or nil
		if now ~= city then city, heard = now, now and GetTime() or nil end
		if G.char.active and G.City() then G.EnsureChannel() end
		announce()
		-- Wer nur einkauft, macht fünf Minuten nach dem Schließen wieder Platz im Kanal
		if MurlocalFrame and MurlocalFrame:IsShown() or G.char.active or G.char.order then seen = GetTime() end
		if now and seen and GetTime() - seen > 300 then seen = nil G.LeaveChannel() end
	end)
end)
G.Listen("ACTIVE", function() G.After(2, announce) end)

---------------------------------------------------------------------------
-- Anbieter: bin ich dran?
---------------------------------------------------------------------------
local function hash(s) local h = 7 for i = 1, #s do h = (h * 131 + s:byte(i)) % 1000003 end return h end
function G.Seat(id, lang) -- mein Platz bei dieser Suche
	local h = hash(G.Session()) * (hash(tostring(id)) + 1) % 1000003 % 500
	local idle = math.min(30, math.max(0, (time() - (G.char.lastOrder or 0)) / 60))
	h = math.floor(h * (1 - 0.3 * idle / 30))
	return G.LANG[lang or ""] and lang ~= G.Online() and 500 + h or h
end
function G.MyTurn(id, from, to, lang) -- ältere Versionen nennen keinen Bereich: dann antworten wie früher alle
	from, to = tonumber(from), tonumber(to)
	if not from or not to then return true end
	local s = G.Seat(id, lang)
	return s >= from and s < to
end

---------------------------------------------------------------------------
-- Käufer: Runden zu etwa 50
---------------------------------------------------------------------------
-- same, other: so viele Anbieter kommen infrage. Liefert das Ende des Bereichs, in dem ungefähr BATCH Anbieter sitzen.
local function reach(from, same, other)
	local want = BATCH
	if from < 500 then
		local span = 500 * want / math.max(same, 0.01)
		if from + span <= 500 then return math.ceil(from + span) end
		want, from = want - same * (500 - from) / 500, 500
	end
	return math.min(1000, math.ceil(from + 500 * want / math.max(other, 0.01)))
end
-- r = { ask = Kanalfrage(von, bis), tell = Flüsterfrage(Name), count = Zahl der Antworten (gleiche Sprache, andere), match = passt die Liste?,
--       wanted = Rezepte des Korbs (nur bei der Kasse) }
-- Steht die Datenbank, kommt die Liste ganz ohne Frage daraus. Nachgefragt wird nur bei den obersten fünf und bei dem, den der Käufer antippt.
local TOP, PATIENCE = 5, 5 -- so viele prüfen, so viele Sekunden auf Antwort warten
local function fee(c, e) -- angesagte Gebühr, jetzt schon mit Happy Hour; nil = unbekannt
	local tip = c.o and c.o[e.index] or c.f
	if not tip then return nil end
	if G.CapOf(e) then return G.Happy(nil, "travel") and G.TravelHalf(tip) or tip end
	if c.z and c.z:find("h") and G.Happy() and not G.HasBoundMats(e) then tip = math.min(tip, math.ceil(tip / 200) * 100) end
	return tip
end
G.FeeOf = fee
local function ranked(r) -- alle, die hier sind und etwas davon können; die besten zuerst
	local map, now, t = G.City(), time(), {}
	for name, c in pairs(G.db.crafters) do
		if here(c, map, now) and not r.told[name] and not G.db.blocked[name] and r.match(c.r) then
			local can, sum = 0, 0
			for _, e in ipairs(r.wanted) do if G.PackHas(c.r, e) then can = can + 1 sum = sum + (fee(c, e) or 5000) end end
			if sum > 0 and c.e then sum = math.max(sum, c.e) end
			-- wer mehr kann und meine Sprache spricht zuerst; bei ähnlichem Preis entscheidet das Los, damit nicht immer dieselben oben stehen
			t[#t + 1] = { name, c, G.Tier(name) * -1e12 + (G.Foreign(c.l) and 1e10 or 0) - can * 1e9 + (sum + 1000) * (0.9 + math.random() * 0.2 + math.min(0.2, (c.n or 0) * 0.01) - (c.s and c.s[3] < G.NEWBIE and 0.1 or 0)) }
		end
	end
	table.sort(t, function(a, b) return a[3] < b[3] end)
	return t
end
local function guess(name, c) -- Angebot aus der Ansage. guess = noch nicht nachgefragt
	local s = c.s or { 0, 0, 0, 0, 0, 0 }
	local o = { can = {}, stock = {}, tips = {}, stars = math.min(5, s[1] / 10), votes = s[2], orders = s[3], customers = s[4], extra = s[5], title = math.min(#G.TITLES, s[6]),
		wait = 0, pace = 1, idle = math.random(0, 30), level = 0, lang = c.l, takesCard = c.z and c.z:find("s") ~= nil or false, low = c.z and c.z:find("l") ~= nil or false, guess = true, heard = c.t, min = c.e }
	for i, line in ipairs((G.Basket())) do
		local e = G.bySpell[line.s]
		o.can[i], o.stock[i], o.tips[i] = G.PackHas(c.r, e), true, fee(c, e) or 0
	end
	G.AddOffer(name, o, true)
end
local function ask(r, name)
	if r.asked[name] or not r.tell(name) then return false end
	r.asked[name], G.probed[name] = GetTime(), GetTime()
	return true
end
local function fromDb(r)
	r.list, r.shown, r.asked = ranked(r), 0, {}
	function r.open() return r.shown < #r.list end
	function r.more()
		for i = r.shown + 1, math.min(r.shown + BATCH, #r.list) do guess(r.list[i][1], r.list[i][2]) r.shown = i end
		G.Fire("CHANGED")
	end
	r.more()
	local total = 0
	local function check()
		if r.stop() then return end
		for i = #G.offers, 1, -1 do -- keine Antwort: raus aus der Liste
			local o = G.offers[i]
			if o.guess and r.asked[o.name] and GetTime() - r.asked[o.name] > PATIENCE then
				r.told[o.name] = true
				if G.db.crafters[o.name] then G.db.crafters[o.name].x = 0 end
				if G.pick == o.name then G.Print(L.ORDER_NOANSWER:format(o.name) .. " " .. L.NEXT_SELLER) end
				G.DropOffer(o.name)
				G.Fire("CHANGED")
			end
		end
		if #G.offers < TOP and r.open() then r.more() end
		local top, busy = G.SortedOffers(false, false), false
		local first, sure = 0, false
		for _, o in ipairs(top) do sure = sure or not o.guess end -- hat noch keiner alles da, wird weiter gesucht
		while top[first + 1] and first < 10 and G.Tier(top[first + 1].name) > 0 do first = first + 1 end
		for i = 1, math.min(first + TOP, #top) do -- erst Gilde und Lieblinge, dann die fünf besten
			local o = top[i]
			if o.guess and total < (sure and BATCH or BATCH * 4) then busy = true if ask(r, o.name) then total = total + 1 end end
		end
		for _, o in ipairs(G.offers) do if o.guess and r.asked[o.name] then busy = true end end
		if busy then G.After(1, check) else r.idle = true G.Fire("CHANGED") end
	end
	function r.verify(name) if ask(r, name) and r.idle then r.idle = false G.After(1, check) end end
	G.After(0.2, check)
end
function G.Verify(name) -- angetippt: stimmt der Preis noch?
	for _, o in ipairs(G.offers) do if o.name == name and o.guess and G.asked and G.asked.verify then G.asked.verify(name) end end
end
local SMALL = 60 -- ab so vielen Anbietern gehen auch Fragen nach Abklingzeiten geflüstert statt in den Kanal
local function candidates(r) -- wer hier ist, es kann und noch nicht gefragt wurde: Lieblinge, eigene Sprache, Rest; sonst ausgelost
	local map, now, t = G.City(), time(), {}
	for name, c in pairs(G.db.crafters) do
		if here(c, map, now) and not r.told[name] and not G.db.blocked[name] and r.match(c.r) then
			t[#t + 1] = { name, (G.Tier(name) > 0 and -G.Tier(name) or G.Foreign(c.l) and 2 or 1) + math.random() }
		end
	end
	table.sort(t, function(a, b) return a[2] < b[2] end)
	return t
end
local whispers
function whispers(r)
	local list = candidates(r)
	r.at, r.left = GetTime(), #list
	function r.open() return r.left > 0 end
	local i, last = 0, math.min(BATCH, #list)
	local function step(burst)
		if r.stop() then return end
		if i >= last then
			G.Fire("CHANGED")
			G.After(3, function() if not r.stop() and #G.offers == 0 and r.left > 0 then whispers(r) end end) -- noch keiner: die Nächsten fragen
			return
		end
		for _ = 1, burst do
			if i < last and r.tell(list[i + 1][1]) then i = i + 1 r.told[list[i][1]], G.probed[list[i][1]] = true, GetTime() r.left = r.left - 1 end
		end
		G.After(1.1, function() step(1) end)
	end
	step(5) -- fünf sofort, dann einer pro Sekunde: mehr erlaubt das Spiel nicht
end
function G.StartRounds(r)
	r.at, r.from, r.to, r.told = GetTime(), 0, 0, {}
	function r.open() return r.to < 1000 end
	if r.wanted and not G.NoDb and (G.CrowdKnown() or #candidates(r) >= TOP) and #candidates(r) > 0 then return fromDb(r) end
	-- Gilde und Lieblinge fragen wir zuerst und direkt, egal ob sie ausgelost würden
	if r.wanted then
		local n = 0
		for tier = 3, 1, -1 do for name, c in pairs(G.db.crafters) do
			if n < 10 and G.Tier(name) == tier and c.r and c.r ~= "" and not G.db.blocked[name] and r.match(c.r) and (G.IsOnline(name) or here(c, G.City(), time())) then
				if r.tell(name) then n, G.probed[name] = n + 1, GetTime() end
			end
		end end
	end
	local step
	function step()
		if r.stop() then return end
		if G.People() > SMALL and #candidates(r) > 0 then r.more = function() whispers(r) end return whispers(r) end
		if r.to >= 1000 then return end
		local got = r.to > 0 and select(1, r.count()) or 0
		local same, other = G.Crowd(r.match)
		local from, to = r.to, nil
		if G.CrowdKnown() then to = reach(from, same, other)
		elseif from == 0 then to = PROBE -- noch keine Datenbank: erst eine kleine Stichprobe
		elseif from == PROBE and got <= 1 then to = 1000 -- wenige Anbieter: alle fragen
		else to = reach(from, math.max(same, got * 500 / math.min(from, 500)), other) end
		r.from, r.to, r.at = from, to, GetTime()
		r.ask(from, to)
		G.Fire("CHANGED")
		local probe = to == PROBE
		G.After(probe and 1.7 or 4.5, function()
			if r.stop() then return end
			local x, y = r.count()
			if probe or x + y < ENOUGH then step() end
			G.Fire("CHANGED")
		end)
	end
	r.more = step
	step()
end
-- Geflüsterte Frage an jemanden, der gerade offline ging: Das Spiel meldet "nicht gefunden". Die Zeile verstecken und ihn austragen.
G.probed = {}
local function gone(text)
	text = G.Str(text)
	local form = ERR_CHAT_PLAYER_NOT_FOUND_S
	if not text or type(form) ~= "string" then return false end
	local a, b = form:match("^(.-)%%s(.*)$")
	if not a or text:sub(1, #a) ~= a or b ~= "" and text:sub(-#b) ~= b then return false end
	local name = text:sub(#a + 1, #text - #b)
	local at = G.probed[name]
	if not at or GetTime() - at > 8 then return false end
	if G.db.crafters[name] then G.db.crafters[name].x = 0 end
	return true
end
local filter = ChatFrame_AddMessageEventFilter or ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter
if filter then pcall(filter, "CHAT_MSG_SYSTEM", function(_, _, text) local ok, v = pcall(gone, text) return ok and v or false end) end

---------------------------------------------------------------------------
-- Ganze Datenbank übernehmen: Ein Neuer fragt in die Runde (W), wer helfen kann, meldet sich (H), der Neue sucht sich einen aus (G),
-- und der schickt im Hintergrund alles, was seit dem letzten Abgleich dazukam (V). Höchstens einmal pro Woche.
-- Einträge aus zweiter Hand (h) zeigen nur, wer etwas kann. Ob jemand da ist und was er nimmt, erfährt man immer von ihm selbst.
---------------------------------------------------------------------------
local WEEK, MAX = 7 * 86400, 2000
local helpers, chosen, tries, giving, gaveAt, asked = nil, nil, 0, false, -1000, nil
local function size() local n = 0 for _, c in pairs(G.db.crafters) do if c.r and c.r ~= "" then n = n + 1 end end return n end
local function sync()
	if chosen and GetTime() - chosen.at > 1500 then chosen = nil end
	if chosen or helpers or tries >= 4 or not G.ChannelReady() then return end
	local full = time() - (G.db.synced or 0) >= WEEK
	if not full and (G.CrowdKnown() or asked == G.City()) then return end -- unter der Woche nur kurz: wer ist hier?
	tries, helpers, asked = tries + 1, {}, G.City()
	if not G.Send("CHANNEL", nil, "W") then helpers = nil return end
	G.After(9, function()
		local best, n
		for name, c in pairs(helpers) do if not n or c > n then best, n = name, c end end
		helpers = nil
		if not best then return end
		chosen = { name = best, at = GetTime(), full = full }
		G.Send("WHISPER", best, "G", full and math.min(60, math.ceil((time() - (G.db.synced or 0)) / 86400)) or 0, G.City())
	end)
end
C_Timer.NewTicker(180, function() if G.db then G.Safe(sync) end end)
G.On("PLAYER_ENTERING_WORLD", function() G.After(25, function() if G.db then G.Safe(sync) end end) end)
function G.OnMsg.W(sender)
	if G.db.blocked[sender] or giving or GetTime() - gaveAt < 600 then return end
	local n = size()
	if n < 2 then return end
	if math.random() > 4 / math.max(4, G.People()) then return end -- bei vielen melden sich nur etwa vier
	G.After(math.random(1, 60) / 10, function() G.Send("WHISPER", sender, "H", n) end)
end
function G.OnMsg.H(sender, f) if helpers and not G.db.blocked[sender] then helpers[sender] = math.min(MAX, tonumber(f[1]) or 0) end end
function G.OnMsg.G(sender, f)
	if giving or GetTime() - gaveAt < 600 or G.db.blocked[sender] then return end
	local days, map, list, now = math.max(0, math.min(60, tonumber(f[1]) or 60)), tonumber(f[2]), {}, time()
	for name, c in pairs(G.db.crafters) do
		if c.r and c.r ~= "" and name ~= sender and not name:find("[,;~|]") then
			local near = here(c, map, now) and not c.h
			if near or now - c.t < days * 86400 then list[#list + 1] = { name, c, near and 1 or 0, math.random() } end
		end
	end
	table.sort(list, function(x, y) -- wer gerade hier ist zuerst (ausgelost), dann nach Frische
		if x[3] ~= y[3] then return x[3] > y[3] end
		if x[3] == 1 then return x[4] < y[4] end
		return x[2].t > y[2].t
	end)
	giving, gaveAt = true, GetTime()
	local i, last = 1, math.min(days == 0 and 100 or MAX, #list)
	local function step()
		if not G.QueueIdle() then return G.After(2, step) end -- eigene Aufträge gehen vor
		local t, len = {}, 0
		while i <= last do
			local name, c = list[i][1], list[i][2]
			local e = name .. "," .. c.r .. "," .. (c.l and G.LangTag(c.l) or "") .. "," .. math.floor((now - c.t) / 86400) .. (list[i][3] == 1 and "!" or "") .. (c.f and "," .. G.B36(c.f) or "")
			if len + #e + 1 > 200 then break end
			t[#t + 1], len, i = e, len + #e + 1, i + 1
		end
		G.Send("WHISPER", sender, "V", i > last and 1 or 0, table.concat(t, ";"))
		if i <= last then G.After(1.5, step) else giving = false end
	end
	step()
end
local CODE = {}
for _, l in ipairs(G.LANGS) do CODE[G.LangTag(l[1])] = l[1] end
function G.OnMsg.V(sender, f)
	if not chosen or chosen.name ~= sender or GetTime() - chosen.at > 3600 then return end
	for e in (f[2] or ""):gmatch("[^;]+") do
		local name, raw, tag, days, near, fee = e:match("^([^,]+),([%w_%-]+),(%a*),(%d+)(!?),?(%w*)$")
		days = tonumber(days)
		if name and #name < 60 and #raw <= 60 and days <= 60 then
			local c, t = G.db.crafters[name], time() - days * 86400
			if not c or not c.r or c.h and c.t < t then G.db.crafters[name] = { t = t, r = raw, l = CODE[tag], f = G.From36(fee), h = true } c = G.db.crafters[name] end
			if near == "!" and c.h then c.m, c.x = G.City(), time() + 1800 present[name] = { x = c.x, m = c.m } end -- soll gerade hier sein, die direkte Frage zeigt es -- nie über Selbstgehörtes
		end
	end
	if f[1] == "1" then if chosen.full then G.db.synced = time() end chosen = nil G.Fire("CHANGED") end
end
function G.KnownFor(match) -- so viele kenne ich, die das können, egal ob sie da sind
	local n = 0
	for name, c in pairs(G.db.crafters) do if c.r and c.r ~= "" and not G.db.blocked[name] and match(c.r) then n = n + 1 end end
	return n
end
G.Listen("READY", function() -- Datenbank begrenzen: die am längsten nicht Gehörten fliegen raus
	local t = {}
	for name, c in pairs(G.db.crafters) do t[#t + 1] = { name, c.t or 0 } end
	if #t <= 2 * MAX then return end
	table.sort(t, function(x, y) return x[2] > y[2] end)
	for i = 2 * MAX + 1, #t do G.db.crafters[t[i][1]] = nil end
end)
