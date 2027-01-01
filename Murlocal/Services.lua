-- Dienste ohne Rezept: Schlösser knacken, Portale, Wasser und Brot, Buffs, Unterschriften.
-- Sie laufen durch denselben Korb und dieselbe Kasse wie Verzauberungen. Netzwerknummern ab 5001, nie umsortieren.
local _, G = ...
local L = G.L
-- key = eigene Nummer, req = einer dieser Zauber muss bekannt sein, lvl = Mindeststufe des Anbieters, each = ein Handel pro Stück
local LIST = {
	{ key = 9000001, slot = "Lock", box = 175 }, { key = 9000002, slot = "Lock", box = 225 },
	{ key = 9000003, slot = "Food", item = 8079, use = 55, en = "Conjured Crystal Water", drink = true, req = { 10140, 468766 }, casts = 2 },
	{ key = 9000004, slot = "Food", item = 22895, use = 55, en = "Conjured Cinnamon Roll", req = { 28612 }, casts = 2 },
	{ key = 9000005, slot = "Portal", spellName = 10059, en = "Portal: Stormwind", side = "Alliance", city = 1453 },
	{ key = 9000006, slot = "Portal", spellName = 11416, en = "Portal: Ironforge", side = "Alliance", city = 1455 },
	{ key = 9000007, slot = "Portal", spellName = 11419, en = "Portal: Darnassus", side = "Alliance", city = 1457 },
	{ key = 9000008, slot = "Portal", spellName = 11417, en = "Portal: Orgrimmar", side = "Horde", city = 1454 },
	{ key = 9000009, slot = "Portal", spellName = 11418, en = "Portal: Undercity", side = "Horde", city = 1458 },
	{ key = 9000010, slot = "Portal", spellName = 11420, en = "Portal: Thunder Bluff", side = "Horde", city = 1456 },
	{}, {}, {}, {}, {}, -- hier standen Buffs und Steine (bis 0.10); die Plätze bleiben frei, damit die Nummern stimmen
	{}, -- hier standen Unterschriften (bis 0.11.0)
	-- Berufe mit Abklingzeit (cd in Sekunden, Stand Ende Dezember 2026; im Spiel zählt der ausgelesene Wert). group: teilen sich die Abklingzeit
	{ key = 17187, slot = "Cool", spellName = 17187, en = "Transmute: Arcanite", sub = "SVC_COOL", prof = 171, cd = 169200, group = "tm", out = 12360, mats = { { id = 12359, n = 1 }, { id = 12363, n = 1 } } },
	{ key = 1317279, slot = "Cool", spellName = 1317279, en = "Transmute: Legionite", sub = "SVC_COOL", prof = 171, cd = 169200, group = "tm", out = 251290, mats = { { id = 251291, n = 1 }, { id = 248819, n = 1 } } },
	{ key = 18560, slot = "Cool", spellName = 18560, en = "Mooncloth", sub = "SVC_COOL", prof = 197, cd = 342000, out = 14342, mats = { { id = 14256, n = 2 } } },
	{ key = 19567, slot = "Cool", name = "SVC_SALT", sub = "SVC_COOL", req = {}, prof = 165, cd = 255600, tool = 15846, out = 15409, mats = { { id = 8150, n = 1 } }, icon = 19567 },
	{ key = 17559, slot = "Cool", spellName = 17559, en = "Transmute: Air to Fire", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 7078, mats = { { id = 7082, n = 1 } } },
	{ key = 17560, slot = "Cool", spellName = 17560, en = "Transmute: Fire to Earth", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 7076, mats = { { id = 7078, n = 1 } } },
	{ key = 17561, slot = "Cool", spellName = 17561, en = "Transmute: Earth to Water", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 7080, mats = { { id = 7076, n = 1 } } },
	{ key = 17562, slot = "Cool", spellName = 17562, en = "Transmute: Water to Air", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 7082, mats = { { id = 7080, n = 1 } } },
	{ key = 17563, slot = "Cool", spellName = 17563, en = "Transmute: Undeath to Water", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 7080, mats = { { id = 12808, n = 1 } } },
	{ key = 17564, slot = "Cool", spellName = 17564, en = "Transmute: Water to Undeath", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 12808, mats = { { id = 7080, n = 1 } } },
	{ key = 17565, slot = "Cool", spellName = 17565, en = "Transmute: Life to Earth", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 7076, mats = { { id = 12803, n = 1 } } },
	{ key = 17566, slot = "Cool", spellName = 17566, en = "Transmute: Earth to Life", sub = "SVC_COOL", prof = 171, cd = 82800, group = "tm", out = 12803, mats = { { id = 7076, n = 1 } } },
	{ key = 25146, slot = "Cool", spellName = 25146, en = "Transmute: Elemental Fire", sub = "SVC_COOL", prof = 171, cd = 600, group = "tm", out = 7068, mats = { { id = 7077, n = 1 } } },
	{ key = 11479, slot = "Cool", spellName = 11479, en = "Transmute: Iron to Gold", sub = "SVC_COOL", prof = 171, cd = 3600, out = 3577, mats = { { id = 3575, n = 1 } } },
	{ key = 11480, slot = "Cool", spellName = 11480, en = "Transmute: Mithril to Truesilver", sub = "SVC_COOL", prof = 171, cd = 3600, out = 6037, mats = { { id = 3860, n = 1 } } },
}
LIST[#LIST + 1] = { key = 9000017, slot = "Summon", spellName = 698, en = "Ritual of Summoning", sub = "SVC_SUMMON_SUB", lvl = 20 }
-- Wasser und Brot nach Stufen: { Gegenstand, ab Stufe nutzbar, Zauber, Name }. Quelle: Spieltabellen 1.60.1
local WATER = { { 8078, 45, 10139, "Conjured Sparkling Water" }, { 8077, 35, 10138, "Conjured Mineral Water" }, { 3772, 25, 6127, "Conjured Spring Water" }, { 2136, 15, 5506, "Conjured Purified Water" }, { 2288, 5, 5505, "Conjured Fresh Water" }, { 5350, 1, 5504, "Conjured Water" } }
local BREAD = { { 8076, 45, 10145, "Conjured Sweet Roll" }, { 8075, 35, 10144, "Conjured Sourdough" }, { 1487, 25, 6129, "Conjured Pumpernickel" }, { 1114, 15, 990, "Conjured Rye" }, { 1113, 5, 597, "Conjured Bread" }, { 5349, 1, 587, "Conjured Muffin" } }
for k, t in ipairs({ WATER, BREAD }) do
	local req = k == 1 and { 10140, 468766 } or { 28612 }
	for i, x in ipairs(t) do -- wer einen höheren Rang kann, kann auch diesen
		req = { x[3], unpack(req) }
		LIST[#LIST + 1] = { key = 9000020 + k * 10 + i, slot = "Food", item = x[1], use = x[2], en = x[4], drink = k == 1, req = req }
	end
end
for i, skill in ipairs({ 1, 25, 70, 125, 250, 275 }) do LIST[#LIST + 1] = { key = 9000050 + i, slot = "Lock", box = skill } end
for _, s in ipairs(LIST) do
	if s.slot == "Food" then s.max, s.fee, s.en = 6, "Food", s.en .. " (20)" -- in 20er-Stapeln, eine Gebühr je Stapel für alle Stufen
	elseif s.slot == "Lock" then s.max, s.fee, s.each, s.req, s.icon, s.lvl, s.en = 20, "Lock", true, { 1804 }, 1804, math.max(16, math.ceil(s.box / 5)), "Lockbox (skill " .. s.box .. ")" end -- Fertigkeit höchstens 5 je Stufe
end
G.SERVICES = {}
for i, s in ipairs(LIST) do if s.key then -- tex: festes Bild statt Zaubersymbol
	local e = { index = 5000 + i, spell = s.key, slot = s.slot, skill = 0, en = s.en or G.EN[s.name], item = s.item, use = s.use, drink = s.drink, casts = s.casts, box = s.box, fee = s.fee, stats = "", tags = {}, mats = s.mats or {}, svc = true, prof = s.prof, cd = s.cd, group = s.group, tool = s.tool, out = s.out,
		req = s.req or { s.spellName }, lvl = s.lvl, max = s.max or 1, each = s.each, 
		 side = s.side, city = s.city,
		icon = s.icon or s.spellName, nameSpell = s.spellName, key = s.name, sub = s.sub or "SVC_PORTAL_SUB" }
	G.SERVICES[#G.SERVICES + 1], G.byIndex[e.index], G.bySpell[e.spell] = e, e, e
end end
-- Bereiche zum An- und Abwählen. Neue Berufe kommen hier dazu.
G.AREAS = { "ench", "Cool", "Portal", "Summon", "Food", "Lock" }
function G.AreaOf(e) return e.svc and e.slot or "ench" end
function G.OffersArea(area) return not G.char.noOffer[area] end
function G.CanArea(area) -- kann dieser Charakter hier überhaupt etwas?
	for spell in pairs(G.char.known) do local e = G.bySpell[spell] if e and G.AreaOf(e) == area then return true end end
	return false
end
G.SVC_SLOTS = { "Cool", "Portal", "Food", "Lock" }
function G.SpellIcon(id)
	local fn = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
	local ok, v = pcall(fn, id)
	return ok and G.Plain(v) or 134400
end
-- Was der Kunde hier und jetzt sehen soll: nur eigene Fraktion, nicht die Stadt, in der er steht
function G.ServicesIn(slot)
	local out, here = {}, G.City()
	for _, e in ipairs(G.SERVICES) do
		if e.slot == slot and (not e.side or e.side == UnitFactionGroup("player")) and (not e.city or e.city ~= here) then out[#out + 1] = e end
	end
	return out
end
-- Handel je Korbzeile: Kisten einzeln, Wasser und Portale auf einmal
function G.StepCount(line) local e = G.bySpell[line.s] return e.svc and not e.each and 1 or line.q end

-- Kisten in den Taschen: Gegenstand -> Dienst
local BOX = { [4632] = 1, [6354] = 1, [16882] = 1, [4633] = 25, [4634] = 70, [6355] = 70, [16883] = 70, [4636] = 125, [4637] = 175, [13875] = 175, [16884] = 175,
	[4638] = 225, [5758] = 225, [5759] = 225, [5760] = 225, [13918] = 250, [16885] = 250, [12033] = 275 } -- nötige Fertigkeit, Quelle: Spieltabellen 1.60.1
function G.Boxes() -- was in den Taschen liegt, nach Fertigkeit: { e, n, names }
	local out, by, ids = {}, {}, {}
	for id in pairs(BOX) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local n = G.ItemCount(id)
		if n > 0 then
			local skill = BOX[id]
			if not by[skill] then
				local x = { n = 0, names = {} }
				for _, e in ipairs(G.SERVICES) do if e.box == skill then x.e = e end end
				by[skill] = x
				out[#out + 1] = x
			end
			by[skill].n = by[skill].n + n
			table.insert(by[skill].names, G.ItemName(id))
		end
	end
	table.sort(out, function(a, b) return a.e.box < b.e.box end)
	return out
end
function G.FoodTiers(drink) -- alle Stufen, die beste zuerst, dazu die beste für die eigene Stufe
	local out, level, best = {}, G.Num(UnitLevel("player")) or 60, nil
	for _, e in ipairs(G.SERVICES) do if e.item and (e.drink or false) == drink then out[#out + 1] = e end end
	table.sort(out, function(a, b) return a.use > b.use end)
	for _, e in ipairs(out) do if not best and e.use <= level then best = e end end
	return out, best
end

-- Welche Dienste kann dieser Charakter anbieten?
local function saltOk() -- Salzstreuer: Gegenstand in der Tasche und Lederverarbeitung 250
	if G.ItemCount(15846) == 0 then return nil end
	if type(GetProfessions) ~= "function" then return true end
	for _, i in ipairs({ GetProfessions() }) do
		local r = { pcall(GetProfessionInfo, i) }
		if r[1] and G.Num(r[8]) == 165 then return (G.Num(r[4]) or 0) >= 250 or nil end
	end
	return nil
end
local function lockSkill() -- echte Fertigkeit im Schlossknacken, wenn das Spiel sie nennt
	if type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then return nil end
	local name = C_Spell and C_Spell.GetSpellName and select(2, pcall(C_Spell.GetSpellName, 1809))
	local ok, n = pcall(GetNumSkillLines)
	for i = 1, ok and G.Num(n) or 0 do
		local r = { pcall(GetSkillLineInfo, i) }
		if r[1] and G.Str(r[2]) and G.Str(r[2]) == G.Str(name) then return G.Num(r[5]) end
	end
	return nil
end
local function learn()
	local known = IsPlayerSpell or C_SpellBook and C_SpellBook.IsSpellKnown
	if not known then return end
	local level = G.Num(UnitLevel("player")) or 1
	for _, e in ipairs(G.SERVICES) do
		local yes = nil
		if level >= (e.lvl or 1) then
			for _, id in ipairs(e.req) do
				local ok, v = pcall(known, id)
				if ok and G.Plain(v) == true then yes = true end
			end
			if yes and e.box and lockSkill() then yes = lockSkill() >= e.box or nil end
		end
		if e.cd and not e.tool then yes = yes or G.char.cdKnown[e.spell] end
		if e.tool then yes = saltOk() end
		G.char.known[e.spell] = yes
	end
	G.Fire("CHANGED")
end
G.LearnServices = learn
G.On("PLAYER_ENTERING_WORLD", function() G.After(4.5, learn) end)
for _, e in ipairs({ "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_GUILD_UPDATE" }) do
	local waiting
	G.On(e, function() if not waiting then waiting = true G.After(2, function() waiting = false learn() end) end end)
end

G.Listen("READY", function() -- Reste aus älteren Versionen
	local c = G.char
	c.tips.Food, c.tips.Lock = c.tips.Food or c.tips[9000003], c.tips.Lock or c.tips[9000002]
	c.hide, c.gather, c.fit = nil, nil, nil
	for _, e in ipairs(G.SERVICES) do -- abgeschaltete Bereiche: jetzt am Schalter in der Werkstatt
		if e.slot ~= "Cool" and c.noOffer[e.slot] then c.off[e.fee or e.spell] = true end
	end
	for k in pairs(c.noOffer) do if k ~= "Cool" then c.noOffer[k] = nil end end
	for s in pairs(c.known) do if not G.bySpell[s] then c.known[s] = nil end end
	for i = #c.cart, 1, -1 do if not G.bySpell[c.cart[i].s] then table.remove(c.cart, i) end end
	for _, l in pairs(c.carts or {}) do for i = #l, 1, -1 do if not G.bySpell[l[i].s] then table.remove(l, i) end end end
	if c.order then for _, l in ipairs(c.order.lines or {}) do if not G.bySpell[l.s] then c.order = nil break end end end
end)
