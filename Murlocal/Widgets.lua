-- Bausteine der Oberfläche: Farben, Flächen, Texte, Knöpfe, Eingabefelder, Listen.
local ADDON, G = ...
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
G.MEDIA = MEDIA
local C, rgb = G.C, G.RGB

-- Flächen aus der Media-Grafik; sie werden eingefärbt. Rand = fester Teil beim Strecken, Boost gleicht das Grau der Grafik aus.
-- Karten, Knöpfe und Felder gibt es für helle und dunkle Designs (_d).
local FACE = { flat = { "round", 10 }, big = { "round_big", 26 }, card = { "card", 14, 1.75 }, btn = { "btn", 12, 1.05 }, field = { "field", 12, 1 }, bar = { "bar", 4 }, dot = { "dot" } }
function G.Fill(parent, color, face, layer)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	local def = FACE[face or "flat"]
	local m, ok = def[2], nil
	function t:Color(h, a)
		t.c, t.a = h, a
		local r, g, b = rgb(h)
		local k = def[3] and G.pal.dim and def[3] or 1
		if ok then t:SetVertexColor(math.min(1, r * k), math.min(1, g * k), math.min(1, b * k), a or 1)
		else t:SetColorTexture(r, g, b, a or 1) end
	end
	G.Painted(t, function()
		ok = pcall(function()
			t:SetTexture(MEDIA .. def[1] .. (def[3] and G.pal.dim and "_d" or ""))
			if m then t:SetTextureSliceMargins(m, m, m, m) end
		end)
		t:Color(t.c, t.a)
	end)
	t.c = color
	t:Repaint()
	return t
end
-- Schrift und Symbole: Tint merkt sich den Farbnamen
local function tintable(o, set)
	function o:Tint(c) o.c = c o[set](o, rgb(c)) end
	G.Painted(o, function() o:Tint(o.c) end)
end
-- einfaches Symbol, weiß, wird eingefärbt
function G.Glyph(parent, name, size, hex)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetTexture(MEDIA .. "i_" .. name)
	t:SetSize(size, size)
	tintable(t, "SetVertexColor")
	t:Tint(hex or C.text)
	return t
end
function G.Panel(parent, hex, w, h, kind, face)
	local f = CreateFrame(kind or "Frame", nil, parent)
	if w then f:SetSize(w, h) end
	f.bg = G.Fill(f, hex, face or "card")
	f.bg:SetAllPoints(f)
	return f
end
function G.Text(parent, size, hex, justify, width)
	local s = parent:CreateFontString(nil, "ARTWORK")
	s:SetFont(G.Font(), size, "")
	tintable(s, "SetTextColor")
	s:Tint(hex or C.text)
	s:SetJustifyH(justify or "LEFT")
	s:SetWordWrap(false)
	if width then s:SetWidth(width) end
	return s
end
local STYLE = { -- Fläche, Schrift
	main = { C.mint, C.dark }, dark = { C.panel, C.on }, plain = { C.off, C.text }, quiet = { C.card, C.orange }, tab = { C.tab, C.on }, off = { C.disBg, C.disText },
}
function G.Button(parent, w, h, style, size)
	local b = G.Panel(parent, C.card, w, h, "Button", "btn")
	b.label = G.Text(b, size or 13, C.text, "CENTER", w - 8)
	b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.hl = G.Fill(b, C.hl, "flat", "HIGHLIGHT")
	b.hl:SetAllPoints(b)
	b.hl:Color(C.hl, 0.14)
	function b:Style(s)
		b.bg:Color(STYLE[s][1])
		b.label:Tint(STYLE[s][2])
	end
	function b:Set(text, s)
		b.label:SetText(text)
		if s then b:Style(s) end
	end
	-- Deaktiviert: grau und ohne Klick
	function b:On(yes, s)
		b.ok = yes
		b:EnableMouse(yes and true or false)
		b:Style(yes and s or "off")
	end
	function b:Click(fn) b:SetScript("OnClick", function() G.Safe(fn, b) end) end
	b:Style(style or "main")
	return b
