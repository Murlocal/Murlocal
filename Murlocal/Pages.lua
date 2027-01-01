-- Seiten für Kontakte, Nachrichten, Notizbuch und Einkaufen
local _, G = ...
local L, C, U = G.L, G.C, G.Ui
local pages, K, CW = U.pages, U.K, U.CW
local current, thread, note -- offener Kontakt, offener Verlauf, offene Notiz
local function short(k) return (k:gsub("%-.*", "")) end
local function back(f, to)
	f.back = G.Button(f, 90, 28, "plain", 12)
	f.back:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
	f.back:Set(L.BACK)
	f.back:Click(function() if G.focus then G.focus:ClearFocus() end U.go(to()) end)
end
local function twice(b, text, fn) -- Löschen erst beim zweiten Klick
	b:Set(text)
	b:Click(function()
		if b.sure and GetTime() - b.sure < 4 then b.sure = nil b:Set(text) fn() return end
		b.sure = GetTime()
		b:Set(L.SURE)
		G.After(4, function() if b.sure and GetTime() - b.sure >= 3.9 then b.sure = nil b:Set(text) end end)
	end)
end
local function when(t) -- heute die Uhrzeit, sonst wie lange her
	if not t then return "" end
	if time() - t < 43200 then return G.Str(date("%H:%M", t)) or "" end
	return L.AGO:format(G.Span(time() - t))
end
local function about(c) -- "Magier, Stufe 43"
	local t = {}
	if c.c then t[1] = G.ClassName(c.c) end
	if c.l then t[#t + 1] = L.LEVEL:format(c.l) end
	return #t > 0 and table.concat(t, ", ") or L.CONTACT_UNKNOWN
end
local function paintName(s, class) -- Klassenfarbe nur auf dunklen Designs, auf hellen wäre sie nicht lesbar
	local col = G.pal.dim and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	s:Tint(col and ("%02x%02x%02x"):format(col.r * 255, col.g * 255, col.b * 255) or C.text)
end

---------------------------------------------------------------------------
-- Kontakte
---------------------------------------------------------------------------
K.contact = { function(f)
	U.card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() G.OpenContact(f.item.who) end)
	f.dot = G.Fill(f, C.line, "dot", "ARTWORK")
	f.dot:SetSize(12, 12)
	f.dot:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
	f.name = G.Text(f, 15, C.text, "LEFT", 210)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 32, -9)
	f.a = G.Text(f, 12, C.muted, "LEFT", 210)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 32, -29)
	f.b = G.Text(f, 12, C.head, "LEFT", CW - 56)
	f.b:SetPoint("TOPLEFT", f, "TOPLEFT", 32, -46)
	f.go = G.Button(f, 90, 28, "plain", 12)
	f.go:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -10)
	f.go:SetFrameLevel(f.hit:GetFrameLevel() + 2)
	f.go:Set(L.MSG_WRITE)
	f.go:Click(function() G.OpenThread(f.item.who) end)
end, function(f, it)
	local c = it.c
	f.dot:Color(it.on and C.swOn or C.line)
	f.name:SetText(it.who)
	paintName(f.name, c.c)
	f.a:SetText(about(c) .. (it.on and "" or c.t and ", " .. L.SEEN_AGO:format(G.Span(math.max(60, time() - c.t))) or ""))
	f.b:SetText(c.n and c.n:gsub("%s+", " ") or "")
