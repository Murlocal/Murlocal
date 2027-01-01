-- Warenkorb, Schätzungen und Bewertung der Angebote. Keine Fenster, keine Nachrichten.
local _, G = ...
G.MAX_LINES, G.MAX_QTY = 12, 4

local function find(spell) for i, c in ipairs(G.char.cart) do if c.s == spell then return c, i end end end
G.CartLine = find
function G.CartAdd(spell, full) -- dieselbe Auswahl noch einmal nimmt sie wieder heraus
	local c, i = find(spell)
	if c and c.f == full then table.remove(G.char.cart, i)
	elseif c then c.f = full
	elseif #G.char.cart >= G.MAX_LINES then G.Print(G.L.CART_FULL)
	else table.insert(G.char.cart, { s = spell, q = 1, f = full }) end
	G.ClearOffers()
	G.Fire("CHANGED")
end
-- Wer die Materialien stellt, gilt für die ganze Bestellung. Seelengebundenes kann nur der Verzauberer haben.
function G.WantFull(e) return not e.svc and (G.char.byThem or G.HasBoundMats(e)) and true or false end
function G.SetMats(them)
	G.char.byThem = them or nil
	for _, c in ipairs(G.char.cart) do c.f = G.WantFull(G.bySpell[c.s]) end
	G.ClearOffers()
	G.Fire("CHANGED")
end
-- Zwei Körbe: "ench" für Verzauberungen und Cooldowns, "svc" für Wasser, Kisten und Unterschriften
function G.UseCart(kind)
	local c = G.char
	local now = c.cartKind or "ench"
	if now == kind then return end
	c.carts = c.carts or {}
	c.carts[now], c.cart, c.cartKind = c.cart, c.carts[kind] or {}, kind
	c.carts[kind] = nil
	G.ClearOffers()
end
function G.CartSet(spell, n) -- feste Menge, 0 nimmt es heraus
	local c = find(spell)
	if not c and n > 0 then G.CartAdd(spell, G.WantFull(G.bySpell[spell])) c = find(spell) end
	if c then G.CartQty(spell, n - c.q) end
end
function G.CartQty(spell, d)
	local c, i = find(spell)
	if not c then return end
	c.q = math.min(G.bySpell[spell].max or G.MAX_QTY, c.q + d)
	if c.q < 1 then table.remove(G.char.cart, i) end
	G.ClearOffers()
	G.Fire("CHANGED")
end
function G.CartCount() local n = 0 for _, c in ipairs(G.char.cart) do n = n + c.q end return n end

-- niedrigster Tip, den wir für ein Rezept zuletzt gesehen haben (für "ab ..."), sonst 0
function G.TipSeen(spell) local t = G.db.tipSeen and G.db.tipSeen[spell] return t and time() - t.t < 7 * 86400 and t.p or 0 end
-- Schätzung einer Korbzeile; nil = unbekannt
function G.Estimate(c)
	local e = G.bySpell[c.s]
	local tip = G.TipSeen(c.s) * c.q
	if not c.f then return tip end
	local m = G.MatsCost(e, c.q)
	return m and m + tip or nil
end
function G.CartEstimate()
	local sum, unknown = 0, false
	for _, c in ipairs(G.char.cart) do
		local v = G.Estimate(c)
		if v then sum = sum + v else unknown = true end
	end
	return sum, unknown
