-- Nach einem Handel: Fehlt dem anderen mein Buff, erscheint ein kleines Fenster mit einem Knopf.
-- Nach einem fertigen Auftrag bei beiden: derselbe Knopf sagt auch Danke (sichtbares Flüstern) und bufft, wenn es geht.
-- Von selbst zaubern darf kein Addon, deshalb ist es ein Klick auf einen geschützten Knopf (SecureActionButton).
local _, G = ...
local L, C = G.L, G.C
-- Intelligenz und Willenskraft helfen auch Kriegern und Schurken (Waffenfertigkeit, Lebensregeneration), deshalb gibt es keine Ausnahmen.
-- { Zauber, Gruppenversion, ranks = { { Zauber, Lernstufe }, ... } }
local MIGHT = { 19740, 25782, ranks = { { 19740, 4 }, { 19834, 12 }, { 19835, 22 }, { 19836, 32 }, { 19837, 42 }, { 19838, 52 }, { 25291, 60 } } }
local WISDOM = { 19742, 25894, ranks = { { 19742, 14 }, { 19850, 24 }, { 19852, 34 }, { 19853, 44 }, { 19854, 54 }, { 25290, 60 } } }
local KINGS = { 20217, 25898, ranks = { { 20217, 20 } } }
local BUFF = { -- in dieser Reihenfolge: der erste, der fehlt, wird angeboten
	MAGE = { { 1459, 23028, ranks = { { 1459, 1 }, { 1460, 14 }, { 1461, 28 }, { 10156, 42 }, { 10157, 56 } } } },
	PRIEST = { { 1243, 21562, ranks = { { 1243, 1 }, { 1244, 12 }, { 1245, 24 }, { 2791, 36 }, { 10937, 48 }, { 10938, 60 } } },
		{ 14752, 27681, ranks = { { 14752, 30 }, { 14818, 40 }, { 14819, 50 }, { 27841, 60 } } }, { 976, 27683, ranks = { { 976, 30 }, { 10957, 42 }, { 10958, 56 } } } },
	DRUID = { { 1126, 21849, ranks = { { 1126, 1 }, { 5232, 10 }, { 6756, 20 }, { 5234, 30 }, { 8907, 40 }, { 9884, 50 }, { 9885, 60 } } },
		{ 467, ranks = { { 467, 6 }, { 782, 14 }, { 1075, 24 }, { 8914, 34 }, { 9756, 44 }, { 9910, 54 } } } },
}
-- Paladin: je nach Klasse des anderen. Pro Paladin hält nur EIN Segen, deshalb nie den eigenen überschreiben.
local BLESS = { WARRIOR = { MIGHT, KINGS }, ROGUE = { MIGHT, KINGS }, MAGE = { WISDOM, KINGS }, PRIEST = { WISDOM, KINGS }, WARLOCK = { WISDOM, KINGS },
	HUNTER = { WISDOM, KINGS, MIGHT }, DRUID = { KINGS, WISDOM, MIGHT }, SHAMAN = { KINGS, WISDOM, MIGHT }, PALADIN = { KINGS, WISDOM, MIGHT } }
local function name(id) local ok, n = pcall(C_Spell.GetSpellName, id) return ok and G.Str(n) or nil end
-- Nur mit dem Namen nimmt WoW immer den höchsten Rang. Den verträgt aber nur, wer höchstens 10 Stufen unter der Lernstufe liegt.
-- -> Zauberspruch für ein Makro ("Segen der Weisheit(Rang 3)") oder nil (nicht gelernt oder alle Ränge zu hoch)
local function castable(set, unit)
	local fn = IsPlayerSpell or C_SpellBook and C_SpellBook.IsSpellKnown
	local top = 0
	for i, r in ipairs(set.ranks) do local ok, v = pcall(fn, r[1]) if ok and G.Plain(v) == true then top = i end end
	if top == 0 then return nil end
	local ok, level = pcall(UnitLevel, unit)
	level = ok and G.Num(level) or 0
	if level <= 0 then level = 60 end
	for i = top, 1, -1 do
		if set.ranks[i][2] - 10 <= level then
			local n = name(set.ranks[i][1]) or name(set[1])
			if i == top or not n then return n end
			local okS, text = pcall(C_Spell.GetSpellSubtext, set.ranks[i][1])
			text = okS and G.Str(text) or nil
			return n .. "(" .. (text and text ~= "" and text or (RANK or "Rank") .. " " .. i) .. ")"
		end
	end
