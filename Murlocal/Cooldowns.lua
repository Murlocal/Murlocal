-- Berufe mit Abklingzeit: Transmutieren, Mondstoff, Salzstreuer. Der Kunde bringt die Mats, der Handwerker gibt seine Abklingzeit.
-- Angeboten wird nur, was der Handwerker freigeschaltet hat und was gerade wirklich bereit ist. Rezepte stehen in Services.lua.
local _, G = ...
local L = G.L
local LIST = {}
for _, e in ipairs(G.SERVICES) do if e.cd then LIST[#LIST + 1] = e end end
G.COOLDOWNS = LIST

---------------------------------------------------------------------------
-- Eigene Abklingzeiten. char.cd[Zauber] = Zeitpunkt, ab dem es wieder geht (0 = bereit, nil = noch nie nachgesehen)
---------------------------------------------------------------------------
local function put(e, left) G.char.cd[e.spell] = left > 1 and time() + math.ceil(left) or 0 end
local function left(start, dur) -- Rest in Sekunden; nil, wenn nichts läuft
	start, dur = G.Num(start), G.Num(dur)
	if not start or not dur or start <= 0 or dur < 60 then return nil end
	if start > GetTime() + 1 then start = start - 2 ^ 32 / 1000 end -- der Startwert läuft bei langer Laufzeit des Rechners über
	local v = start + dur - GetTime()
	return v > 1 and v or nil
end
local function own() -- offenes Berufsfenster: nur das eigene zählt
	local T = C_TradeSkillUI
	if not T or not T.GetRecipeInfo then return nil end
	for _, fn in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do
		if T[fn] then local ok, v = pcall(T[fn]) if ok and G.Plain(v) then return nil end end
	end
	return T
end
local function readWindow()
	local T = own()
	local base = T and T.GetBaseProfessionInfo and T.GetBaseProfessionInfo()
	local prof = type(base) == "table" and G.Num(base.professionID) or 0
	if not T or type(T.GetRecipeCooldown) ~= "function" or prof == 0 then return end
	for _, e in ipairs(LIST) do
		if e.prof == prof and not e.tool then
			local ok, r = pcall(T.GetRecipeInfo, e.spell)
			if ok and type(r) == "table" and G.Plain(r.learned) == true then
				G.char.cdKnown[e.spell], G.char.known[e.spell] = true, true
				local okC, v = pcall(T.GetRecipeCooldown, e.spell)
				if okC and (v == nil or G.Num(v)) then put(e, G.Num(v) or 0) end
			end
		end
	end
	G.Fire("CHANGED")
end
local function readSpells() -- ohne Fenster: eine laufende Abklingzeit zählt. "Nichts läuft" allein beweist hier nichts, außer beim Gegenstand
	for _, e in ipairs(LIST) do
		if G.char.known[e.spell] then
			if e.tool then
				local fn = C_Container and C_Container.GetItemCooldown or C_Item and C_Item.GetItemCooldown or GetItemCooldown
				local ok, s, d = pcall(fn, e.tool)
				if ok and G.Num(s) then put(e, left(s, d) or 0) end
			else
				local v
				if C_Spell and C_Spell.GetSpellCooldown then
					local ok, c = pcall(C_Spell.GetSpellCooldown, e.spell)
					v = ok and type(c) == "table" and left(c.startTime, c.duration) or nil
				elseif GetSpellCooldown then
					local ok, s, d = pcall(GetSpellCooldown, e.spell)
					v = ok and left(s, d) or nil
				end
				if v then put(e, v) end
			end
		end
	end
end
function G.CdLeft(e) -- Sekunden bis bereit, 0 = bereit, nil = unbekannt
	local t = G.char.cd[e.spell]
	return t and math.max(0, t - time()) or nil
end
function G.CdReady(e) return G.CdLeft(e) == 0 end
G.Listen("READY", function()
	local ch = G.char
	ch.cd, ch.cdKnown = ch.cd or {}, ch.cdKnown or {}
	if not ch.coolSet then ch.coolSet, ch.noOffer.Cool = true, true end -- anbieten nur, wenn man es selbst einschaltet
end)
local wait
for _, ev in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE" }) do
	G.On(ev, function() if not wait then wait = true G.After(0.8, function() wait = false readWindow() end) end end)
end
G.On("PLAYER_ENTERING_WORLD", function() G.After(6, function() readSpells() G.Fire("CHANGED") end) end)
local bag
G.On("BAG_UPDATE_DELAYED", function() -- der Salzstreuer kann dazukommen oder weggehen
	if bag then return end
	bag = true
	G.After(3, function() bag = false G.LearnServices() readSpells() end)
end)
G.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
	local e = unit == "player" and G.Num(spell) and G.bySpell[spell]
	if not e or not e.cd then return end
	for _, x in ipairs(LIST) do if x == e or e.group and x.group == e.group then put(x, e.cd) end end -- sofort sperren, das Spiel liefert den genauen Wert nach
	G.After(1, function() readSpells() G.Fire("CHANGED") end)
	G.Fire("CHANGED")
end)

---------------------------------------------------------------------------
-- Kunde: wer hat gerade etwas frei? Kommt beim Öffnen der Rubrik, nicht erst an der Kasse.
---------------------------------------------------------------------------
G.cool = {} -- [Zauber] = { [Name] = Trinkgeld }
local lastLook = -100
function G.Look()
	if GetTime() - lastLook < 45 then return end
	if not G.City() then return end
	if not G.ChannelReady() then G.EnsureChannel() return end
	lastLook = GetTime()
	G.cool = {}
	if G.CrowdKnown() and not G.NoDb then return end -- steht alles in den Ansagen
	G.SendLook()
	G.After(4, function() G.Fire("CHANGED") end)
end
function G.Looking() return GetTime() - lastLook < 4 end
G.On("ZONE_CHANGED_NEW_AREA", function() lastLook, G.cool = -100, {} end)
function G.CoolOf(e) -- Zahl der Anbieter, niedrigstes und höchstes Trinkgeld
	local n, low, high = 0, nil, nil
	for name, p in pairs(G.cool[e.spell] or {}) do
		if not G.db.blocked[name] then n, low, high = n + 1, math.min(low or p, p), math.max(high or p, p) end
	end
	local map, now = G.City(), time()
	for name, c in pairs(G.db.crafters) do -- dazu alle, die es angesagt haben
		if c.d and c.d[e.index] and c.m == map and (c.x or 0) > now and not (G.cool[e.spell] and G.cool[e.spell][name]) and not G.db.blocked[name] then
			local p = G.FeeOf(c, e) or 0
			n, low, high = n + 1, math.min(low or p, p), math.max(high or p, p)
		end
	end
	return n, low, high
end
function G.MatsText(e)
	local t = {}
	for i, m in ipairs(e.mats) do t[i] = (m.n > 1 and m.n .. "x " or "") .. G.ItemName(m.id) end
	return table.concat(t, ", ")
end