end }
pages.contacts = { function(f)
	U.heading(f)
	f.e = G.Input(f, CW - 108, 30, L.CONTACT_NAME)
	f.e.box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -36)
	f.e:SetScript("OnTextChanged", function() f.e:Hint() end)
	f.e:SetScript("OnEditFocusGained", function() G.focus = f.e f.e:Hint() end)
	f.e:SetScript("OnEditFocusLost", function() G.focus = nil f.e:Hint() end)
	local function add()
		local t = f.e:GetText()
		if t:gsub("%s", "") == "" then
			local ok, yes = pcall(UnitIsPlayer, "target")
			if ok and G.Plain(yes) == true then G.AddContact(G.UnitFull("target"), "target") else G.Print(L.CONTACT_HOW) end
		elseif G.AddContact(t) then f.e:SetText("") end
		f.e:ClearFocus()
		U.refresh()
	end
	f.e:SetScript("OnEnterPressed", add)
	f.add = G.Button(f, 102, 30, "main", 12)
	f.add:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -36)
	f.add:Set(L.CONTACT_ADD)
	f.add:Click(add)
	f.own = G.Text(f, 12, C.muted, "CENTER", CW - 16) -- steht immer da, auch bei voller Liste
	f.own:SetWordWrap(true)
	f.own:SetPoint("BOTTOM", f, "BOTTOM", 0, 6)
	f.own:SetText(L.CONTACT_OWN)
	f.list = U.list(f, 76, 44)
end, function(f)
	f.title:SetText(L.CONTACTS)
	local all, items = {}, {}
	for k, c in pairs(G.db.contacts or {}) do all[#all + 1] = { k = "contact", h = c.n and c.n ~= "" and 74 or 58, who = k, c = c, on = G.ContactOnline(k) } end
	table.sort(all, function(a, b) if a.on ~= b.on then return a.on end return a.who:lower() < b.who:lower() end)
	for i, x in ipairs(all) do items[i] = x end
	if #all == 0 then items[1] = { k = "note", h = 130, a = L.CONTACT_NONE, b = L.CONTACT_HOW } end
	if #all > 0 then items[#items + 1] = { k = "wrap", h = 40, text = L.GREY_HINT } end
	f.list:Set(items)
end }
pages.contact = { function(f)
	U.heading(f)
	back(f, function() return "contacts" end)
	f.dot = G.Fill(f, C.line, "dot", "ARTWORK")
	f.dot:SetSize(12, 12)
	f.dot:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -40)
	f.a = G.Text(f, 14, C.text, "LEFT", CW - 30)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 26, -38)
	f.b = G.Text(f, 12, C.muted, "LEFT", CW - 30)
	f.b:SetPoint("TOPLEFT", f, "TOPLEFT", 26, -58)
	f.h = f.h
	f.t = G.Text(f, 14, C.head, "LEFT", CW - 10)
	f.t:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -88)
	f.t:SetText(L.CONTACT_NOTE)
	local e = G.Input(f, CW, 110)
	f.e = e
	e.box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -110)
	e:ClearAllPoints()
	e:SetPoint("TOPLEFT", e.box, "TOPLEFT", 10, -9)
	e:SetSize(CW - 20, 92)
	e:SetMultiLine(true)
	e:SetMaxLetters(200)
	e:SetScript("OnEditFocusGained", function() G.focus = e end)
	e:SetScript("OnEditFocusLost", function() G.focus = nil end)
	e:SetScript("OnTextChanged", function()
		local c = current and G.db.contacts[current]
		if c and f.who == current then local t = e:GetText() c.n = t:gsub("%s", "") ~= "" and t or nil end
	end)
	f.msg = G.Button(f, CW, 38, "main", 14)
	f.msg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -236)
	f.msg:Set(L.MSG_WRITE)
	f.msg:Click(function() e:ClearFocus() G.OpenThread(current) end)
	f.inv = G.Button(f, CW, 34, "plain", 13)
	f.inv:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -282)
	f.inv:Set(L.INVITE)
	f.inv:Click(function() pcall(C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit, current) end)
	f.del = G.Button(f, CW, 34, "quiet", 13)
	f.del:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	twice(f.del, L.CONTACT_DEL, function() e:ClearFocus() G.RemoveContact(current) U.go("contacts") end)
end, function(f)
	local c = current and G.db.contacts and G.db.contacts[current]
	if not c then return U.go("contacts") end
	local yes = G.ContactOnline(current)
	f.title:SetText(current)
	f.dot:Color(yes and C.swOn or C.line)
	f.a:SetText(about(c))
	f.b:SetText(yes and L.ONLINE_NOW or c.t and L.SEEN_AGO:format(G.Span(math.max(60, time() - c.t))) or L.GREY)
	if f.who ~= current then f.who = nil f.e:SetText(c.n or "") f.who = current end
