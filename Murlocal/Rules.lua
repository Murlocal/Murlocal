-- Preisregeln: Lehrer-Verzauberungen, Preis mit eigenen Mats (höchstens 30 % neben dem Marktpreis), Höchstpreise fürs Reisen,
-- Aufteilen der Bestellung ("Help another guy").
local _, G = ...
local L = G.L
-- Beim Lehrer zu kaufen (kein Rezept nötig), aus den Spieltabellen 1.60.1. Sie laufen zum Standardpreis und stehen in keiner Preisliste.
for _, id in ipairs({ 7418, 7420, 7426, 7428, 7454, 7457, 7745, 7748, 7779, 7788, 7857, 7861, 13378, 13421, 13485, 13501, 13503, 13529, 13538, 13607, 13622, 13626, 13631, 13635, 13637, 13640, 13642, 13644, 13648, 13657, 13659, 13661, 13663, 13693, 13695, 13700, 13746, 13794, 13815, 13822, 13836, 13858, 13887, 13890, 13905, 13917, 13935, 13937, 13939, 13941, 13943, 13948, }) do if G.bySpell[id] then G.bySpell[id].trainer = true end end

---------------------------------------------------------------------------
-- Seltenheitsgebühr: 1 % vom Auktionspreis der Formel, auf 50 Silber gerundet, unter 50 Gold nichts.
-- Braucht das Rezept die runenverzierte Arkanitrute, sind es mindestens 1 Gold. Der höhere Wert zählt.
---------------------------------------------------------------------------
local FORMULA = { -- Verzauberung = Formel, aus den Spieltabellen 1.60.1
	[7443]=6342, [7766]=6344, [7771]=6345, [7776]=6346, [7782]=6347, [7786]=6348, [7793]=6349, [7859]=6375, [7863]=6376, [7867]=6377, [13380]=11038, [13419]=11039, [13464]=11081, [13522]=11098, [13536]=11101, [13612]=11150, [13617]=11151, [13620]=11152, [13646]=11163, [13653]=11164, [13655]=11165, [13687]=11167, [13689]=11168, [13698]=11166, [13817]=11202, [13841]=11203, [13846]=11204, [13868]=11205, [13882]=11206, [13898]=11207, [13915]=11208, [13931]=11223, [13933]=11224, [13945]=11225, [13947]=11226, [20008]=16214, [20009]=16218, [20010]=16246, [20011]=16251, [20012]=16219, [20013]=16244, [20014]=16216, [20015]=16224, [20016]=16222, [20017]=16217, [20020]=16215, [20023]=16245, [20024]=16220, [20025]=16253, [20026]=16221, [20028]=16242, [20029]=16223, [20030]=16247, [20031]=16250, [20032]=16254, [20033]=16248, [20034]=16252, [20035]=16255, [20036]=16249, [21931]=17725, [22749]=18259, [22750]=18260, [23799]=19444, [23800]=19445, [23801]=19446, [23802]=19447, [23803]=19448, [23804]=19449, [25072]=20726, [25073]=20727, [25074]=20728, [25078]=20729, [25079]=20730, [25080]=20731, [25081]=20732, [25082]=20733, [25083]=20734, [25084]=20735, [25086]=20736, [27837]=22392, [1213622]=249536, [1213626]=249534, [1219577]=274391, [1219578]=274392, [1219579]=274393, [1219580]=274394, [1219581]=274395, [1219587]=274399, [1220623]=274400, [1220624]=274401, [1248458]=249474, [1248459]=249475, [1248460]=249486, [1248497]=249488, [1248498]=249489, [1248500]=249514, [1248510]=249511, [1248511]=249513, [1248528]=249516, [1248599]=249524, [1248607]=249525, [1248636]=249526, [1248640]=274398, [1248645]=249535, [1248661]=249538, [1248665]=249539, [1248668]=249523, [1248757]=249479, [1248760]=249480, [1248805]=249481, [1249019]=249496, [1249057]=249502, [1249058]=249503, [1249059]=249504, [1249060]=249505, [1249071]=249510, [1294054]=274424, [1328948]=289560,
}
local ROD, ROD_FEE, ROD_CAP = 16207, 10000, 50000
G.FORMULA = FORMULA
function G.NeedsRod(e) -- aus dem Berufsfenster gelesen; solange unbekannt, gilt es ab Fertigkeit 285
	if e.svc or e.trainer then return false end
	local v = G.db.rod and G.db.rod[e.spell]
	if v == nil then return e.skill >= 285 end
	return v
