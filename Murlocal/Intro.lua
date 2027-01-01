-- Startanimation: Portal auf, der Händler springt heraus, sein Stand klappt auf, Gold regnet, dann die Startseite.
-- Alles hängt nur an der Zeit t, deshalb lässt sich jeder Augenblick einzeln zeichnen (G.IntroAt). Ein Klick überspringt sie.
local _, G = ...
local L = G.L
local LENGTH, HOP = 4.6, 0.95 -- Sekunden; HOP: der Sprung aus dem Portal, dazu der Murloc-Ruf
local W, H = 384, 688 -- Display des Handys
local SAND, COUNTER, PORTAL = -606, -531, -290 -- Höhen: Boden, Oberkante der Theke, Mitte des Portals
local f, seen, called, waved, cheer
---------------------------------------------------------------------------
-- Der Händler: das echte Murloc-Modell des Spiels (es liegt nichts davon bei). Nummern: grün, Wald von Elwynn, blau.
-- Zeigt der Client keins davon, springt die gezeichnete Figur ein.
---------------------------------------------------------------------------
local DISPLAY = { 31, 617, 486 }
G.CREW = { { 486, 617, 31 }, { 617, 506, 31 } } -- zwei Helfer in anderen Farben
local STAND, WAVE, DANCE, TALK = 0, 67, 69, 60
local function try(m, name, ...) if type(m[name]) ~= "function" then return nil end local ok, v = pcall(m[name], m, ...) return ok and v or nil end
function G.Murloc(parent, picture, list, facing) -- ohne picture bleibt die Stelle leer, wenn das Modell fehlt
	list = list or DISPLAY
	local h = CreateFrame("Frame", nil, parent)
	h.pic = h:CreateTexture(nil, "ARTWORK")
	h.pic:SetTexture(G.MEDIA .. (picture or "h_idle"))
	h.pic:SetAllPoints(h)
	h.pic:Hide()
	local ok, m = pcall(CreateFrame, "PlayerModel", nil, h)
	local n = 0
	local function nextOne()
		n = n + 1
		if not ok or not list[n] then
			h.pic:SetShown(picture ~= nil)
			return
		end
		try(m, "ClearModel")
		try(m, "SetDisplayInfo", list[n])
		try(m, "SetPortraitZoom", 0)
		try(m, "SetFacing", facing or 0)
		local my = n
		local function check() -- nach dem Laden kennt das Modell seine Datei; geladen wird erst, wenn es zu sehen ist
			if h.real or n ~= my then return end
			if not h:IsVisible() then return G.After(0.8, check) end
			if G.Plain(try(m, "GetModelFileID")) then h.real = true else nextOne() end
		end
		G.After(0.8, check)
	end
	if ok then
		if picture then -- der Händler: die Füße stehen hinter der Theke
			m:SetPoint("TOPLEFT", h, "TOPLEFT", -24, 14)
			m:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 24, -46)
		else m:SetAllPoints(h) end
		m:EnableMouse(false)
		m:SetScript("OnModelLoaded", function() h.real = true h.pic:Hide() end)
		m:SetScript("OnAnimFinished", function() try(m, "SetAnimation", STAND) end)
	end
	nextOne()
	function h.Act(...) -- die erste Bewegung, die das Modell kennt
		if not ok then return end
		for i = 1, select("#", ...) do
			local a = select(i, ...)
			if type(m.HasAnimation) ~= "function" or try(m, "HasAnimation", a) then try(m, "SetAnimation", a) return end
		end
	end
	function h.Greet() h.Act(WAVE, DANCE, TALK) end
	h.model = ok and m or nil
	return h
end
local cards = {} -- Zierschrift auf Kacheln
local function shade(t) -- Schatten hilft heller Schrift auf dunkel; dunkle Schrift auf hellen Kacheln wird damit nur schwammig
	if t.SetShadowOffset then t:SetShadowOffset(2, -2) t:SetShadowColor(0, 0, 0, (not t.onCard or G.pal.dim) and 0.9 or 0) end
