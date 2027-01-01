-- Grundlagen: Hilfen, gespeicherte Daten, Ereignisse. Der Anzeigename steht nur hier.
local ADDON, G = ...
G.NAME = "Murlocal"
G.VERSION = "0.12.1"
local L = G.L

-- Der Client kann Werte als "geheim" markieren; die gelten als nicht vorhanden.
function G.Plain(v)
	if type(issecretvalue) == "function" then
		local ok, secret = pcall(issecretvalue, v)
		if not ok or secret then return nil end
	end
	return v
end
local plain = G.Plain
function G.Str(v) v = plain(v) if type(v) == "string" then return v end end
function G.Num(v) v = plain(v) if type(v) == "number" then return v end end
function G.Clean(s, max)
	s = tostring(s or ""):gsub("|", ""):gsub("[%c~]", "")
	return max and s:sub(1, max) or s
end
-- Gleicher Spieler? Absender, Gruppe und Handel schreiben Namen verschieden ("Kadoe Eins", "Kadoe-Realm", "Kadoe")
function G.SameName(a, b)
	if not a or not b then return false end
	a, b = a:gsub("%-.*", ""):lower(), b:gsub("%-.*", ""):lower()
	if a == b then return true end
	local fa, fb = a:match("^%S+"), b:match("^%S+")
	return fa == fb and (a == fa or b == fb) -- nur, wenn einer der beiden keinen Nachnamen kennt
end
function G.Print(t) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff74dcae" .. G.NAME .. ":|r " .. t) end end