end
function G.Input(parent, w, h, hint)
	local box = G.Panel(parent, C.input, w, h, nil, "field")
	local e = CreateFrame("EditBox", nil, box)
	e:SetPoint("TOPLEFT", box, "TOPLEFT", 10, 0)
	e:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -10, 0)
	e:SetFont(G.Font(), 13, "")
	tintable(e, "SetTextColor")
	e:Tint(C.text)
	e:SetAutoFocus(false)
	e.hint = G.Text(box, 13, C.hint)
	e.hint:SetPoint("LEFT", box, "LEFT", 10, 0)
	e.hint:SetText(hint or "")
	e:SetScript("OnEscapePressed", function() e:ClearFocus() end)
	e:SetScript("OnEnterPressed", function() e:ClearFocus() end)
	function e:Hint() e.hint:SetShown(e:GetText() == "" and not e:HasFocus()) end
	e:SetScript("OnEditFocusGained", function() e:Hint() end)
	e.box = box
	return e
end
-- Geldfeld mit drei Kästchen für Gold, Silber und Kupfer. Nach außen wie ein Eingabefeld: der Text ist der ganze Betrag,
-- der Fokus gilt für alle drei zusammen, Tab springt weiter.
G.MONEY_W = 140
function G.MoneyInput(parent, h)
	local m = { box = G.Panel(parent, C.input, G.MONEY_W, h, nil, "field"), part = {}, on = {} }
	local x = 6
	for i, d in ipairs({ { "g", 42, 5, C.gold }, { "s", 24, 2, C.soft }, { "c", 24, 2, C.orange } }) do
		local e = CreateFrame("EditBox", nil, m.box)
		e:SetPoint("TOPLEFT", m.box, "TOPLEFT", x, 0)
		e:SetSize(d[2], h)
		e:SetFont(G.Font(), 13, "")
		tintable(e, "SetTextColor")
		e:Tint(C.text)
		e:SetAutoFocus(false)
		e:SetJustifyH("RIGHT")
		e:SetMaxLetters(d[3])
		e:SetNumeric(true)
		local t = G.Text(m.box, 12, d[4], "LEFT", 10)
		t:SetPoint("LEFT", m.box, "LEFT", x + d[2] + 2, 0)
		t:SetText(G.L[({ "G", "S", "C" })[i]])
		x = x + d[2] + 13
		e:SetScript("OnEscapePressed", function() m:ClearFocus() end)
		e:SetScript("OnEnterPressed", function() m:ClearFocus() end)
		e:SetScript("OnTabPressed", function() m.part[i % 3 + 1]:SetFocus() end)
		e:SetScript("OnEditFocusGained", function()
			if not m.busy then m.busy = true if m.on.OnEditFocusGained then m.on.OnEditFocusGained(m) end end
			-- Die Null davor wegnehmen, sonst passt nur noch eine Ziffer ins Feld. Markiert wird erst nach dem Klick, der setzt sonst den Zeiger.
			e.zero = e:GetText() == "0"
			if e.zero then e:SetText("") end
			G.After(0, function() if e:HasFocus() then e:HighlightText() end end)
		end)
		e:SetScript("OnEditFocusLost", function() if e.zero and e:GetText() == "" then e:SetText("0") end e.zero = nil e:HighlightText(0, 0) G.After(0, function() m:Done() end) end) -- vielleicht geht es nur ins Kästchen daneben
		m.part[i] = e
	end
	function m:Inside() for _, e in ipairs(m.part) do if e:HasFocus() then return true end end return false end
	function m:Done() if m.busy and not m:Inside() then m.busy = false if m.on.OnEditFocusLost then m.on.OnEditFocusLost(m) end end end
	function m:HasFocus() return m.busy or false end
	function m:ClearFocus() for _, e in ipairs(m.part) do e:ClearFocus() end m:Done() end
	function m:SetScript(k, fn) m.on[k] = function(...) G.Safe(fn, ...) end end
	function m:Tint(c) for _, e in ipairs(m.part) do e:Tint(c) end end
	function m:GetText() -- "" nur, wenn alle drei leer sind
		local v, any = 0, false
		for i, e in ipairs(m.part) do
			local n = tonumber(e:GetText())
			if n then any = true v = v + n * (i == 1 and 10000 or i == 2 and 100 or 1) end
		end
		return any and G.MoneyExact(v) or ""
	end
	function m:SetText(t)
		local v = t ~= "" and G.ParseMoney(t) or nil
		m.part[1]:SetText(v and tostring(math.floor(v / 10000)) or "")
		m.part[2]:SetText(v and tostring(math.floor(v / 100) % 100) or "")
		m.part[3]:SetText(v and tostring(v % 100) or "")
	end
	return m
end
function G.Icon(parent, size)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return t
end
function G.ItemIcon(id)
	local fn = C_Item and C_Item.GetItemIconByID or GetItemIcon
	local ok, v = pcall(fn, id)
	return ok and G.Plain(v) or 134400