end }
function G.OpenContact(k)
	if not G.Contact(k) then return end
	current = select(2, G.Contact(k))
	G.Open("contact")
end

---------------------------------------------------------------------------
-- Nachrichten
---------------------------------------------------------------------------
G.Reading = function(k) return thread == k and U.page() == "thread" and U.shown() end
K.thread = { function(f)
	U.card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() G.OpenThread(f.item.who) end)
	f.name = G.Text(f, 15, C.text, "LEFT", 220)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.t = G.Text(f, 11, C.muted, "RIGHT", 100)
	f.t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -12)
	f.x = G.Text(f, 12, C.muted, "LEFT", CW - 74)
	f.x:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -31)
	f.badge = G.Fill(f, C.bad, "dot", "ARTWORK")
	f.badge:SetSize(20, 20)
	f.badge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 14)
	f.n = G.Text(f, 11, "ffffff", "CENTER", 20)
	f.n:SetPoint("CENTER", f.badge, "CENTER", 0, 0)
end, function(f, it)
	local m = it.m
	f.name:SetText(it.who)
	paintName(f.name, m.c)
	f.t:SetText(when(m.t))
	local x = m[#m]
	f.x:SetText(x and (x.me and L.MSG_YOU .. " " or "") .. x.x or "")
	f.badge:SetShown((m.n or 0) > 0)
	f.n:SetText((m.n or 0) > 0 and tostring(math.min(99, m.n)) or "")
end }
pages.messages = { function(f)
	U.heading(f)
	f.list = U.list(f, 38, 0)
end, function(f)
	f.title:SetText(L.MESSAGES)
	local items = {}
	for k, m in pairs(G.db.msgs or {}) do items[#items + 1] = { k = "thread", h = 62, who = k, m = m } end
	table.sort(items, function(a, b) if a.m.t ~= b.m.t then return a.m.t > b.m.t end return a.who < b.who end)
	if G.db.noMsgs then items = { { k = "note", h = 110, a = L.MSG_OFF, b = L.SETTINGS .. ", " .. L.SEC_priv } }
	elseif #items == 0 then items[1] = { k = "note", h = 110, a = L.MSG_NONE, b = L.MSG_NONE_S } end
	f.list:Set(items)
end }
local ruler -- misst, wie hoch ein Text umbrochen wird
local function high(text)
	if not ruler then ruler = G.Text(U.frame(), 13, C.text, "LEFT", 240) ruler:SetWordWrap(true) ruler:Hide() ruler:SetPoint("TOPLEFT", U.frame(), "TOPLEFT", 0, 0) end
	ruler:SetText(text)
	return math.max(16, G.Num(ruler:GetStringHeight()) or 16)
end
K.msg = { function(f)
	f.bg = G.Fill(f, C.card, "card")
	f.x = G.Text(f, 13, C.text, "LEFT", 240)
	f.x:SetWordWrap(true)
	f.t = G.Text(f, 10, C.muted, "RIGHT", 90)
end, function(f, it)
	local m, side = it.m, it.m.me and "RIGHT" or "LEFT"
	local d = m.me and -1 or 1
	f.bg:ClearAllPoints()
	f.bg:SetSize(264, it.h - 6)
	f.bg:SetPoint("TOP" .. side, f, "TOP" .. side, 0, 0)
	f.bg:Color(m.me and C.panel or C.card)
	f.x:ClearAllPoints()
	f.x:SetPoint("TOPLEFT", f.bg, "TOPLEFT", 12, -7)
	f.x:SetText(m.x)
	f.x:Tint(m.me and C.on or C.text)
	f.t:ClearAllPoints()
	f.t:SetPoint("BOTTOM" .. (m.me and "RIGHT" or "LEFT"), f.bg, "BOTTOM" .. (m.me and "LEFT" or "RIGHT"), 6 * d, 4)
	f.t:SetJustifyH(m.me and "RIGHT" or "LEFT")
	f.t:SetText(when(m.t))
end }
pages.thread = { function(f)
	U.heading(f)
	back(f, function() return f.from or "messages" end)
	f.list = U.list(f, 42, 86)
	f.e = G.Input(f, CW - 98, 34, L.MSG_HINT)
	f.e.box:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 42)
	f.e:SetMaxLetters(255)
	f.e:SetScript("OnTextChanged", function() f.e:Hint() end)
	f.e:SetScript("OnEditFocusGained", function() G.focus = f.e f.e:Hint() end)
	f.e:SetScript("OnEditFocusLost", function() G.focus = nil f.e:Hint() end)
	local function send() if G.Whisper(thread, f.e:GetText()) then f.e:SetText("") end end
	f.e:SetScript("OnEnterPressed", send)
	f.go = G.Button(f, 92, 34, "main", 13)
	f.go:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 42)
	f.go:Set(L.MSG_SEND)
	f.go:Click(send)
	f.add = G.Button(f, CW / 2 - 3, 32, "plain", 12)
	f.add:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.add:Click(function()
		if not G.Contact(thread) then G.AddContact(thread) end
		G.OpenContact(thread)
	end)
	f.del = G.Button(f, CW / 2 - 3, 32, "quiet", 12)
	f.del:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	twice(f.del, L.MSG_DEL, function() G.DropThread(thread) U.go("messages") end)
