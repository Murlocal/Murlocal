-- Travel: Murlocal Summon (Hexenmeister) und Murlocal Port (Magier). Beide laufen gleich: Seite öffnen, Anbieter wählen, bestellen,
-- der Anbieter nimmt an und lädt ein.
--   Summon: Der Hexenmeister darf überall stehen, auch in der Stadt. Bestellen kann nur, wer selbst außerhalb der Hauptstädte ist.
--           beschwören -> Kunde ist da -> Handel -> Bewertung
--   Port:   Gefragt werden alle Magier in der eigenen Zone.   Handel -> Portal -> Kunde geht durch -> Bewertung
-- Dafür gibt es einen eigenen Kanal je Fraktion. Anbieter sind darin, solange sie anbieten; Kunden nur, wenn sie die Seite öffnen.
--   P wer hat etwas? (Reisekanal): Frage, Bereich von und bis, Sprache, s oder p, Karte des Kunden (nur bei p)
--   J ich: Frage, Karte, Ort, "Dienst,Preis.Dienst,Preis", Sterne*10, Stimmen, Aufträge, Kunden, Wartezeit, Sprache, Helfer, g = für dich kostenlos
-- Die Idee stammt vom Addon Wuber (Anita Lift, GPL-3.0); der Code hier ist neu geschrieben.
local _, G = ...
local L = G.L
local SUMMON = 9000017
G.SUMMON = SUMMON
G.rides, G.ride = {}, nil -- [Name:Dienst] = Angebot, gewählter Schlüssel
local PORTALS = {}
for _, e in ipairs(G.SERVICES) do if e.slot == "Portal" then PORTALS[#PORTALS + 1] = e end end
local on = G.OnMsg

---------------------------------------------------------------------------
-- Reisekanal
---------------------------------------------------------------------------
local function name() return UnitFactionGroup("player") == "Horde" and "MurlocalTH" or "MurlocalTA" end
local function index()
	local ok, id = pcall(GetChannelName, name())
	id = ok and G.Num(id) or 0
	return id > 0 and id or nil
end
G.TravelIndex = index
local joining, wanted = false, -1000 -- wanted: wann zuletzt jemand die Seite offen hatte
local function join(after)
	if index() then if after then after() end return end
	if joining then return end
	joining = true
	local tries = 0
	local function try()
		tries = tries + 1
		if index() then
			joining = false
			if ChatFrame_RemoveChannel and DEFAULT_CHAT_FRAME then pcall(ChatFrame_RemoveChannel, DEFAULT_CHAT_FRAME, name()) end
			if after then after() end
			G.Fire("CHANGED")
			return
		end
		local ok, first = pcall(GetChannelList) -- erst Allgemein und Handel ihre Plätze lassen
		if ok and first and tries % 5 == 1 then pcall(JoinTemporaryChannel or JoinChannelByName, name()) end
		if tries < 15 then G.After(1, try) else joining = false G.Fire("CHANGED") end
	end
	try()
end
function G.CanSummon() -- hier und jetzt; auch in der Hauptstadt
	local ok, inside = pcall(IsInInstance)
	return not (ok and G.Plain(inside) == true)
end
local function mapId() local ok, id = pcall(C_Map.GetBestMapForUnit, "player") return ok and G.Num(id) or 0 end
local function goods(kind) -- was ich gerade anbiete
	local t = {}
	if not G.char or not G.char.active then return t end
	if kind ~= "p" and G.Offers(SUMMON) then t[1] = G.bySpell[SUMMON] end
	if kind ~= "s" then for _, e in ipairs(PORTALS) do if G.Offers(e.spell) and e.city ~= mapId() then t[#t + 1] = e end end end
	return t
end
C_Timer.NewTicker(10, function()
	if not G.char then return end
	G.Safe(function()
		if #goods() > 0 then join()
		elseif index() and GetTime() - wanted > 300 and LeaveChannelByName then pcall(LeaveChannelByName, name()) end
	end)
end)
local function mapName(id)
	local ok, info = pcall(C_Map.GetMapInfo, id)
	return ok and type(info) == "table" and G.Str(info.name) or "?"
end
local function place() -- Karte und Unterort des Hexenmeisters
	local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
	local ok2, sub = pcall(GetSubZoneText)
	return ok and G.Num(id) or 0, G.CutBytes(G.Clean(ok2 and G.Str(sub) or ""), 40)
end
local function helpers(who) -- zum Klicken braucht es zwei weitere Leute in der Gruppe
	local n = 0
	for i = 1, 4 do
		local u = "party" .. i
		if UnitExists(u) and not (who and G.SameName(G.UnitFull(u), who)) then n = n + 1 end
	end
	return n
end
G.SummonHelpers = helpers

---------------------------------------------------------------------------
-- Hexenmeister antwortet
---------------------------------------------------------------------------
local answered = {}
function on.P(sender, f)
	local kind = f[5] == "p" and "p" or "s"
	if #goods(kind) == 0 or G.Away() or G.db.blocked[sender] then return end
	if kind == "p" and tonumber(f[6]) ~= mapId() then return end -- Portale nur für Leute in derselben Zone
	if f[7] ~= "" and f[7] ~= nil then -- direkt oder über die Gilde gefragt: immer antworten
	elseif G.Close(sender) then if tonumber(f[2]) ~= 0 then return end -- Gilde und Freunde gleich in der ersten Runde
	elseif not G.MyTurn(f[1], f[2], f[3], f[4]) then return end
	if answered[sender] and GetTime() - answered[sender] < 2 then return end
	answered[sender] = GetTime()
	G.After(math.random(1, 12) / 10, function()
		local t, gift = {}, false
		for i, e in ipairs(goods(kind)) do
			local price, why = G.PriceFor(e.spell, sender)
			t[i], gift = G.B36(e.index) .. "," .. G.B36(price), gift or why == "g"
		end
		if #t == 0 then return end
		local map, sub = place()
		local s = G.char.stats
		G.Send("WHISPER", sender, "J", f[1], map, sub, table.concat(t, "."), math.floor(G.Stars() * 10 + 0.5), s.votes, s.orders, G.Customers(), G.B36(G.WaitTime()), G.Online(), helpers(), gift and "g" or "")
	end)
end

---------------------------------------------------------------------------
-- Kunde fragt, sobald er die Seite öffnet
---------------------------------------------------------------------------
local WANT, look = 50, nil
local function count() local n, seen = 0, {} for _, o in pairs(G.rides) do if not seen[o.name] then seen[o.name] = true n = n + 1 end end return n end
G.RideCount = count
function G.RidesLooking() return joining or look ~= nil and look.busy or false end
function G.RidesMore() return look ~= nil and not look.busy and look.to < 1000 end
local function round(q) -- erst eine kleine Stichprobe, daraus ergibt sich, wie viele Plätze die nächste Runde braucht
	if look ~= q or q.to >= 1000 then q.busy = false return end
	local from, got = q.to, count()
	local to = from == 0 and 25 or got <= 1 and 1000 or math.min(1000, from + math.max(25, math.ceil(WANT * from / got)))
	q.to, q.busy = to, true
	G.Send("TRAVEL", nil, "P", q.id, from, to, G.Online(), q.kind, q.kind == "p" and mapId() or "")
	G.After(from == 0 and 1.9 or 3.5, function()
		if look ~= q then return end
		if count() < q.want then round(q) else q.busy = false end
		G.Fire("CHANGED")
	end)
end
function G.CanAsk(kind) return kind == "p" or not G.City() end -- in der Hauptstadt helfen die Magier
function G.FindRides(kind, again)
	if not G.CanAsk(kind) then G.rides, G.ride, look = {}, nil, nil return end
	wanted = GetTime()
	if look and look.kind == kind and look.map == mapId() and GetTime() - look.at < (again and 8 or 90) then return end
	look = { id = tostring(math.random(100000, 999999)), at = GetTime(), kind = kind, map = mapId(), to = 0, busy = true, want = WANT * 0.6 }
	G.rides, G.ride = {}, nil
	local q = look
	-- Zweiter Weg neben dem Kanal: die Gilde und Anbieter, die in den letzten zwei Stunden geantwortet haben
	local function ask(chan, who) return G.Send(chan, who, "P", q.id, 0, 1000, G.Online(), kind, kind == "p" and mapId() or "", "d") end
	ask("GUILD")
	local known = {}
	for n, r in pairs(G.db.riders or {}) do
		if time() - r.t > 7200 then G.db.riders[n] = nil elseif r[kind] and not G.db.blocked[n] then known[#known + 1] = n end
	end
	table.sort(known, function(a, b) return G.db.riders[a].t > G.db.riders[b].t end)
	for i = 1, math.min(4, #known) do if ask("WHISPER", known[i]) then G.probed[known[i]] = GetTime() + 4 end end -- wer offline ist, macht keine Meldung im Chat
	join(function() round(q) end)
	G.After(20, function() if look == q and q.to == 0 then if count() > 0 then q.to, q.busy = 1000, false else look = nil end G.Fire("CHANGED") end end) -- Kanal nicht erreichbar
end
function G.MoreRides() if G.RidesMore() then look.want = count() + WANT * 0.6 round(look) G.Fire("CHANGED") end end
function on.J(sender, f)
	if not look or f[1] ~= look.id or G.db.blocked[sender] then return end
	local map = tonumber(f[2])
	if not map then return end
	local function int(k, max) return math.max(0, math.min(max, math.floor(tonumber(f[k]) or 0))) end
	local wait, n = math.min(3600, G.From36(f[9]) or 0), 0
	for i, p in (f[4] or ""):gmatch("(%w+),(%w+)") do
		local e, price = G.byIndex[G.From36(i) or 0], G.From36(p)
		n = n + 1
		-- wer mehr als den Höchstpreis verlangt, taucht nicht auf; Portale in die eigene Stadt auch nicht
		if n <= 8 and e and price and price <= (G.CapOf(e) or 0) and e.slot == (look.kind == "p" and "Portal" or "Summon") and (not e.city or e.city ~= mapId()) then
			local port = e.slot == "Portal"
			local key = sender .. ":" .. e.spell
			G.db.riders = G.db.riders or {}
			local r = G.db.riders[sender] or {}
			r.t, r[look.kind], G.db.riders[sender] = time(), true, r
			G.rides[key] = { key = key, name = sender, total = price, travel = true, port = port, stock = true, lines = { { s = e.spell, q = 1, f = false, p = price } }, zone = port and G.ShortName(e) or mapName(map),
				place = not port and mapName(map) or nil, sub = G.Clean(f[3] or "", 60), stars = int(5, 50) / 10, votes = int(6, 1e6), orders = int(7, 1e6), customers = int(8, 1e6), wait = wait, busy = wait > 0,
				lang = G.LANG[f[10] or ""] and f[10] or nil, helpers = int(11, 4), gift = f[12] == "g" }
		end
	end
	G.Fire("CHANGED")
end
function G.SortedRides(q) -- Gilde, Freunde und Lieblinge zuerst, dann nach Gebiet; darin freie vor beschäftigten, dann der Preis
	local t = {}
	for _, o in pairs(G.rides) do if q == "" or (o.zone .. " " .. o.sub):lower():find(q, 1, true) then o.tier = G.Tier(o.name) t[#t + 1] = o end end
	table.sort(t, function(a, b)
		if a.tier ~= b.tier then return a.tier > b.tier end
		if a.tier == 0 and a.zone ~= b.zone then return a.zone < b.zone end
		if a.busy ~= b.busy then return b.busy end
		if a.total ~= b.total then return a.total < b.total end
		if a.stars ~= b.stars then return a.stars > b.stars end
		return a.name < b.name
	end)
	return t
end

---------------------------------------------------------------------------
-- Begleiter durch den Auftrag, für beide Seiten: ein kleines Fenster mit dem nächsten Schritt.
-- Handel öffnen darf das Addon nach einem Klick. Gold einlegen und "Handeln" drücken muss der Spieler im Spiel selbst.
-- Zaubern geht nur mit einem geschützten Knopf.
---------------------------------------------------------------------------
local function leg(o) -- die Reise eines Auftrags; nur wenn er aus nichts anderem besteht
	local e = o and #o.lines == 1 and G.bySpell[o.lines[1].s]
	return e and G.CapOf(e) and e or nil
end
function G.PortOf(o) local e = leg(o) return e and e.slot == "Portal" and e or nil end
local function near(unit)
	local ok, v = pcall(CheckInteractDistance, unit, 2) -- 2 = nah genug zum Handeln
	return ok and G.Plain(v) == true
end
-- Auf einem anderen Layer? Das Spiel nennt dann einen Grund, warum man sich nicht sieht. Ob Forever das immer meldet, zeigt erst der Test.
function G.OtherLayer(unit)
	if not unit or type(UnitPhaseReason) ~= "function" then return false end
	local ok, why = pcall(UnitPhaseReason, unit)
	return ok and G.Num(why) ~= nil
end
-- Schritt: kind (cast = geschützter Knopf, trade, done oder nil = nur Hinweis), Text, Makro
function G.TravelStep(o)
	local e = leg(o)
	if not e or o.state ~= "run" then return nil end
	local seller, port, unit = o.role == "seller", e.slot == "Portal", G.PartyToken(o.who)
	local money = G.MoneyExact(o.total)
	if not unit then return "wait", seller and L.TS_INVITED or L.TS_JOIN end
	if G.trade and not G.trade.closed and G.SameName(G.trade.who, o.who) then return "wait", seller and L.TS_GET:format(money) or L.TS_PUT:format(money) end
	local close = near(unit)
	if port then
		if not close and G.OtherLayer(unit) then return "wait", L.TS_LAYER end
		if o.fare or o.total == 0 then -- bezahlt oder geschenkt
			if not seller then return "wait", close and L.TS_THROUGH or L.TS_GO .. (o.at and ": " .. o.at or "") end
			if o.opened then return "done", L.TS_OPENED end
			return "cast", G.FullName(e), "/cast " .. G.FullName(e)
		end
		if not close then return "wait", seller and L.TS_COMING or L.TS_GO .. (o.at and ": " .. o.at or "") end
		return "trade", seller and L.TS_GET:format(money) or L.TS_PUT:format(money)
	end
	if close and o.total == 0 then return "done", L.ORDER_FINISHED end
	if close then return "trade", seller and L.TS_GET:format(money) or L.TS_PUT:format(money) end
	if not seller then return "wait", L.TS_ACCEPT end
	local n = helpers(o.who)
	return "cast", n >= 2 and L.SUMMON_READY or L.SUMMON_NEED:format(n), "/target " .. unit .. "\n/cast " .. G.FullName(e)
end
local box
local function build()
	local C = G.C
	box = CreateFrame("Frame", "MurlocalSummon", UIParent)
	box:SetSize(364, 64)
	box:SetFrameStrata("TOOLTIP")
	box:SetPoint("TOP", UIParent, "TOP", 0, -220)
	box:Hide()
	local edge = G.Fill(box, C.mint, "card")
	edge:SetAllPoints(box)
	local bg = G.Fill(box, C.screen, "card", "BORDER")
	bg:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
	bg:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
	box.a = G.Text(box, 14, C.text, "LEFT", 212)
	box.a:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -13)
	box.b = G.Text(box, 12, C.muted, "LEFT", 212)
	box.b:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -35)
	box.go = G.Button(box, 118, 36, "main", 12)
	box.go:SetPoint("RIGHT", box, "RIGHT", -12, 0)
	box.go:Click(function()
		local o = G.char.order
		local kind = G.TravelStep(o)
		if kind == "trade" then G.OpenTrade()
		elseif kind == "done" then G.Tick(1) end
	end)
	box.look = G.Button(box, 118, 36, "main", 12)
	box.look:SetPoint("RIGHT", box, "RIGHT", -12, 0)
	box.look:EnableMouse(false)
	local cast = CreateFrame("Button", "MurlocalSummonCast", box, "SecureActionButtonTemplate")
	cast:SetAllPoints(box.look)
	cast:RegisterForClicks("AnyUp", "AnyDown")
	cast:SetAttribute("useOnKeyDown", false)
	cast:SetAttribute("type", "macro")
	box.cast = cast
end
local function update()
	if InCombatLockdown() then return end
	local o = G.char and G.char.order
	local e = leg(o)
	-- Angekommen? Der Kunde merkt es an seiner Karte, damit ist der Auftrag auf beiden Seiten fertig
	if e and e.slot == "Portal" and (o.fare or o.total == 0) and o.state == "run" and o.role == "buyer" and mapId() == e.city then G.Tick(1) return end
	local kind, text, macro = nil, nil, nil
	if o then kind, text, macro = G.TravelStep(o) end
	if not kind then if box then box:Hide() end return end
	if not box then build() end
	box.a:SetText((o.who:gsub("%-.*", "")) .. ", " .. G.ShortName(e))
	box.b:SetText(text)
	box.go:SetShown(kind == "trade" or kind == "done")
	if kind == "trade" then box.go:Set(L.TRADE_NOW) elseif kind == "done" then box.go:Set(L.DONE) end
	box.look:SetShown(kind == "cast")
	box.cast:SetShown(kind == "cast")
	if kind == "cast" then
		box.look:Set(e.slot == "Portal" and L.PORTAL_DO or L.SUMMON_DO)
		box.cast:SetAttribute("macrotext", macro)
	end
	box:Show()
end
C_Timer.NewTicker(0.5, function() G.Safe(update) end)
G.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
	local o = G.char and G.char.order
	local e = G.PortOf(o)
	if unit == "player" and e and o.role == "seller" and G.Num(spell) == e.nameSpell then o.opened = true end
end)
G.On("PLAYER_REGEN_DISABLED", function() if box then box:Hide() end end)
G.On("ZONE_CHANGED_NEW_AREA", function() if look then look, G.rides, G.ride = nil, {}, nil G.Fire("CHANGED") end end) -- andere Zone, andere Anbieter