end
local function readRods()
	local fn = C_TradeSkillUI and C_TradeSkillUI.GetRecipeRequirements
	local rod = G.ItemName(ROD)
	if not fn or rod:sub(1, 1) == "#" then return end
	G.db.rod = G.db.rod or {}
	for _, e in ipairs(G.byIndex) do
		if not e.svc and not e.trainer and G.char.known[e.spell] then
			local ok, list = pcall(fn, e.spell)
			if ok and type(list) == "table" and #list > 0 then
				local yes = false
				for _, r in ipairs(list) do if type(r) == "table" and G.Str(r.name) == rod then yes = true end end
				G.db.rod[e.spell] = yes
			end
		end
	end
end
local reading = false
G.On("TRADE_SKILL_SHOW", function()
	G.ItemName(ROD) -- Namen schon einmal laden lassen
	if reading then return end
	reading = true
	G.After(2, function() reading = false G.Safe(readRods) end)
end)
function G.RareFee(e) -- Gebühr, und ob der Formelpreis bekannt ist
	local rod = G.NeedsRod(e) and ROD_FEE or 0
	local id = FORMULA[e.spell]
	local p = id and G.Price(id) or nil
	if not p then return rod, id == nil end
	return math.max(rod, p >= 500000 and math.floor(p * 0.01 / 5000 + 0.5) * 5000 or 0), true
end
local function mine(e) return not e.svc and not e.trainer and G.char.known[e.spell] end
function G.FillRare(quiet) -- trägt nur dort ein, wo nichts von Hand steht
	G.char.rare = G.char.rare or {}
	local n, open, zero = 0, 0, 0
	for _, e in ipairs(G.byIndex) do
		local s = e.spell
		if mine(e) and (G.char.tips[s] == nil or G.char.tips[s] == G.char.rare[s]) then
			local fee, known = G.RareFee(e)
			G.char.tips[s], G.char.rare[s] = fee, fee
			n = n + 1
			if not known then open = open + 1 elseif fee == 0 then zero = zero + 1 end
		end
	end
	if not quiet then G.Print(n == 0 and L.RARE_NONE or L.RARE_DONE:format(n) .. (zero > 0 and " " .. L.RARE_ZERO:format(zero) or "") .. (open > 0 and " " .. L.RARE_OPEN:format(open) or "")) end
	G.Fire("CHANGED")