end, function(f)
	if not thread then return U.go("messages") end
	local m, items = G.db.msgs and G.db.msgs[thread] or {}, {}
	m.n = nil
	f.title:SetText(short(thread))
	for i, x in ipairs(m) do items[i] = { k = "msg", h = math.ceil(high(x.x)) + 22, m = x } end
	if #items == 0 then items[1] = { k = "note", h = 110, a = L.MSG_EMPTY, b = "" } end
	if f.who ~= thread or f.last ~= m[#m] then f.who, f.last, f.list.off = thread, m[#m], 1e6 end -- neue Nachricht: ans Ende
	f.list:Set(items)
	f.add:Set(G.Contact(thread) and L.MENU_OPEN or L.CONTACT_SAVE)
end }
function G.OpenThread(k)
	k = G.NameKey(k)
	if not k then return end
	local at = U.page()
	pages.thread.frame.from = at == "contact" and "contact" or at == "contacts" and "contacts" or "messages"
	if thread ~= k then pages.thread.frame.e:SetText("") end
	thread = k
	if G.db.msgs and G.db.msgs[k] then G.db.msgs[k].n = nil end
	G.Open("thread")
end

---------------------------------------------------------------------------
-- Notizbuch
---------------------------------------------------------------------------
K.notes = { function(f)
	U.card(f)
	f.hit = CreateFrame("Button", nil, f)
	f.hit:SetAllPoints(f)
	f.hit:SetScript("OnClick", function() note = f.item.n U.go("note") end)
	f.name = G.Text(f, 15, C.text, "LEFT", CW - 32)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.x = G.Text(f, 12, C.muted, "LEFT", CW - 32)
	f.x:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -31)
end, function(f, it)
	f.name:SetText(it.n.t ~= "" and it.n.t or L.NOTE_NEW)
	f.x:SetText((it.n.x:gsub("|", "||"):gsub("%s+", " "):sub(1, 120)))
end }
pages.notes = { function(f)
	U.heading(f)
	f.new = G.Button(f, CW, 34, "main", 13)
	f.new:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -38)
	f.new:Set(L.NOTE_NEW)
	f.new:Click(function()
		note = { t = "", x = "", d = time() }
		table.insert(G.db.notes, 1, note)
		U.go("note")
	end)
	f.list = U.list(f, 82, 0)
end, function(f)
	f.title:SetText(L.NOTEBOOK)
	local items = {}
	for i, n in ipairs(G.db.notes) do items[i] = { k = "notes", h = 60, n = n } end
	if #items == 0 then items[1] = { k = "note", h = 110, a = L.NOTE_NONE, b = L.NOTE_NONE_S } end
	f.list:Set(items)