end
-- Mats der Vollpreis-Zeilen: Liste der IDs, Alter des ältesten Preises (nil = nie geprüft)
function G.FullMats()
	local ids, seen, oldest, missing = {}, {}, 0, false
	for _, c in ipairs(G.char.cart) do
		if c.f then
			for _, m in ipairs(G.bySpell[c.s].mats) do
				if not seen[m.id] and not G.IsBound(m.id) then
					seen[m.id] = true
					ids[#ids + 1] = m.id
					local a = G.Age(m.id)
					if a then oldest = math.max(oldest, a) else missing = true end
				end
			end
		end
	end
	return ids, not missing and oldest or nil
end
-- true: Vollpreis darf bestellt werden (alles frisch und bekannt) oder es gibt keine Vollpreis-Zeile
function G.PricesOk()
	local ids, age = G.FullMats()
	if #ids == 0 then return true end
	if not age or age > G.FRESH then return false end
	for _, id in ipairs(ids) do if not G.db.prices[id].p then return false end end
	return true
end

---------------------------------------------------------------------------
-- Angebote an der Kasse
---------------------------------------------------------------------------
G.offers = {}
G.dry = {} -- könnten es, haben aber die Materialien für den Vollpreis nicht dabei
function G.ClearOffers() G.dry = {} G.offers, G.asked, G.pick, G.mine = {}, nil, nil, nil end
-- can[i], stock[i], tips[i] gehören zur Korbzeile i
-- Kein Platz in der Liste ist käuflich, die Regeln stehen offen hier: Preis, Sterne, ein Ausgleich für alle mit wenig Aufträgen und etwas Los.
G.NEWBIE = 10 -- bis zu so vielen Aufträgen gilt jemand als neu
function G.Luck(name) -- bis 3 % Los, je Suche und Anbieter fest, damit die Liste beim Nachfragen nicht springt
	if not G.asked then return 0 end
	local h, s = 7, name .. G.asked.id
	for i = 1, #s do h = (h * 131 + s:byte(i)) % 1000003 end
	return (h % 601) / 10000 - 0.03
end
function G.AddOffer(name, o, quiet)
	local basket, help = G.Basket()
	local total, can, stock, n = 0, 0, true, #basket
	local lines, learns = {}, false
	local fees, first, dry, over = 0, nil, false, nil
	for i, c in ipairs(basket) do
		local e, own = G.bySpell[c.s], nil
		if c.f and o.full then own = o.full[i] end
		local cap = G.CapOf(e)
		local fits = not cap or (o.tips[i] or 0) <= cap
		local fine, much = true, nil
		if own then fine, much = G.FullOk(e, own, o.tips[i] or 0, o.gift or o.happy or o.stampDue or o.ownDue) end
		if own == false or not fine then fits = false end -- sein Preis liegt zu weit neben dem Markt
		if o.can[i] and fits and c.f and not o.stock[i] then fits, dry = false, true end -- Vollpreis ohne Materialien: kann er gerade nicht
		if o.can[i] and fits then
			local tip = (o.tips[i] or 0) * c.q
			local mats = c.f and (own and own * c.q - tip or G.MatsCost(e, c.q)) or 0
			can = can + 1
			if much then over = math.max(over or 0, much) end
			if o.learn and o.learn[i] then learns = true end
			total = total + tip + (mats or 0)
			fees = fees + tip
			lines[#lines + 1] = { s = c.s, q = c.q, f = c.f, p = tip + (mats or 0) }
			if tip > 0 and not cap and not first then first = lines[#lines] end
			G.db.tipSeen = G.db.tipSeen or {}
			local seen = G.db.tipSeen[c.s]
			if not o.gift and (not seen or o.tips[i] <= seen.p or time() - seen.t > 86400) then G.db.tipSeen[c.s] = { p = o.tips[i], t = time() } end
		end
	end
	G.dry[name] = dry and can == 0 or nil
	if can == 0 then -- nichts dabei: gar nicht erst anzeigen
		for i, x in ipairs(G.offers) do if x.name == name then table.remove(G.offers, i) if G.pick == name then G.pick = nil end break end end
		G.Fire("CHANGED")
		return
	end
	local raised = first and o.min and o.min > fees and o.min < 1e8 and o.min or nil -- Mindestbetrag: der Rest kommt auf die erste Zeile mit Gebühr
	if raised then first.p, total = first.p + raised - fees, total + raised - fees end
	local r = (o.stars * o.votes + 4 * 5) / (o.votes + 5) -- wenige Stimmen zählen vorsichtig
	-- Fairness: wer länger keinen Auftrag hatte, rückt bei ähnlichem Preis nach vorn (bis 10 %)
	-- wer durch den Auftrag Skillpunkte bekommt, rückt ebenfalls vor (5 %)
	-- wer neu ist, bekommt einen Vorsprung (10 %), wer heute schon viel hatte, rückt nach hinten (1 % je Auftrag, höchstens 20 %)
	local c = G.db.crafters[name]
	local fresh, today = o.orders < G.NEWBIE, c and c.n or 0
	local fair = 0.1 * math.min(30, o.idle) / 30 + (learns and 0.15 or 0) + (fresh and 0.1 or 0) - math.min(0.2, today * 0.01) + G.Luck(name)
	local count = 0
	for _, l in ipairs(lines) do count = count + G.StepCount(l) end
	local new = { name = name, total = total, can = can, all = can == n, over = over, stock = stock, lines = lines, stars = o.stars, votes = o.votes,
		learns = learns, low = o.low, help = help, happy = o.happy, stampDue = o.stampDue, lang = o.lang, takesCard = o.takesCard, ownDue = o.ownDue, ownCard = o.ownCard, fav = G.db.fav and G.db.fav[name] or nil, title = o.title, level = o.level, orders = o.orders, customers = o.customers, extra = o.extra, rank = (total + 1000) * (1 + (5 - r) * 0.1 - fair),
		wait = o.wait, busy = o.wait > 0, takes = G.Duration(count, o.pace), min = raised, gift = o.gift, guess = o.guess, heard = o.heard, fresh = fresh }
	for i, x in ipairs(G.offers) do if x.name == name then G.offers[i] = new G.Fire("CHANGED") return end end
	table.insert(G.offers, new)
	if not quiet then G.Fire("CHANGED") end
end
function G.ToggleFav(name)
	G.db.fav = G.db.fav or {}
	G.db.fav[name] = not G.db.fav[name] or nil
	for _, o in ipairs(G.offers) do if o.name == name then o.fav = G.db.fav[name] end end
	G.Fire("CHANGED")
end
function G.DropOffer(name)
	for k, o in pairs(G.rides) do if o.name == name then G.rides[k] = nil if G.ride == k then G.ride = nil end end end
	for i, o in ipairs(G.offers) do if o.name == name then table.remove(G.offers, i) break end end G.pick = nil end
-- Gilde und Freundesliste: Das weiß der eigene Client, es wird dafür nichts gesendet
local guild, friends, guildRead, friendsRead = {}, {}, false, false
local function plain(name) return (name:gsub("%-.*", ""):lower()) end
local function put(set, name, online)
	name = G.Str(name) and plain(G.Str(name))
	if not name or name == "" then return end
	local state = G.Plain(online) == true and "online" or "offline"
	set[name] = state
	set["^" .. name:match("^%S*")] = state
end
local function find(set, name) -- wie G.SameName: Der Vorname allein zählt nur, wenn einer der beiden keinen Nachnamen kennt
	name = plain(name)
	local first = name:match("^%S*")
	return set[name] or name ~= first and set[first] or name == first and set["^" .. first] or nil
end
local function readGuild()
	guild, guildRead = {}, true
	if not (IsInGuild and IsInGuild()) or type(GetNumGuildMembers) ~= "function" or type(GetGuildRosterInfo) ~= "function" then return end
	local ok, n = pcall(GetNumGuildMembers)
	for i = 1, math.min(1000, ok and G.Num(n) or 0) do
		local r = { pcall(GetGuildRosterInfo, i) }
		if r[1] then put(guild, r[2], r[10]) end
	end
end
local function readFriends() -- Charakterfreunde und Battle.net-Freunde, die gerade in WoW sind
	friends, friendsRead = {}, true
	local F, B = C_FriendList, C_BattleNet
	if F and F.GetNumFriends and F.GetFriendInfoByIndex then
		local ok, n = pcall(F.GetNumFriends)
		for i = 1, math.min(200, ok and G.Num(n) or 0) do
			local got, r = pcall(F.GetFriendInfoByIndex, i)
			if got and type(r) == "table" then put(friends, r.name, r.connected) end
		end
	end
	if B and BNGetNumFriends and B.GetFriendNumGameAccounts and B.GetFriendGameAccountInfo then
		local ok, n = pcall(BNGetNumFriends)
		for i = 1, math.min(400, ok and G.Num(n) or 0) do
			local got, m = pcall(B.GetFriendNumGameAccounts, i)
			for k = 1, math.min(8, got and G.Num(m) or 0) do
				local fine, r = pcall(B.GetFriendGameAccountInfo, i, k)
				if fine and type(r) == "table" and G.Str(r.clientProgram) == "WoW" then put(friends, r.characterName, true) end
			end
		end
	end
end
local function askRoster()
	if IsInGuild and IsInGuild() then pcall(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster) else guild = {} end
	if C_FriendList and C_FriendList.ShowFriends then pcall(C_FriendList.ShowFriends) end
end
G.On("GUILD_ROSTER_UPDATE", function() guildRead = false end)
for _, e in ipairs({ "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_LIST_SIZE_CHANGED" }) do G.On(e, function() friendsRead = false end) end
G.On("PLAYER_GUILD_UPDATE", function() guildRead = false G.After(3, askRoster) end)
G.On("PLAYER_ENTERING_WORLD", function() G.After(7, askRoster) end)
function G.InGuild(name) if not guildRead then readGuild() end return find(guild, name) ~= nil end
function G.IsFriend(name) if not friendsRead then readFriends() end return find(friends, name) ~= nil end
function G.IsOnline(name) return G.InGuild(name) and find(guild, name) == "online" or G.IsFriend(name) and find(friends, name) == "online" end
-- Reihenfolge überall: 3 Gilde, 2 Freunde, 1 Lieblinge, 0 alle anderen
function G.Tier(name) return G.InGuild(name) and 3 or (G.IsFriend(name) or G.Contact and G.Contact(name)) and 2 or G.db.fav and G.db.fav[name] and 1 or 0 end
function G.Close(name) return G.InGuild(name) or G.IsFriend(name) or false end -- Gilde und Freunde bewerten sich nicht

-- Zuerst alle, die dieselbe Sprache sprechen. Zweiter Wert: so viele mit anderer Sprache sind ausgeblendet, weil jemand mit der
-- eigenen Sprache frei ist und alles kann. all = trotzdem alle zeigen.
function G.SortedOffers(cheapest, all)
	local mine, other, good = {}, {}, false
	for _, o in ipairs(G.RankedOffers(cheapest)) do
		if G.Foreign(o.lang) and G.Tier(o.name) == 0 then other[#other + 1] = o
		else mine[#mine + 1] = o good = good or o.all and o.stock and not o.busy end
	end
	if good and not all then return mine, #other end
	for _, o in ipairs(other) do mine[#mine + 1] = o end
	return mine, 0
end
function G.RankedOffers(cheapest)
	local t = {}
	local top, tops = {}, 0
	for i, o in ipairs(G.offers) do t[i], top[o] = o, G.Tier(o.name) if cheapest and top[o] == 1 then top[o] = 0 end if top[o] > 0 then tops = tops + 1 end end
	table.sort(t, function(a, b)
		if top[a] ~= top[b] then return top[a] > top[b] end -- Gilde, Freunde, Lieblinge (die beim Günstigsten nach Preis)
		if a.help and not cheapest and (a.low and true) ~= (b.low and true) then return a.low == true end -- Help another guy: Lehrlinge zuerst
		if a.busy ~= b.busy then return b.busy end -- wer frei ist, steht oben
		if a.can ~= b.can then return a.can > b.can end
		if a.stock ~= b.stock then return a.stock end
		local x, y = cheapest and a.total or a.rank, cheapest and b.total or b.rank
		if x ~= y then return x < y end
		if a.customers ~= b.customers then return a.customers > b.customers end
		return a.name < b.name
	end)
	-- Platz für Neue: Steht unter den ersten drei niemand Neues, rückt der beste auf Platz drei. Er muss frei sein, genauso viel können
	-- und darf höchstens ein Viertel teurer sein als der erste. Gilt nicht bei "Günstigste".
	-- Lieblinge und Gilde stehen davor und zählen dabei nicht mit.
	local a, b, c = t[tops + 1], t[tops + 2], t[tops + 3]
	if not cheapest and c and not (a.fresh or b.fresh or c.fresh) then
		for i = tops + 4, #t do
			local o = t[i]
			if o.fresh and not o.busy and o.stock and o.can == a.can and o.total <= a.total * 1.25 + 100 then table.insert(t, tops + 3, table.remove(t, i)) break end
		end
	end
	return t
end

---------------------------------------------------------------------------
-- Werkstatt
---------------------------------------------------------------------------
-- Höchstpreise fürs Reisen: ein Portal 2 Gold, eine Beschwörung 3 Gold. Der Kunde prüft das auch, Teureres taucht nicht auf.
G.CAP = { Portal = 100000, Summon = 100000 }
function G.CapOf(e) return e and e.svc and G.CAP[e.slot] or nil end
function G.FeeKey(spell) local e = G.bySpell[spell] return e and e.fee or spell end -- Wasser und Brot, Kisten: eine Gebühr für alle Stufen
function G.Tip(spell) -- Lehrer-Verzauberungen haben keinen eigenen Preis, sie laufen zum Standard
	local e = G.bySpell[spell]
	local tip, cap = e and e.trainer and G.char.defTip or not (e and e.trainer) and G.char.tips[G.FeeKey(spell)] or G.char.defTip or 0, G.CapOf(e)
	return cap and math.min(cap, tip) or tip
end
local function off(spell) local e = G.bySpell[spell] if e and e.trainer then return G.char.noTrainer end return G.char.off[G.FeeKey(spell)] end
function G.Willing(spell) return G.char.known[spell] and not off(spell) and G.OffersArea(G.AreaOf(G.bySpell[spell])) or false end
function G.Offers(spell) return G.Willing(spell) and (spell ~= G.SUMMON or G.CanSummon()) and (not G.bySpell[spell].cd or G.CdReady(G.bySpell[spell])) or false end -- Abklingzeit läuft: gerade nicht
-- Dauer: 2 Minuten fürs Treffen, 30 Sekunden pro Verzauberung, mal eigenes Tempo aus den letzten Aufträgen
function G.Duration(count, pace) return (120 + 30 * count) * (pace or 1) end
local function progress(o)
	local all, done = 0, 0
	for _, l in ipairs(o.lines) do all = all + G.StepCount(l) end
	for _ in pairs(o.done or {}) do done = done + 1 end
	return all, done
end
G.Progress = progress
function G.WaitTime() -- Sekunden, bis ich wieder frei bin; 0 = frei
	local o = G.char.order
	if not o then return G.request and 60 or 0 end
	local all, done = progress(o)
	return math.max(60, G.Duration(all, G.char.pace) - (time() - o.t), 30 * (all - done))
end
function G.LearnPace(o) -- nach einem erledigten Auftrag als Verkäufer
	local all, done = progress(o)
	if o.role ~= "seller" or done < all then return end
	local new = math.max(0.5, math.min(3, (time() - o.t) / G.Duration(all, 1)))
	G.char.pace = (G.char.pace or 1) * 0.7 + new * 0.3
end
function G.Away()
	if G.away then return true end
	local ok, v = pcall(UnitIsAFK, "player")
	return ok and G.Plain(v) == true
end
function G.KnownCount() -- Wasser und Brot oder Kisten zählen je einmal, egal wie viele Stufen
	local n, seen = 0, {}
	for spell in pairs(G.char.known) do
		local key = G.FeeKey(spell)
		if G.bySpell[spell] and G.Willing(spell) and not seen[key] then seen[key] = true n = n + 1 end
	end
	return n
end
function G.AvgExtra() local s = G.char.stats return s.orders > 0 and math.floor(s.extra / s.orders) or 0 end
function G.Stars() local s = G.char.stats return s.votes > 0 and s.stars / s.votes or 0 end
function G.Customers() local n = 0 for _ in pairs(G.char.stats.customers) do n = n + 1 end return n end

local function setKnown(got) -- Dienste stehen in derselben Liste und bleiben unberührt
	for _, e in ipairs(G.byIndex) do G.char.known[e.spell] = got[e.spell] end
end
-- Eigene Rezepte aus dem Berufsfenster lesen (nie aus dem eines anderen Spielers)
local lastLearn = -10
local function learn()
	local T = C_TradeSkillUI
	if not T or not T.GetRecipeInfo or GetTime() - lastLearn < 1 then return end
	for _, fn in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do
		if T[fn] then local ok, v = pcall(T[fn]) if ok and G.Plain(v) then return end end
	end
	lastLearn = GetTime()
	local got = {}
	for _, e in ipairs(G.byIndex) do
		local ok, info = pcall(T.GetRecipeInfo, e.spell)
		if ok and type(info) == "table" and G.Plain(info.learned) == true then got[e.spell] = true end
	end
	if next(got) then
		setKnown(got)
		G.Fire("CHANGED")
	end
end
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED" }) do G.On(e, function() G.After(0.3, learn) end) end
-- Ohne Fenster: ein gelerntes Rezept ist im Client ein bekannter Zauber
G.On("PLAYER_ENTERING_WORLD", function()
	G.After(4, function()
		local known = IsPlayerSpell or C_SpellBook and C_SpellBook.IsSpellKnown
		if not known then return end
		local got = {}
		for _, e in ipairs(G.byIndex) do
			local ok, v = pcall(known, e.spell)
			if ok and G.Plain(v) == true then got[e.spell] = true end
		end
		if next(got) then setKnown(got) G.Fire("CHANGED") end
	end)
end)
