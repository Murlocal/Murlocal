-- Designs: Jede Farbe hat einen Namen (C.card, C.text ...). Ein Design legt fest, was der Name bedeutet.
-- Neues Design: unten einen Eintrag anhängen und den Namen in Locale.lua eintragen (THEME_...).
local _, G = ...
local LIGHT = {
	dim = false, metal = "ffffff", screen = "f0f4f7", glow = "ffffff", glowA = 0, glow2 = "ffffff", glow2A = 0, gears = "2c4a67", gearsA = 0.05, top = "243a58", topA = 1, foot = "0c1522", footA = 1,
	card = "ffffff", sel = "fff3d9", panel = "2c4a67", idle = "65727e", tab = "354b63", input = "ffffff", off = "dfe6ed", line = "9fb0c0",
	mint = "ffb340", dark = "1f1404", nav = "ffb340", text = "0d151e", muted = "3f4c58", soft = "25313d", head = "0f4166", good = "065a49", gold = "863408", orange = "9c2614",
	on = "ffffff", onMuted = "c6d3df", warn = "ffd166", bad = "ff5d6c", hint = "505d69", disBg = "d9dfe5", disText = "616c77", swOn = "1fae98", swOff = "a9b5c0", hl = "2c4a67", best = "", value = "", cheap = "", -- Episch und Rar, werden unten gesetzt
}
local DARK = {
	dim = true, metal = "ffffff", screen = "131c28", glow = "4a78b8", glowA = 0.55, glow2 = "2f62a8", glow2A = 0.4, gears = "aad2ff", gearsA = 0.06, top = "000000", topA = 0, foot = "060b12", footA = 0.75,
	card = "22344a", sel = "2c4865", panel = "2b5474", idle = "3c4754", tab = "36495f", input = "0a121c", off = "384d65", line = "6f9cc0",
	mint = "ffb340", dark = "1f1404", nav = "ffb340", text = "f7fafd", muted = "b3c3d4", soft = "d5e0ea", head = "8ed0ea", good = "62d9c4", gold = "ffe2a6", orange = "ff9f88",
	on = "ffffff", onMuted = "c6d3df", warn = "ffd166", bad = "ff5d6c", hint = "8fa3b6", disBg = "22303f", disText = "8a9bad", swOn = "1fae98", swOff = "56636f", hl = "ffffff",
}
G.THEMES = {
	{ "LAGOON", DARK, { metal = "c9a565", screen = "0f1f28", glow = "d9803a", glowA = 0.30, glow2 = "1f8f94", glow2A = 0.45, gears = "ffd9a0", gearsA = 0.04, foot = "120c0a", footA = 0.92, card = "1d333c", sel = "3f3a24", panel = "1c5059", idle = "4a4640", tab = "4a3621", input = "0a1418", off = "2f4a52", line = "9a7c48",
		mint = "f5b933", dark = "241503", nav = "ffd100", text = "fff6e0", muted = "c3bda6", soft = "e4dcc4", head = "ffd100", good = "5ee06a", gold = "ffd98a", orange = "ffa06a", hint = "9da396", disBg = "26363c", disText = "8f9c9a", onMuted = "dce6dc" } },
	{ "SHOP", LIGHT, {} },
	{ "NIGHT", DARK, {} },
	{ "GNOME", DARK, { screen = "0f2b28", glow = "2fd6a0", glow2 = "2f5fb0", gears = "96ffd6", foot = "04100f", card = "1b3f38", sel = "215a4b", panel = "1d6e53", tab = "2f5d53", input = "04110f", off = "2a574c", line = "4fa88c",
		mint = "5cf0b2", dark = "03241a", nav = "5cf0b2", muted = "a5cbbe", soft = "d5ece2", head = "ffd166", good = "5cf0b2", gold = "ffd166", orange = "ffb37a", hint = "7fa99b", disBg = "1c3530", disText = "7fa093", onMuted = "bfe0d4" } },
	{ "STEEL", DARK, { metal = "a4adb3", screen = "101a17", glow = "3a5a50", glowA = 0.25, glow2A = 0, gearsA = 0.03, foot = "2c3337", footA = 1, card = "1a2823", sel = "1f3b30", panel = "1f4a3a", tab = "41494e", input = "0a110f", off = "2c4038", line = "58786b",
		mint = "74dcae", dark = "0a1f17", nav = "74dcae", muted = "a9bdb2", soft = "d5e2da", head = "f3c877", good = "74dcae", gold = "f3c877", orange = "f0b27c", disBg = "26322d", disText = "879a92" } },
	{ "GOLD", DARK, { metal = "ffc94d", screen = "1a150a", glow = "d9a02e", glowA = 0.45, glow2 = "8a5c12", gears = "ffdf8c", foot = "0d0a04", card = "2e2614", sel = "4a3c1b", panel = "5c4715", idle = "4b4436", tab = "54472a", input = "0f0c05", off = "4a3f26", line = "b8964a",
		mint = "ffd24a", dark = "241a02", nav = "ffd24a", muted = "d6c8a4", soft = "ece1c6", head = "ffdf8c", gold = "ffe9b0", hint = "a8996f", disBg = "2f2919", disText = "a19573", onMuted = "e6d9b8" } },
	{ "STORMWIND", DARK, { metal = "cfdcff", screen = "0e1c3d", glow = "3d7be0", glow2 = "b98a2e", glow2A = 0.3, foot = "081127", card = "1b3160", sel = "27457f", panel = "2a55a0", tab = "35528c", input = "081127", off = "33508a", line = "7ea2e0",
		mint = "f2c14e", dark = "221803", nav = "f2c14e", muted = "b4c6ea", soft = "d8e2f7", head = "f2c14e", hint = "8b9fc8", disBg = "1d2f57", disText = "8c9fc6" } },
	{ "ORGRIMMAR", DARK, { metal = "a08078", screen = "1c0b0a", glow = "c8321e", glowA = 0.5, glow2 = "7a3a12", gears = "ff9a7a", foot = "0f0505", card = "3a1815", sel = "56231d", panel = "7a211a", idle = "4d3a36", tab = "5c342d", input = "130605", off = "54302a", line = "b5614f",
		mint = "ff7a55", dark = "2a0a03", nav = "ff8a66", muted = "dcbcb2", soft = "f0dad3", head = "ffb08a", good = "8fe0a0", gold = "ffd9a0", orange = "ffc04d", hint = "b08f86", disBg = "35201c", disText = "ab8c84", onMuted = "f0cfc6" } },
	{ "FORGE", DARK, { metal = "8e8a88", screen = "17171a", glow = "ff7a1a", glowA = 0.4, glow2 = "a83a0c", glow2A = 0.4, gears = "ffb36b", foot = "0b0a0b", card = "2c2b2e", sel = "47382d", panel = "5e3c23", idle = "45434a", tab = "4b484f", input = "0e0d0f", off = "46434a", line = "a07a5a",
		mint = "ff9a3d", dark = "241102", nav = "ff9a3d", muted = "c8c0ba", soft = "e6e0da", head = "ffb36b", hint = "9d958f", disBg = "2d2b2e", disText = "969089", onMuted = "e3d2c4" } },
	{ "PARCHMENT", LIGHT, { metal = "c9a070", screen = "efe2c4", gears = "7a5a2a", gearsA = 0.08, top = "56381c", foot = "3a2512", card = "fbf3df", sel = "f7e0a8", panel = "6b4a2b", idle = "83735f", tab = "684a2c", input = "fffaf0", off = "e8d7b0", line = "b79d6c",
		mint = "e6a743", dark = "2a1603", nav = "ffc766", text = "22160a", muted = "4d3a22", soft = "35250f", head = "5c2806", good = "235420", gold = "732c04", orange = "8c200c", onMuted = "e8d8bd", hint = "5f4d30", disBg = "e0d0ab", disText = "6e5c3e", swOn = "4f8a3a", swOff = "b8a57f", hl = "6b4a2b" } },
	{ "WINTER", LIGHT, { metal = "e4f1f7", screen = "ebf3f7", gears = "1f6b4a", top = "14523a", foot = "0f3d2c", sel = "fde8e4", panel = "1f6b4a", tab = "24664b",
		mint = "c93830", dark = "ffffff", nav = "ffc9c2", head = "0e4a31", good = "11533a", gold = "9a1c15", orange = "813505", onMuted = "cfe6da", swOn = "2f9a68", hl = "1f6b4a" } },
	-- zum Freispielen: need = Punkte aus den Erfolgen
	{ "MECHA", DARK, { metal = "d9a066", screen = "1b1712", glow = "2fc4b2", glowA = 0.4, glow2 = "c9762b", glow2A = 0.45, gears = "ffcf8a", gearsA = 0.12, foot = "0f0c08", card = "35291c", sel = "4d3a24", panel = "1d6a63", idle = "4a4238", tab = "57452f", input = "0f0c08", off = "4f402d", line = "b98a50",
		mint = "4fe0cc", dark = "04211d", nav = "4fe0cc", muted = "d3c1a6", soft = "eadfcb", head = "ffc27a", good = "6fe6d3", gold = "ffd9a0", hint = "a8977d", disBg = "302820", disText = "a29279", onMuted = "d5e8e4" }, need = 15 },
	{ "LEGEND", DARK, { metal = "ff9a3a", screen = "0b0b0d", glow = "ff8000", glowA = 0.5, glow2 = "ffcc33", glow2A = 0.35, gears = "ff8000", gearsA = 0.14, foot = "050506", card = "221a12", sel = "3d2a15", panel = "6b3a08", idle = "3f3a35", tab = "4a3520", input = "070707", off = "3f3020", line = "d07a20",
		mint = "ff9326", dark = "1f0e00", nav = "ffa040", muted = "d9c4ad", soft = "efe2d3", head = "ffb35c", gold = "ffdf9a", orange = "ff8f80", hint = "a5937f", disBg = "272019", disText = "9f8e7b", onMuted = "f0d9c0" }, need = 70 },
}
function G.Locked(t) return t.need and G.Points() < t.need or false end
local function rgb(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end
local function lum(h)
	local r, g, b = rgb(h)
	local function f(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
end
-- hellt eine Farbe auf (dunkle Designs) oder dunkelt sie ab, bis sie auf den Kacheln gut lesbar ist
local function readable(hex, p)
	local to, r, g, b = p.dim and 1 or 0, rgb(hex)
	for i = 0, 20 do
		local a = i / 20
		local c = ("%02x%02x%02x"):format((r + (to - r) * a) * 255 + 0.5, (g + (to - g) * a) * 255 + 0.5, (b + (to - b) * a) * 255 + 0.5)
		local ok = true
		for _, k in ipairs({ "card", "sel" }) do
			local x, y = lum(c), lum(p[k])
			if (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05) < 4.7 then ok = false end
		end
		if ok then return c end
	end
	return p.text
end
for _, t in ipairs(G.THEMES) do
	local p = {}
	for k, v in pairs(t[2]) do p[k] = v end
	for k, v in pairs(t[3]) do p[k] = v end
	p.best, p.value, p.cheap = readable("a335ee", p), readable("0070dd", p), readable("1eff00", p) -- WoW-Farben für Episch und Rar
	t.pal = p
end
G.pal = G.THEMES[1].pal
-- C.card liefert den Namen "card"; erst beim Malen wird daraus die Farbe des gewählten Designs
G.C = setmetatable({}, { __index = function(_, k)
	if LIGHT[k] == nil then error("unbekannte Farbe " .. tostring(k), 2) end
	return k
end })
function G.RGB(c)
	local hex = G.pal[c] or c
	return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end
local painted = {} -- alles, was beim Wechsel neu eingefärbt werden muss
function G.Painted(obj, fn) obj.Repaint = fn painted[#painted + 1] = obj end
function G.SetTheme(id)
	for _, t in ipairs(G.THEMES) do
		if t[1] == id then
			if G.Locked(t) then return false end
			G.db.theme, G.pal = id, t.pal
			for _, o in ipairs(painted) do o:Repaint() end
			G.Fire("THEMED", id)
			G.Fire("CHANGED")
			return true
		end
	end
end
function G.ThemeName(id) return G.L["THEME_" .. (id or G.db.theme or "LAGOON")] end
G.Listen("READY", function() if not (G.db.theme and G.SetTheme(G.db.theme)) then G.SetTheme("LAGOON") end end)