end }
pages.note = { function(f)
	back(f, function() -- leere Notizen bleiben nicht liegen
		if note and note.t:gsub("%s", "") == "" and note.x:gsub("%s", "") == "" then for i, n in ipairs(G.db.notes) do if n == note then table.remove(G.db.notes, i) break end end end
		return "notes"
	end)
	f.t = G.Input(f, CW - 98, 30, L.NOTE_TITLE)
	f.t.box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.t:SetMaxLetters(40)
	f.t:SetScript("OnTextChanged", function() f.t:Hint() if note and f.n == note then note.t, note.d = f.t:GetText(), time() end end)
	f.t:SetScript("OnEditFocusGained", function() G.focus = f.t f.t:Hint() end)
	f.t:SetScript("OnEditFocusLost", function() G.focus = nil f.t:Hint() end)
	local tall = U.CH - 86
	local box = G.Panel(f, C.input, CW, tall, nil, "field")
	box:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -40)
	local sf = CreateFrame("ScrollFrame", nil, box)
	sf:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -10)
	sf:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -12, 10)
	local e = CreateFrame("EditBox", nil, sf)
	f.x = e
	e:SetFont(G.Font(), 14, "")
	e:SetSize(CW - 24, tall - 20)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetMaxLetters(8000)
	G.Painted(e, function() e:SetTextColor(G.RGB(C.text)) end)
	e:Repaint()
	sf:SetScrollChild(e)
	local function to(y) sf:SetVerticalScroll(math.max(0, math.min(y, G.Num(sf:GetVerticalScrollRange()) or 0))) end
	sf:EnableMouseWheel(true)
	sf:SetScript("OnMouseWheel", function(_, d) to(sf:GetVerticalScroll() - d * 40) end)
	box:EnableMouse(true)
	box:SetScript("OnMouseDown", function() e:SetFocus() end)
	e:SetScript("OnEscapePressed", function() e:ClearFocus() end)
	e:SetScript("OnEditFocusGained", function() G.focus = e end)
	e:SetScript("OnEditFocusLost", function() G.focus = nil end)
	e:SetScript("OnTextChanged", function() if note and f.n == note then note.x, note.d = e:GetText(), time() end end)
	e:SetScript("OnCursorChanged", function(_, _, y, _, h) -- der Cursor bleibt im Bild
		y, h = -(G.Num(y) or 0), G.Num(h) or 14
		local top, view = sf:GetVerticalScroll(), tall - 20
		if y < top then to(y) elseif y + h > top + view then to(y + h - view) end
	end)
	f.del = G.Button(f, CW, 34, "quiet", 13)
	f.del:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	twice(f.del, L.NOTE_DEL, function()
		for i, n in ipairs(G.db.notes) do if n == note then table.remove(G.db.notes, i) break end end
		note = nil
		U.go("notes")
	end)
end, function(f)
	if not note then return U.go("notes") end
	if f.n ~= note then
		f.n = nil
		f.t:SetText(note.t)
		f.x:SetText(note.x)
		f.n = note
		f.t:Hint()
	end
end }

---------------------------------------------------------------------------
-- Einkaufen
---------------------------------------------------------------------------
K.need = { function(f)
	U.card(f)
	f.icon = G.Icon(f, 30)
	f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -9)
	f.name = G.Text(f, 14, C.text, "LEFT", 200)
	f.name:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -8)
	f.a = G.Text(f, 12, C.muted, "LEFT", 200)
	f.a:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -27)
	f.p = G.Text(f, 14, C.gold, "RIGHT", 100)
	f.p:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -16)
end, function(f, it)
	local x = it.x
	f.bg:Color(it.now and C.sel or C.card)
	f.icon:SetTexture(G.ItemIcon(x.id))
	f.name:SetText(x.n .. "x " .. G.ItemName(x.id))
	f.a:SetText(x.bound and L.BUY_BOUND or G.buy.skip[x.id] and L.BUY_SKIPPED or L.BUY_HAVE:format(x.have, x.need))
	f.p:SetText(x.bound and "" or x.p and L.CA:format(G.Money(x.p * x.n)) or L.UNKNOWN)
