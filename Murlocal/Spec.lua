-- Skillung erkennen und daraus ableiten, welche Verzauberungen passen. Die Gewichte stehen in Meta.lua.
-- Forever legt die drei Talentbäume als "Gruppen" im Traits-System ab; der Baum mit den meisten Punkten zählt.
local _, G = ...
local L = G.L

local NO_SLOT = { -- was eine Klasse gar nicht tragen kann
	WARRIOR = { Offhand = true }, ROGUE = { ["2H"] = true, Shield = true, Offhand = true }, HUNTER = { Shield = true, Offhand = true },
	PRIEST = { Shield = true }, MAGE = { Shield = true }, WARLOCK = { Shield = true }, DRUID = { Shield = true },
}
G.TAGS = { "agi", "str", "sta", "int", "spi", "crit", "heal", "sp", "mp5", "wdmg", "haste", "def", "fire", "frost", "shadow", "holy", "arcane", "nature", "armor", "stealth", "res", "move", "prof" }

local function class()
	local _, c = UnitClass("player")
	return G.Str(c) or "WARRIOR"
end
-- Bäume der eigenen Klasse: { { name, points }, ... } oder nil
function G.TalentTrees()
	local ok, res = pcall(function()
		local group = C_SpecializationInfo.GetActiveSpecGroup()
		local config = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
		if not config and C_ClassTalents then config = C_ClassTalents.GetActiveConfigID() end
		local tree = C_Traits.GetConfigInfo(config).treeIDs[1]
		local list, ids, out = C_Traits.GetGroupDisplayInfoByTreeID(tree), {}, {}
		table.sort(list, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
		for i, d in ipairs(list) do ids[i] = d.groupID out[i] = { id = d.groupID, name = G.Str(d.displayName) or "?", points = 0 } end
		for _, g in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
			for _, o in ipairs(out) do
				if o.id == g.traitNodeGroupID then for _, c in ipairs(g.currencyInfos or {}) do o.points = o.points + (G.Num(c.spent) or 0) end end
			end
		end
		return out
	end)
	return ok and type(res) == "table" and #res > 0 and res or nil
end
-- aktiver Baum: Nummer, Name, "auto" / "manual" / nil (nichts erkannt). 4 gibt es nur beim Druiden (Bär).
function G.Spec()
	local trees = G.TalentTrees()
	local pick = G.char and G.char.spec
	if pick then
		if pick == 4 then return 4, (trees and trees[2] and trees[2].name or "2") .. " (" .. L.BEAR .. ")", "manual" end
		return pick, trees and trees[pick] and trees[pick].name or tostring(pick), "manual"
	end
	local best
	for i, t in ipairs(trees or {}) do if t.points > 0 and (not best or t.points > trees[best].points) then best = i end end
	if best then return best, trees[best].name, "auto" end
	return nil, UnitClass("player"), nil
end
local function sets() return G.WEIGHTS[class()] or G.WEIGHTS.WARRIOR end
function G.CycleSpec() -- automatisch -> 1 -> 2 -> 3 (-> Bär) -> automatisch
	local s = G.char.spec
	G.char.spec = not s and 1 or s < #sets() and s + 1 or nil
	G.char.want = nil
	G.Fire("CHANGED")
end

-- Werte einer Verzauberung aus dem Text lesen: "+24 Healing, +8 Spell Dmg" -> { heal = 24, sp = 8 }
local WORD = { Stam = "sta", Int = "int", Spirit = "spi", Agi = "agi", Str = "str", Armor = "armor", Def = "def", Healing = "heal", ["Spell Power"] = "sp", ["Spell Dmg"] = "sp", Mp5 = "mp5",
	Haste = "haste", ["Crit Chance"] = "crit", Block = "block", Dodge = "dodge", ["Fire Dmg"] = "fire", ["Frost Dmg"] = "frost", ["Shadow Dmg"] = "shadow", ["Holy Dmg"] = "holy",
	["Arcane Dmg"] = "arcane", ["Nature Dmg"] = "nature", Stealth = "stealth" }
local function values(e)
	if e.val then return e.val end
	local v = {}
	if G.PROCS[e.spell] then v = G.PROCS[e.spell]
	else
		for n, what in e.stats:gmatch("%+(%d+)%%? ([%a%d ]+)") do
			n, what = tonumber(n), what:gsub("%s+$", "")
			if what == "All Stats" then for _, s in ipairs({ "str", "agi", "sta", "int", "spi" }) do v[s] = n end
			elseif what == "Dmg" then v.wdmg = n / (e.slot == "2H" and 3.4 or 2.5) -- Schaden pro Schlag -> DPS
			elseif WORD[what] then v[WORD[what]] = n end
		end
	end
	if e.tags.res then v.res = (tonumber(e.stats:match("%+(%d+)")) or 1) / (e.stats:find("All Res") and 1 or 5) end
	if e.tags.move then v.move = 1 end
	if e.tags.prof then v.prof = 1 end
	e.val = v
	return v
end
G.Values = values

-- So viel eines Werts steckt typisch in einer Verzauberung. Damit lassen sich 1 % Crit und 1 Punkt Heilung vergleichen.
local SIZE = { heal = 2.6, sp = 1.8, fire = 2, frost = 2, shadow = 2, holy = 2, arcane = 2, nature = 2, mp5 = 0.45, crit = 0.1, scrit = 0.1, dodge = 0.1, block = 0.2, haste = 0.1, wdmg = 0.2, armor = 7 }
local PARENT = { dodge = "def", block = "def", scrit = "crit" } -- laufen im Menü unter "Verteidigung"
local cache = {}
local function profile() -- { w = Gewichte, on = zählt } für die aktuelle Skillung, je Bild nur einmal gerechnet
	local key = GetTime() .. class() .. tostring(G.char.spec)
	if cache.key == key then return cache end
	local i, set = G.Spec(), sets()
	local w = {}
	if set[i or 0] then for k, v in pairs(set[i]) do w[k] = v end
	else -- keine Skillung: das Beste aus allen Bäumen
		for _, t in ipairs(set) do for k, v in pairs(t) do w[k] = math.max(w[k] or 0, v) end end
	end
	if w.heal or w.sp and not w.str then w.scrit = w.crit end -- Zaubercrit nützt nur Zauberern und Heilern
	w.armor, w.res = w.armor or 0.005, w.res or 0.05 -- besser als ein leerer Umhang
	-- Zaubermacht heilt auch: für Heiler zählt sie wie Heilkraft, ohne im Menü aufzutauchen
	local top, on = 0, {}
	for k, v in pairs(w) do top = math.max(top, v * (SIZE[k] or 1)) end
	for k, v in pairs(w) do if v * (SIZE[k] or 1) >= 0.15 * top then on[PARENT[k] or k] = true end end
	if w.heal and not w.sp then w.sp = w.heal end
	cache.key, cache.w, cache.on, cache.top, cache.best = key, w, on, top, nil
	return cache
end
-- Zählt dieser Wert für mich? Eigene Auswahl geht vor. Lauftempo ist immer an, bis man es abschaltet.
function G.Wants(tag)
	local own = G.char.want and G.char.want[tag]
	if own ~= nil then return own end
	return tag == "move" or profile().on[tag] == true
end
function G.ToggleWant(tag)
	local now = G.Wants(tag)
	G.char.want = G.char.want or {}
	G.char.want[tag] = not now
	cache.key = nil
	G.Fire("CHANGED")
end
function G.SlotAllowed(slot) local n = NO_SLOT[class()] return not (n and n[slot]) end
-- Punktzahl: Summe aus Wert mal Gewicht. Abgewählte Werte zählen nicht, selbst dazugewählte ein wenig.
function G.Score(e)
	local p, own, s = profile(), G.char.want or {}, 0
	for k, n in pairs(values(e)) do
		local want = own[PARENT[k] or k]
		local w = p.w[k] or 0
		if k == "sp" and values(e).heal and p.w.heal then w = 0 end -- "+24 Heilung, +8 Zauberschaden": Heiler zählen nur die Heilung
		if want == false then w = 0 elseif want == true and w == 0 then w = 0.3 * p.top / (SIZE[k] or 1) end
		s = s + n * w
	end
	return s
end
-- noch nicht zu bekommen? Eigenes Wissen oder zwei Handwerker, die es können, heben die Sperre auf.
function G.IsHidden(e)
	if not G.HIDDEN[e.spell] or G.char.known[e.spell] then return false end
	local seen, n = G.db.unlocked and G.db.unlocked[e.spell], 0
	for _ in pairs(seen or {}) do n = n + 1 end
	return n < 2
end
function G.SlotMatches(e, slot) return e.slot == slot or (slot == "2H" and e.slot == "Weapon") end -- Zweihänder nehmen auch normale Waffenverzauberungen
-- die drei stärksten je Slot, damit nie ein Slot leer bleibt
local function best(slot)
	local p = profile()
	p.best = p.best or {}
	if not p.best[slot] then
		local t, set = {}, {}
		for _, e in ipairs(G.byIndex) do if e.slot == slot and not G.IsHidden(e) and G.Score(e) > 0 then t[#t + 1] = e end end
		table.sort(t, function(a, b) local x, y = G.Score(a), G.Score(b) if x ~= y then return x > y end return a.index < b.index end)
		for i = 1, math.min(3, #t) do set[t[i]] = true end
		p.best[slot] = set
	end
	return p.best[slot]
end
function G.Fits(e)
	if not G.SlotAllowed(e.slot) then return false end
	for k in pairs(values(e)) do if (k ~= "scrit" or profile().w.scrit) and G.Wants(PARENT[k] or k) then return true end end
	return best(e.slot)[e] == true
end

---------------------------------------------------------------------------
-- Ausrüstung: Wo fehlt eine Verzauberung?
---------------------------------------------------------------------------
local INV = { { 16, "main" }, { 17, "off" }, { 5, "Chest" }, { 15, "Cloak" }, { 9, "Bracer" }, { 10, "Gloves" }, { 8, "Boots" }, { 2, "Necklace" } }
function G.GearSlots() -- angelegte Plätze, die man verzaubern kann: { slot, n = Teile, miss = davon ohne Verzauberung }
	local out, by = {}, {}
	for _, s in ipairs(INV) do
		local ok, link = pcall(GetInventoryItemLink, "player", s[1])
		link = ok and G.Str(link) or nil
		if link then
			local ench = link:match("item:%d+:(%d*)")
			local slot = s[2]
			if slot == "main" or slot == "off" then
				local fn = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
				local r = { pcall(fn, link) }
				local loc = r[1] and G.Str(r[5]) or ""
				slot = loc == "INVTYPE_2HWEAPON" and "2H" or loc == "INVTYPE_SHIELD" and "Shield" or loc == "INVTYPE_HOLDABLE" and "Offhand"
					or loc:find("WEAPON") and "Weapon" or nil
			end
			if slot then
				if not by[slot] then by[slot] = { slot = slot, n = 0, miss = 0 } out[#out + 1] = by[slot] end
				by[slot].n = by[slot].n + 1
				if ench == "" or ench == "0" then by[slot].miss = by[slot].miss + 1 end
			end
		end
	end
	return out
end
function G.MissingSlots()
	local out = {}
	for _, x in ipairs(G.GearSlots()) do for _ = 1, x.miss do out[#out + 1] = x.slot end end
	return out
end
-- Neben der besten gibt es zwei weitere, ohne Grenze bei der Stärke:
--   "second" die stärkste, die weniger kostet als die beste    "cheap" die meiste Leistung pro Gold (kann auch die beste selbst sein)
function G.Suggestions(mode, slots)
	local out = {}
	for _, slot in ipairs(slots or G.MissingSlots()) do
		local best, bs, priced
		for _, e in ipairs(G.byIndex) do
			if G.SlotMatches(e, slot) and G.SlotAllowed(e.slot) and not G.IsHidden(e) then
				local s = G.Score(e)
				if s > 0 and (not best or s > bs) then best, bs = e, s end
			end
		end
		if best and mode then
			local top, pick, pc = G.MatsCost(best), nil, nil
			if top and top > 0 and mode == "cheap" and not G.HasBoundMats(best) then pick, pc = best, top end
			for _, e in ipairs(G.byIndex) do
				if top and top > 0 and e ~= best and G.SlotMatches(e, slot) and G.SlotAllowed(e.slot) and not G.IsHidden(e) and not G.HasBoundMats(e) then
					local c, v = G.MatsCost(e), G.Score(e)
					if c and c > 0 and c < top and v > 0 then
						local x = pick and G.Score(pick)
						if not pick or mode == "cheap" and (v / c > x / pc or v / c == x / pc and v > x) or mode == "second" and (v > x or v == x and c < pc) then pick, pc = e, c end
					end
				end
			end
			best, priced = pick or best, top ~= nil
		end
		if best then out[#out + 1] = { e = best, slot = slot, priced = priced, share = math.floor(G.Score(best) / bs * 100 + 0.5) } end
	end
	return out
end