-- Kupfer -> "2g 50s"
function G.Money(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	if g >= 100 then s, k = 0, 0 elseif g > 0 then k = 0 end -- große Beträge kurz halten (nur Anzeige)
	local t = {}
	if g > 0 then t[#t + 1] = g .. L.G end
	if s > 0 then t[#t + 1] = s .. L.S end
	if k > 0 or #t == 0 then t[#t + 1] = c == 0 and "0" .. L.G or k .. L.C end
	return table.concat(t, " ")
end
-- Genau, für Beträge, die jemand in den Handel legt
function G.MoneyExact(c)
	c = math.floor((c or 0) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	local t = {}
	if g > 0 then t[#t + 1] = g .. L.G end
	if s > 0 then t[#t + 1] = s .. L.S end
	if k > 0 then t[#t + 1] = k .. L.C end
	return #t > 0 and table.concat(t, " ") or "0" .. L.G
end
-- "2g 50s", "80s", "1g20s30k" -> Kupfer; nil, wenn unlesbar. Eine nackte Zahl gilt als Gold.
function G.ParseMoney(t)
	t = tostring(t or ""):lower():gsub("%s", ""):gsub(",", ".")
	if t == "" or t == "0" then return 0 end
	local n = t:match("^(%d+%.?%d*)$")
	if n then n = tonumber(n) return n and n <= 99999 and math.floor(n * 10000 + 0.5) or nil end
	local sum, rest = 0, t
	for v, u in t:gmatch("(%d+)([gskc])") do
		sum = sum + tonumber(v) * (u == "g" and 10000 or u == "s" and 100 or 1)
	end
	rest = t:gsub("%d+[gskc]", "")
	if rest ~= "" or sum > 999990000 then return nil end
	return sum
end

-- Zahlen kurz für die Nachrichten (Basis 36)
local D36 = "0123456789abcdefghijklmnopqrstuvwxyz"
function G.B36(n)
	n = math.floor(math.max(0, n or 0))
	local s = ""
	repeat
		local r = n % 36
		s = D36:sub(r + 1, r + 1) .. s
		n = (n - r) / 36
	until n == 0
	return s
end
function G.From36(s)
	s = tostring(s or "")
	if s == "" or #s > 8 or s:find("[^%w]") then return nil end
	return tonumber(s, 36)
end

---------------------------------------------------------------------------
-- Rezepte
---------------------------------------------------------------------------
G.SLOTS = { "Weapon", "2H", "Shield", "Offhand", "Chest", "Cloak", "Bracer", "Gloves", "Boots", "Necklace" }
G.byIndex, G.bySpell = {}, {}
for i, r in ipairs(G.RECIPES) do
	local e = { index = i, spell = r[1], slot = r[2], skill = r[3], en = r[4], stats = r[5], tags = {}, mats = {} }
	for t in r[6]:gmatch("%S+") do e.tags[t] = true end
	for m = 1, #r[7], 2 do e.mats[#e.mats + 1] = { id = r[7][m], n = r[7][m + 1] } end
	G.byIndex[i], G.bySpell[e.spell] = e, e
end
-- Name in der Sprache des Spiels, sonst der englische aus der Liste
function G.FullName(e)
	if e.name then return e.name end
	if e.tool then local n = G.ItemName(e.out) if n:sub(1, 1) ~= "#" then e.name = n return n end end -- der Name des Ergebnisses, wie im Spiel
	if e.item then -- Wasser und Brot: der Name des Gegenstands, wie ihn auch der Magier sieht; immer 20 Stück
		local n = G.ItemName(e.item)
		if n:sub(1, 1) == "#" then return e.en end
		e.name = n .. " (20)"
		return e.name
	end
	if e.box then return G.L.SVC_BOX:format(e.box) end
	if e.key then return G.L[e.key] end
	local n
	if C_Spell and C_Spell.GetSpellName then
		local ok, v = pcall(C_Spell.GetSpellName, e.nameSpell or e.spell)
		n = ok and G.Str(v) or nil
	end
	if n and n ~= "" then e.name = n return n end
	return e.en
end
-- Ohne "Waffe - " davor, für die Liste nach Slots
function G.ShortName(e)
	local n = G.FullName(e)
	return n:match("^.- %- (.+)$") or n:match("^.-: (.+)$") or n
end
function G.ItemName(id)
	local ok, n
	if C_Item and C_Item.GetItemNameByID then ok, n = pcall(C_Item.GetItemNameByID, id) end
	n = ok and G.Str(n) or nil
	if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
	return n or ("#" .. id)
end
function G.ItemCount(id)
	local fn = C_Item and C_Item.GetItemCount or GetItemCount
	local ok, n = pcall(fn, id)
	return ok and G.Num(n) or 0
end
-- true: beim Aufheben gebunden, false: handelbar, nil: noch nicht geladen
local bound = {}
function G.IsBound(id)
	if bound[id] ~= nil then return bound[id] end
	local fn = C_Item and C_Item.GetItemInfo or GetItemInfo
	if type(fn) ~= "function" then return nil end
	local r = { pcall(fn, id) }
	if not r[1] or not G.Str(r[2]) then return nil end
	bound[id] = G.Num(r[15]) == 1
	return bound[id]
end
function G.HasBoundMats(e)
	for _, m in ipairs(e.mats) do if G.IsBound(m.id) then return true end end
	return false
end
function G.HasMats(e, qty)
	for _, m in ipairs(e.mats) do if G.ItemCount(m.id) < m.n * (qty or 1) then return false end end
	return true
end

---------------------------------------------------------------------------
-- Ort
---------------------------------------------------------------------------
local CITY = { Alliance = { [1453] = true, [1455] = true, [1457] = true }, Horde = { [1454] = true, [1456] = true, [1458] = true } }
function G.City()
	local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
	id = ok and G.Num(id) or nil
	local mine = CITY[UnitFactionGroup("player") or ""]
	if not id or not mine or not mine[id] then return nil end
	local ok2, info = pcall(C_Map.GetMapInfo, id)
	return id, ok2 and type(info) == "table" and G.Str(info.name) or "?"
end

---------------------------------------------------------------------------
-- Ereignisse und Meldungen im Addon
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local handlers, listeners = {}, {}
G.errors = {}
local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		err = tostring(err)
		if #G.errors < 20 and not G.errors[err] then
			G.errors[err] = true
			G.errors[#G.errors + 1] = err
			G.Print("|cffff6060" .. err .. "|r")
		end
	end
	return ok
end
G.Safe = safe
function G.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		pcall(ev.RegisterEvent, ev, event)
	end
	table.insert(handlers[event], fn)
end
ev:SetScript("OnEvent", function(_, event, ...)
	for _, fn in ipairs(handlers[event] or {}) do safe(fn, ...) end
end)
function G.Listen(name, fn) listeners[name] = listeners[name] or {} table.insert(listeners[name], fn) end
-- Murloc-Ruf aus dem Spiel selbst, es liegt keine Datei bei. Klangsatz 416, sonst dieselbe Aufnahme über ihre Dateinummer.
function G.Mrgl()
	if G.db and G.db.noSound then return end
	local ok, will = pcall(PlaySound, 416, "SFX")
	if (not ok or not G.Plain(will)) and PlaySoundFile then pcall(PlaySoundFile, 556000, "SFX") end
end
function G.Fire(name, ...) for _, fn in ipairs(listeners[name] or {}) do safe(fn, ...) end end
function G.After(sec, fn) C_Timer.After(sec, function() safe(fn) end) end

---------------------------------------------------------------------------
-- Gespeicherte Daten
---------------------------------------------------------------------------
G.On("ADDON_LOADED", function(name)
	if name ~= ADDON then return end
	-- Umzug von Gnomazon (so hieß das Addon bis 0.4.4): Liegt der alte Ordner noch da, sind seine Daten schon geladen
	local function copy(t) local n = {} for k, v in pairs(t) do n[k] = type(v) == "table" and copy(v) or v end return n end
	local moved = false
	if type(MurlocalDB) ~= "table" and type(GnomazonDB) == "table" then MurlocalDB, moved = copy(GnomazonDB), true end
	if type(MurlocalCharDB) ~= "table" and type(GnomazonCharDB) == "table" then MurlocalCharDB, moved = copy(GnomazonCharDB), true end
	if moved then G.After(4, function() G.Print(G.L.MOVED) end) end
	MurlocalDB = type(MurlocalDB) == "table" and MurlocalDB or {}
	MurlocalCharDB = type(MurlocalCharDB) == "table" and MurlocalCharDB or {}
	local db, ch = MurlocalDB, MurlocalCharDB
	db.prices = db.prices or {}      -- Gegenstand -> { p = Kupfer, t = Zeit, n = Stück }
	db.crafters = db.crafters or {}  -- Name -> zuletzt gesehen
	db.blocked = db.blocked or {}
	ch.cart = ch.cart or {}          -- { { s = Zauber, q = Menge, f = Vollpreis } }
	ch.tips = ch.tips or {}
	ch.off = ch.off or {}
	ch.known = ch.known or {}
	ch.stats = ch.stats or { orders = 0, extra = 0, stars = 0, votes = 0, customers = {} }
	ch.noOffer = ch.noOffer or {}
	if ch.acceptSet ~= 2 then ch.acceptSet, ch.noAccept = 2, nil end -- die Einladung des selbst gewählten Anbieters: von Anfang an an, abschaltbar
	if ch.active == nil then ch.active = false end
	for i = #ch.cart, 1, -1 do if not G.bySpell[ch.cart[i].s] then table.remove(ch.cart, i) end end
	-- alte Preise und lange nicht gesehene Handwerker aufräumen
	for id, p in pairs(db.prices) do if time() - (p.t or 0) > 14 * 86400 then db.prices[id] = nil end end
	for n, c in pairs(db.crafters) do if time() - (c.t or 0) > 30 * 86400 then db.crafters[n] = nil end end
	if not db.v5 then db.v5 = true if db.theme == "SHOP" then db.theme = nil end if db.size == "wuber" then db.size = nil end end -- Lagune ist der neue Standard
	G.db, G.char = db, ch
	G.UseLang(G.db.lang) G.Fire("READY")
end)

-- Online-Sprache beim Einloggen abfragen, das Spiel meldet sich mit einem Ereignis
if C_AccountServices and C_AccountServices.RequestPreferredPlaySettings then
	pcall(function() G.On("PREFERRED_PLAY_SETTINGS_UPDATED", function() G.ReadOnline() G.Fire("CHANGED") end) end)
	G.On("PLAYER_ENTERING_WORLD", function() G.After(3, function() pcall(C_AccountServices.RequestPreferredPlaySettings) G.ReadOnline() end) end)
end