end }
pages.buy = { function(f)
	U.heading(f)
	back(f, function() G.BuyCancel() return "cart" end)
	f.sub = G.Text(f, 13, C.gold, "LEFT", CW - 8)
	f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -34)
	f.list = U.list(f, 58, 152)
	f.hint = G.Text(f, 13, C.muted, "LEFT", CW - 8)
	f.hint:SetWordWrap(true)
	f.hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 96)
	f.go = G.Button(f, CW, 44, "main", 14)
	f.go:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 40)
	f.go:Click(function() if G.BuyNext() then G.BuyClick() else U.go("cart") end end)
	f.skip = G.Button(f, CW / 2 - 3, 32, "plain", 12)
	f.skip:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.skip:Set(L.SKIP)
	f.skip:Click(function() G.BuyCancel(true) end)
	f.stop = G.Button(f, CW / 2 - 3, 32, "plain", 12)
	f.stop:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	f.stop:Set(L.CHECKOUT_BACK)
	f.stop:Click(function() G.BuyCancel() U.go("cart") end)
end, function(f)
	f.title:SetText(L.BUY_TITLE)
	local all, cost = G.Missing()
	local b, x, items, open = G.buy, G.BuyNext(), {}, 0
	for i, m in ipairs(all) do items[i] = { k = "need", h = 54, x = m, now = x and x.id == m.id } if not m.bound then open = open + 1 end end
	if #items == 0 then items[1] = { k = "note", h = 110, a = L.BUY_DONE, b = L.BUY_MAIL } end
	f.list:Set(items)
	f.sub:SetText(open > 0 and L.BUY_SUM:format(G.Money(cost)) or "")
	local hint, warn, text, ok = b.why or "", b.why ~= nil, nil, true
	if not x then text = L.CHECKOUT_BACK
	elseif not G.ahOpen then text, hint = L.BUY_ASK:format(x.n, G.ItemName(x.id)), L.CHECK_AT_AH ok = false
	elseif b.state == "asked" then text, ok = L.BUY_WAIT, false
	elseif b.state == "buying" then text, ok = L.BUY_BUYING, false
	elseif b.state == "ready" then
		text = L.BUY_NOW:format(G.Money(b.total))
		hint = b.n .. "x " .. G.ItemName(b.id)
		local miss = G.Short(b.total)
		if miss then hint, warn, ok = L.GOLD_SHORT:format(G.Money(miss)), true, false
		elseif b.known and b.unit > b.known * 1.2 then hint, warn = hint .. ": " .. L.OVER:format(math.floor((b.unit / b.known - 1) * 100 + 0.5)), true end
	else text = L.BUY_ASK:format(x.n, G.ItemName(x.id)) end
	f.go:Set(text)
	f.go:On(ok, "main")
	f.hint:SetText(hint)
	f.hint:Tint(warn and C.orange or C.muted)
	f.skip:On(x ~= nil and b.state ~= "buying", "plain")
	f.stop:On(b.state ~= "buying", "plain")
end }

---------------------------------------------------------------------------
-- Einmalige Frage: Dürfen andere sehen, dass du online bist?
---------------------------------------------------------------------------
pages.ask = { function(f)
	f.a = G.Text(f, 20, C.text, "CENTER", CW - 20)
	f.a:SetWordWrap(true)
	f.a:SetPoint("TOP", f, "TOP", 0, -90)
	f.a:SetText(L.ASK_VISIBLE)
	f.b = G.Text(f, 14, C.muted, "CENTER", CW - 40)
	f.b:SetWordWrap(true)
	f.b:SetPoint("TOP", f, "TOP", 0, -160)
	f.b:SetText(L.ASK_VISIBLE_S)
	local function answer(v) G.db.visible, G.db.asked = v or nil, true G.Open("home") end
	f.no = G.Button(f, CW, 42, "plain", 14)
	f.no:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -290)
	f.no:Set(L.ASK_NO)
	f.no:Click(function() answer(false) end)
	f.yes = G.Button(f, CW, 42, "plain", 14)
	f.yes:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -340)
	f.yes:Set(L.ASK_YES)
	f.yes:Click(function() answer(true) end)
end, function() end }