end
G.Listen("THEMED", function() for _, t in ipairs(cards) do shade(t) end end)
function G.Fancy(t, size, onCard) -- die Zierschrift des Spiels; fehlt sie im Client, bleibt die normale. Nur für lateinische Namen.
	pcall(function() if t:SetFont("Fonts\\MORPHEUS.TTF", size, "") == false then t:SetFont(G.Font(), size, "") end end)
	if onCard then t.onCard = true cards[#cards + 1] = t end
	shade(t)
end
local function clamp(v) return v < 0 and 0 or v > 1 and 1 or v end
local function span(t, a, b) return clamp((t - a) / (b - a)) end
local function out(x) return 1 - (1 - x) ^ 3 end -- schnell los, sanft an
local function back(x) x = x - 1 return 1 + 2.7 * x ^ 3 + 1.7 * x ^ 2 end -- schwingt etwas über
local function put(t, x, y, w, h) -- Mitte auf x, y (von oben links, y nach unten negativ)
	t:ClearAllPoints()
	t:SetSize(math.max(1, w), math.max(1, h or w))
	t:SetPoint("CENTER", f, "TOPLEFT", x, y)
end
local function build(ui)
	f = CreateFrame("Frame", "MurlocalIntro", ui)
	f:SetSize(W, H)
	f:SetPoint("TOPLEFT", ui, "TOPLEFT", 15, -12)
	f:SetFrameLevel(ui:GetFrameLevel() + 50) -- über allem, nur die Spiegelung des Glases liegt darüber
	f:SetClipsChildren(true)
	f:EnableMouse(true)
	f:SetScript("OnMouseDown", function() G.StopIntro() end)
	-- Reihenfolge: Hintergrund und Portal, davor der Murloc, davor der Stand, davor Gold und Name
	local mid, top = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
	mid:SetAllPoints(f)
	top:SetAllPoints(f)
	mid:SetFrameLevel(f:GetFrameLevel() + 5)
	top:SetFrameLevel(f:GetFrameLevel() + 7)
	local function pic(name, layer, sub, on)
		local t = (on or f):CreateTexture(nil, layer, nil, sub or 0)
		t:SetTexture(G.MEDIA .. name)
		return t
	end
	local bg = pic("p_lagoon", "BACKGROUND")
	bg:SetSize(414, 712)
	bg:SetPoint("TOPLEFT", ui, "TOPLEFT", 0, 0)
	f.coin = {}
	f.portal = pic("h_portal", "BORDER")
	f.hero = G.Murloc(f, "h_idle")
	f.hero:SetFrameLevel(f:GetFrameLevel() + 2)
	f.crew = {}
	for i = 1, 2 do
		f.crew[i] = G.Murloc(f, nil, G.CREW[i], i == 1 and 0.45 or -0.45)
		f.crew[i]:SetFrameLevel(f:GetFrameLevel() + 6) -- vor dem Stand
	end
	f.stall = pic("h_stall", "ARTWORK", 0, mid)
	for i = 1, 22 do f.coin[i] = pic("h_portal", "ARTWORK", 0, top) f.coin[i]:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon") end -- die Goldmünze des Spiels
	f.logo = top:CreateTexture(nil, "OVERLAY")
	f.logo:SetTexture(G.MEDIA .. "logo")
	f.plate = G.Fill(top, "0a1418", "card", "BACKGROUND") -- dunkles Feld, damit Name und Spruch vor dem Himmel lesbar sind
	f.plate:SetSize(300, 76)
	f.plate:SetPoint("CENTER", f, "TOPLEFT", W / 2, -157)
	f.name = G.Text(top, 44, "ffd100", "CENTER", W - 20)
	f.name:SetPoint("CENTER", f, "TOPLEFT", W / 2, -146)
	G.Fancy(f.name, 44)
	f.name:SetText(G.NAME)
	f.tag = G.Text(top, 14, "ffe9dc", "CENTER", W - 24)
	f.tag:SetPoint("CENTER", f, "TOPLEFT", W / 2, -177)
	f.tag:SetText(L.TAGLINE)
end
function G.IntroAt(t)
	-- Portal: auf, drehen, nach dem Goldregen wieder zu
	local size = 186 * back(span(t, 0.15, 0.75)) * (1 - span(t, 3.1, 3.5) ^ 2)
	put(f.portal, W / 2, PORTAL, size)
	f.portal:SetRotation(-t * 2.6)
	f.portal:SetShown(size > 2)
	-- Stand klappt von unten hoch
	local up = back(span(t, 0.55, 1.05))
	put(f.stall, W / 2, SAND + 163 - 340 * (1 - up), 330)
	-- Händler: im Bogen aus dem Portal hinter die Theke, danach wippt er
	local j = span(t, HOP, HOP + 0.65)
	local z = 40 + 108 * out(j)
	local y = PORTAL + (COUNTER + 64 - PORTAL) * j ^ 1.6 + math.sin(j * math.pi) * 70
	if j >= 1 then y = y + math.abs(math.sin((t - HOP) * 6.5)) * 5 end
	put(f.hero, W / 2, y, z)
	f.hero:SetShown(t >= HOP and t < LENGTH - 0.45)
	-- Zwei Freunde springen hinterher und landen links und rechts vor dem Stand
	for i, c in ipairs(f.crew) do
		local at = HOP + 0.45 + i * 0.4
		local k, side = span(t, at, at + 0.7), i == 1 and -1 or 1
		local cy = PORTAL + (SAND + 26 - PORTAL) * k ^ 1.6 + math.sin(k * math.pi) * 60
		if k >= 1 then cy = cy + math.abs(math.sin((t - at) * 7.5)) * 6 end
		put(c, W / 2 + side * 142 * k, cy, 30 + 62 * out(k), 30 + 70 * out(k))
		c:SetShown(t >= at and t < LENGTH - 0.45)
	end
	-- Gold aus dem Portal, hüpft auf der Theke und fällt vorne herunter
	for i, c in ipairs(f.coin) do
		local s = 1.45 + i * 0.065
		local d = t - s
		local x0 = W / 2 + (i * 37 % 60 - 30)
		local vx = (i * 53 % 170) - 85
		local drop, land = 0.62, COUNTER + 10
		local cy
		if d < drop then cy = PORTAL + (land - PORTAL) * (d / drop) ^ 2
		else local q = d - drop cy = land + 250 * q - 520 * q * q end
		put(c, x0 + vx * d, cy, 24, 24)
		c:SetWidth(math.max(3, 24 * math.abs(math.cos(d * 7 + i)))) -- dreht sich in der Luft
		c:SetShown(d > 0 and cy > -H - 20)
	end
	-- Name
	local n = span(t, 1.9, 2.35)
	put(f.logo, W / 2, -80, 90 * back(n))
	f.logo:SetShown(n > 0)
	f.name:SetAlpha(n)
	f.plate:SetAlpha(n * 0.72)
	f.tag:SetAlpha(span(t, 2.3, 2.7))
	f:SetAlpha(1 - span(t, LENGTH - 0.45, LENGTH))
end
function G.StopIntro()
	if f and f:IsShown() then f:SetScript("OnUpdate", nil) f:Hide() end
end
-- Läuft einmal je Login, wenn das Handy zum ersten Mal aufgeht; nicht mitten in einem Auftrag oder im Kampf
function G.Intro(ui, again)
	if not again and (seen or G.db.noIntro or G.char.order or G.request or InCombatLockdown()) then return end
	seen, called, waved, cheer = true, false, false, false
	if not f then build(ui) end
	local start = GetTime()
	G.IntroAt(0)
	f:Show()
	f:SetScript("OnUpdate", function()
		local t = GetTime() - start
		if t >= LENGTH then G.StopIntro() return end
		if t >= HOP and not called then called = true G.Mrgl() end
		if t >= HOP + 0.8 and not waved then waved = true f.hero.Greet() end
		if t >= HOP + 2.1 and not cheer then cheer = true f.crew[1].Greet() f.crew[2].Greet() end
		G.Safe(G.IntroAt, t)
	end)
end