end
local function preload() -- Rangtexte lädt der Client erst auf Anfrage
	local _, class = UnitClass("player")
	for _, set in ipairs(BUFF[G.Str(class)] or { MIGHT, WISDOM, KINGS }) do
		for _, r in ipairs(set.ranks) do pcall(C_Spell.GetSpellSubtext, r[1]) if C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, r[1]) end end
	end
end
-- Aura mit diesem Namen auf dem Spieler? -> Aura, false oder nil (nicht lesbar)
local function aura(unit, set)
	local fn = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
	if not fn then return nil end
	for _, id in ipairs(set) do
		local n = name(id)
		if n then
			local ok, a = pcall(fn, unit, n, "HELPFUL")
			if not ok then return nil end
			if a then return a end
		end
	end
	return false
end
-- Den ersten nützlichen Buff suchen, der noch fehlt. skip = gerade gezauberte (die Anzeige hinkt kurz nach)
local function pick(unit, skip)
	local _, class = UnitClass("player")
	local _, theirs = UnitClass(unit)
	class, theirs = G.Str(class), G.Str(theirs)
	local list = BUFF[class]
	if class == "PALADIN" then
		list = BLESS[theirs] or BLESS.PALADIN
		if skip and next(skip) then return nil end
		for _, set in ipairs(list) do
			local a = aura(unit, set)
			if a and G.Str(a.sourceUnit) and UnitIsUnit(a.sourceUnit, "player") then return nil end -- mein Segen ist schon drauf
		end
	end
	for _, set in ipairs(list or {}) do
		if not (skip and skip[set[1]]) then
			local cast = castable(set, unit)
			if cast and not aura(unit, set) then return { set[1], cast = cast } end
		end
	end
end
local full = G.UnitFull
local function tokenFor(who) -- Gruppe zuerst, dann das Ziel
	for i = 1, 4 do if UnitExists("party" .. i) and G.SameName(full("party" .. i), who) then return "party" .. i end end
	if UnitExists("target") and G.SameName(full("target"), who) then return "target" end
end

local box
local waiting -- fertiger Auftrag, dessen Fenster der Kampf verhindert oder geschlossen hat
local function hide() if box and not InCombatLockdown() then box:Hide() end end
local build = function()
	box = CreateFrame("Frame", "MurlocalBuff", UIParent)
	box:SetSize(344, 64)
	box:SetFrameStrata("TOOLTIP")
	box:SetPoint("TOP", UIParent, "TOP", 0, -110)
	box:Hide()
	local edge = G.Fill(box, C.mint, "card")
	edge:SetAllPoints(box)
	local bg = G.Fill(box, C.screen, "card", "BORDER")
	bg:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -2)
	bg:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 2)
	box.a = G.Text(box, 14, C.text, "LEFT", 180)
	box.a:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -13)
	box.b = G.Text(box, 12, C.muted, "LEFT", 180)
	box.b:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -35)
	local look = G.Button(box, 104, 36, "main", 12)
	box.look = look
	look:SetPoint("RIGHT", box, "RIGHT", -38, 0)
	look:EnableMouse(false)
	box.star = {}
	function box.paint(n) for i, s in ipairs(box.star) do s.i:Tint(i <= n and C.mint or C.line) end end
	for i = 1, 5 do
		local s = CreateFrame("Button", nil, box)
		s:SetSize(32, 32)
		s:SetPoint("TOPLEFT", box, "TOPLEFT", 9 + (i - 1) * 34, -56)
		s.i = G.Glyph(s, "star", 26, C.line)
		s.i:SetPoint("CENTER", s, "CENTER", 0, 0)
		s:SetScript("OnEnter", function() box.paint(i) end)
		s:SetScript("OnLeave", function() box.paint(box.stars or 0) end)
		s:SetScript("OnClick", function() -- ein Klick genügt
			box.stars = i
			box.paint(i)
			box.b:SetText(L.RATE_N:format(i))
			box.keep(20)
			local o = box.order
			if not o then return end
			-- Bewertung und Danke gehen direkt mit diesem Klick raus: Chat schickt das Addon nie von allein
			G.Rate(o, i)
			G.SendThanks(o, i)
			box.order = nil
			if box.next then box.look:Set(L.BUFF_DO) else G.After(1.5, function() if not box.order then hide() end end) end
		end)
		box.star[i] = s
	end
	local cast = CreateFrame("Button", "MurlocalBuffCast", box, "SecureActionButtonTemplate")
	cast:SetAllPoints(look)
	cast:RegisterForClicks("AnyUp", "AnyDown")
	cast:SetAttribute("useOnKeyDown", false) -- zaubert beim Loslassen
	cast:HookScript("OnClick", function(_, _, down)
		if down then return end
		local o, stars = box.order, box.stars
		if o then G.Rate(o, stars) G.SendThanks(o, stars) end -- ohne andere Wahl fünf Sterne
		box.order = nil
		local n = box.next
		box.next = nil
		G.After(0.6, hide)
		if n then -- fehlt noch ein weiterer Buff, kommt das Fenster gleich noch einmal
			n.done[n.set[1]] = true
			G.After(1.8, function() box.again(n) end)
		end
	end)
	box.cast = cast
	local x = G.Button(box, 22, 22, "plain")
	x:SetPoint("RIGHT", box, "RIGHT", -10, 0)
	local cross = G.Glyph(x, "close", 10)
	cross:SetPoint("CENTER", x, "CENTER", 0, 0)
	x:Click(hide)