end
function G.WorkIds() -- was die Werkstatt prüfen muss: eigene Materialien, dazu die Formeln (die reichen einmal am Tag)
	local ids, all, seen = {}, {}, {}
	for _, e in ipairs(G.byIndex) do
		if not e.svc and G.char.known[e.spell] then
			for _, m in ipairs(e.mats) do
				if not seen[m.id] and not G.IsBound(m.id) then
					seen[m.id] = true
					all[#all + 1] = m.id
					if (G.Age(m.id) or 1e9) > G.FRESH then ids[#ids + 1] = m.id end
				end
			end
		end
	end
	if #ids == 0 then ids = all end -- alles frisch: auf Wunsch trotzdem noch einmal
	for _, e in ipairs(G.byIndex) do
		local id = mine(e) and FORMULA[e.spell]
		if id and not seen[id] then seen[id] = true if (G.Age(id) or 1e9) > 86400 then ids[#ids + 1] = id end end
	end
	return ids
end
G.Listen("SCAN", function(done) if done and G.char.rare then G.FillRare(true) end end) -- neue Formelpreise: selbst eingetragene Gebühren mitziehen

---------------------------------------------------------------------------
-- Preis mit den Mats des Verzauberers
---------------------------------------------------------------------------
G.SPREAD = 0.30
G.LIMIT = 0.50 -- so weit darüber darf ein Kunde noch kaufen, ab 30 % mit Warnung
local usual = {}
local function usualFee(e, own, mats) -- übliche Gebühr: Mitte aller bekannten Anbieter, bei unter drei die eigene, gedeckelt
	local u = usual[e]
	if not u or GetTime() - u.t > 60 then
		local t = {}
		for _, c in pairs(G.db.crafters) do
			if c.r and c.r ~= "" and G.PackHas(c.r, e) then local p = G.FeeOf(c, e) if p and p > 0 then t[#t + 1] = p end end
		end
		table.sort(t)
		u = { t = GetTime(), v = #t >= 3 and t[math.ceil(#t / 2)] or nil }
		usual[e] = u
	end
	return u.v or math.min(own, math.max(G.NeedsRod(e) and ROD_CAP or 5000, mats * 0.3))
end
local function silver(v) return math.floor(v / 100 + 0.5) * 100 end
function G.FairFull(e, own) -- mindestens, im Schnitt, höchstens; nil = Matspreise unbekannt oder Mats seelengebunden
	if e.svc or G.HasBoundMats(e) then return nil end
	local m = G.MatsCost(e)
	if not m or m == 0 then return nil end
	local mid = m + usualFee(e, own or G.Tip(e.spell), m)
	return silver(mid * (1 - G.SPREAD)), silver(mid), silver(mid * (1 + G.SPREAD))
end
function G.HasFull(e) return not e.svc and not e.trainer and not G.HasBoundMats(e) end
function G.FullState(e) -- eigener Preis, passt er? nil = kein eigener Preis, dann rechnet der Kunde selbst: Marktpreis plus Gebühr
	if not G.HasFull(e) then return nil, true end
	local p = G.char.full[e.spell]
	if not p then return G.MarkedUp(e), true end
	local low, _, high = G.FairFull(e)
	return p, not low or p >= low and p <= high
end
function G.MarkedUp(e) -- Aufschlag der Werkstatt, glatt nach unten: ab 1 Gold auf 10 Silber, darunter auf Silber
	local m = G.char.markup
	if not m or m <= 0 then return nil end
	local _, mid = G.FairFull(e)
	if not mid then return nil end
	local v = mid * (1 + math.min(G.SPREAD, m)) + 0.5
	local step = v >= 10000 and 1000 or 100
	return math.floor(v / step) * step
end
function G.FullPrice(spell, who, grace, card) -- nil = automatisch, false = liegt daneben und wird nicht gezeigt
	local e = G.bySpell[spell]
	local p, ok = G.FullState(e)
	if not p then return nil end
	if not ok then return false end
	return math.max(0, p - (G.Tip(spell) - (G.PriceFor(spell, who, grace, card)))) -- Aktionen gelten auch hier, aber nur auf die Gebühr
end
function G.FullOk(e, price, tip, cheap) -- Gegenprobe beim Kunden mit seinen eigenen Marktpreisen
	local low, mid, high = G.FairFull(e, tip)
	if not low then return true end
	-- zweiter Wert: so viel Prozent über dem Marktpreis, wenn es mehr als 30 sind
	return price <= mid * (1 + G.LIMIT) and (cheap or price >= low), price > high and math.floor((price / mid - 1) * 100 + 0.5) or nil
end
function G.SetFull(spell, v)
	G.char.full[spell] = v and v > 0 and v or nil
	local e = G.bySpell[spell]
	local p, ok = G.FullState(e)
	if p and not ok then
		local low, mid, high = G.FairFull(e)
		G.Print(L.FULL_BAD:format(G.ShortName(e), G.Money(p), G.Money(low), G.Money(mid), G.Money(high)))
	end
end
local told = 0
local function check() -- die Marktpreise wandern: Bescheid geben, wenn eigene Preise dadurch herausfallen
	if not G.char.active or not G.OffersArea("ench") then return end
	local n = 0
	for spell in pairs(G.char.full) do
		if G.char.known[spell] and G.Willing(spell) then local _, ok = G.FullState(G.bySpell[spell]) if not ok then n = n + 1 end end
	end
	if n > told then G.Print(L.FULL_BAD_N:format(n)) end
	told = n
end
G.Listen("READY", function() G.char.full = G.char.full or {} G.After(40, check) end)
G.Listen("OPENED", function() G.After(2, check) end)
G.Listen("SCAN", function() G.After(2, check) end)

---------------------------------------------------------------------------
-- Help another guy: kleine Verzauberungen zuerst an Lehrlinge, große (Fertigkeit 300) an Ausgelernte
---------------------------------------------------------------------------
local function small(c) local e = G.bySpell[c.s] return not e.svc and e.skill < 300 end
function G.SmallCount() local n = 0 for _, c in ipairs(G.char.cart) do if small(c) then n = n + 1 end end return n end
function G.Basket() -- die Zeilen, für die gerade gesucht wird; zweiter Wert: ist das nur der kleine Teil?
	local cart = G.char.cart
	if not G.char.helpOut then return cart, false end
	local t = {}
	for _, c in ipairs(cart) do if small(c) then t[#t + 1] = c end end
	if #t == 0 then return cart, false end
	return t, true
end
function G.EnchLow() -- meine Verzauberkunst ist noch nicht am Ende
	if type(GetProfessions) ~= "function" then return false end
	local a, b = GetProfessions()
	for _, i in ipairs({ a or 0, b or 0 }) do
		local r = { pcall(GetProfessionInfo, i) }
		if r[1] and G.Num(r[8]) == 333 then local s = G.Num(r[4]) return s ~= nil and s > 0 and s < 300 end
	end
	return false
end