end
-- Schalter; Set(an) zeichnet, Klick ruft fn
function G.Switch(parent, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(44, 24)
	b.bg = G.Fill(b, C.off)
	b.bg:SetAllPoints(b)
	b.dot = G.Fill(b, C.text, "dot", "ARTWORK")
	b.dot:SetSize(20, 20)
	b:SetScript("OnClick", function() G.Safe(fn, b) end)
	function b:Set(on)
		b.bg:Color(on and C.swOn or C.swOff)
		b.dot:Color("ffffff")
		b.dot:ClearAllPoints()
		b.dot:SetPoint(on and "RIGHT" or "LEFT", b, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
	end
	return b
end

---------------------------------------------------------------------------
-- Liste: zeichnet nur, was sichtbar ist. items = { { k = Art, h = Höhe, ... } }, kinds[Art] = { make, fill }
---------------------------------------------------------------------------
function G.List(parent, w, kinds)
	local list = CreateFrame("Frame", nil, parent)
	list:SetClipsChildren(true)
	list:EnableMouseWheel(true)
	list.w, list.off, list.items = w, 0, {}
	local pool, used = {}, {}
	local bar = list:CreateTexture(nil, "OVERLAY")
	G.Painted(bar, function() bar:SetColorTexture(rgb(C.line)) end)
	bar:Repaint()
	bar:SetWidth(5)
	-- Griff neben der Liste, breiter als der Balken, damit man ihn gut trifft. Auf die leere Bahn klicken springt dorthin.
	local grip, room, long = CreateFrame("Button", nil, parent), 0, 0
	grip:SetPoint("TOPLEFT", list, "TOPRIGHT", -9, 0)
	grip:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", 9, 0)
	grip:SetFrameLevel(list:GetFrameLevel() + 20)
	local function stop() grip.at = nil grip:SetScript("OnUpdate", nil) end
	local function pull()
		if not IsMouseButtonDown("LeftButton") then return stop() end
		local _, y = GetCursorPosition()
		y = list:GetTop() - y / list:GetEffectiveScale() -- Abstand vom oberen Rand
		local view, all = list:GetHeight(), room
		if all <= view + 1 then return stop() end
		if not grip.at then
			local top = (view - long) * list.off / (all - view)
			grip.at = y >= top and y <= top + long and y - top or long / 2
		end
		local off = math.max(0, math.min(1, (y - grip.at) / (view - long))) * (all - view)
		if math.abs(off - list.off) > 0.5 then list.off = off list:Draw() end
	end
	grip:SetScript("OnMouseDown", function(_, b)
		if b ~= "LeftButton" then return end
		if G.focus then G.focus:ClearFocus() end
		grip.at = nil
		grip:SetScript("OnUpdate", function() G.Safe(pull) end)
	end)
	grip:SetScript("OnMouseUp", stop)
	grip:SetScript("OnHide", stop)
	list.grip = grip
	local function total() local n = 0 for _, it in ipairs(list.items) do n = n + it.h end return n end
	function list:Draw()
		local view, all = list:GetHeight(), total()
		list.off = math.max(0, math.min(list.off, all - view))
		for k in pairs(pool) do used[k] = 0 end
		local y = -list.off
		for _, it in ipairs(list.items) do
			if y + it.h > 0 and y < view then
				local k = it.k
				pool[k] = pool[k] or {}
				used[k] = (used[k] or 0) + 1
				local f = pool[k][used[k]]
				if not f then
					f = CreateFrame("Frame", nil, list)
					kinds[k][1](f)
					pool[k][used[k]] = f
				end
				f.item = it
				f:SetSize(w - 8, it.h)
				f:ClearAllPoints()
				f:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
				f:Show()
				kinds[k][2](f, it)
			end
			y = y + it.h
		end
		for k, fs in pairs(pool) do for i = (used[k] or 0) + 1, #fs do fs[i].item = nil fs[i]:Hide() end end
		bar:SetShown(all > view + 1)
		grip:SetShown(all > view + 1)
		if all > view + 1 then
			local h = math.max(30, view * view / all)
			room, long = all, h
			bar:SetHeight(h)
			bar:ClearAllPoints()
			bar:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -(view - h) * list.off / (all - view))
		end
	end
	function list:Set(items, top)
		list.items = items
		if top then list.off = 0 end
		list:Draw()
	end
	list:SetScript("OnMouseWheel", function(_, d)
		if G.focus then G.focus:ClearFocus() end
		list.off = list.off - d * 60
		G.Safe(list.Draw, list)
	end)
	return list
end