end
local partner, shown, last = nil, 0, nil
-- p = { who, first, set, done } aus dem Handel, order = fertiger Auftrag oder nil
local function offer(p, order)
	if order and G.char.noThanks then order = nil end
	if InCombatLockdown() then waiting = order and { o = order, t = GetTime() } or waiting return end
	local who = order and order.who or p and p.who
	if not who then return end
	local unit, set, spell = tokenFor(who), nil, nil
	if not G.char.noBuff then
		if unit then set = pick(unit, p and p.done) elseif p then set = p.set end
		spell = set and name(set[1])
	end
	if not spell and not order then return end
	if not box then build() end
	box.order, box.stars = order, order and 5 or nil -- voreingestellt: volle Punktzahl. Wer weniger geben will, klickt weniger an.
	local stars = order ~= nil -- in Gilde und Freundesliste nur als netter Gruß, in den Schnitt zählt es dort nicht
	local tip = order and order.role == "seller" and G.TipOf(order) or 0
	box:SetHeight(stars and 98 or 64)
	for _, s in ipairs(box.star) do s:SetShown(stars) end
	box.paint(box.stars or 0)
	box.next = unit and set and { who = who, set = set, done = p and p.done or {} } or nil
	if spell and unit then
		box.cast:SetAttribute("type", "macro")
		box.cast:SetAttribute("macrotext", "/cast [@" .. unit .. "] " .. set.cast)
	elseif spell then -- nicht in der Gruppe: kurz anvisieren, zaubern, altes Ziel zurück
		box.cast:SetAttribute("type", "macro")
		box.cast:SetAttribute("macrotext", "/targetexact " .. p.first .. "\n/cast " .. set.cast .. "\n/targetlasttarget")
	else box.cast:SetAttribute("type", nil) end -- nur Danke
	box.a:SetText(who)
	box.b:SetText(tip > 0 and L.TIP_GOT:format(G.MoneyExact(tip)) or spell and L.BUFF_MISSING:format(spell) or stars and L.RATE_ASK or L.ORDER_FINISHED)
	box.look:Set(spell and order and L.BUFF_THANKS or spell and L.BUFF_DO or L.THANKS_DO)
	box:Show()
	box.keep(order and 60 or 20)
end
build = (function(old) return function() old() box.again = offer function box.keep(sec) shown = shown + 1 local id = shown G.After(sec, function() if shown == id then hide() end end) end end end)(build)
G.On("TRADE_SHOW", function()
	local who, first = full("NPC")
	partner = who and { who = who, first = first, set = pick("NPC"), done = {} } or nil
	preload()
end)
G.Listen("TRADED", function(t)
	local p, o = partner, G.char.order
	partner = nil
	if o and o.state == "run" and G.SameName(o.who, t.who) then -- Auftrag: das Fenster kommt erst nach dem letzten Schritt
		last = p
		G.TradeDone(t)
	elseif p then G.After(0.4, function() if G.finishedAt and GetTime() - G.finishedAt < 3 then return end offer(p) end) end
end)
G.Listen("FINISHED", function(o)
	G.finishedAt = GetTime()
	G.After(0.5, function() offer(last and G.SameName(last.who, o.who) and last or nil, o) end)
end)
G.On("PLAYER_REGEN_ENABLED", function() -- nach dem Kampf nachholen
	local w = waiting
	waiting = nil
	if w and GetTime() - w.t < 600 then G.After(1, function() offer(nil, w.o) end) end
end)
G.On("PLAYER_REGEN_DISABLED", function()
	if box and box:IsShown() and box.order then waiting = { o = box.order, t = GetTime() } end
	hide()
end) -- im Kampf dürfen geschützte Knöpfe nicht mehr verschoben werden
function G.CanBuff() local _, class = UnitClass("player") return BUFF[G.Str(class) or ""] ~= nil or G.Str(class) == "PALADIN" end
