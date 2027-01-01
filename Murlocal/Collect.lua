-- Rezepte sammeln: Beim Öffnen eines eigenen Berufsfensters merkt sich Murlocal alle Rezepte des Berufs (auch nicht gelernte)
-- mit Mats. Daraus entsteht die Rezeptliste für weitere Berufe. Es wird nur auf diesem Rechner gespeichert, nichts gesendet.
local _, G = ...
local L = G.L
local FORMAT = 1
local function safe(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	if ok then return G.Plain(v) end
end
local busy
local function collect()
	busy = false
	local T = C_TradeSkillUI
	if not T or not T.GetAllRecipeIDs or not G.db then return end
	for _, fn in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do if safe(T[fn]) then return end end
	local info, ids = safe(T.GetBaseProfessionInfo), safe(T.GetAllRecipeIDs)
	local prof = type(info) == "table" and G.Num(info.professionID)
	if not prof or prof == 0 or type(ids) ~= "table" or #ids == 0 then return end
	local build = GetBuildInfo and select(2, GetBuildInfo()) or "?"
	G.db.scan = G.db.scan or {}
	local old = G.db.scan[prof]
	if old and old.build == build and old.format == FORMAT and #old.r >= #ids and old.lang == GetLocale() then return end
	local out, holes = {}, 0
	for _, id in ipairs(ids) do
		local r, s = safe(T.GetRecipeInfo, id), safe(T.GetRecipeSchematic, id, false)
		if type(r) == "table" and type(s) == "table" then
			local mats = {}
			for _, slot in ipairs(s.reagentSlotSchematics or {}) do
				local g = type(slot.reagents) == "table" and slot.reagents[1]
				if g and G.Num(g.itemID) then mats[#mats + 1] = g.itemID .. ":" .. (G.Num(slot.quantityRequired) or 1) end
			end
			if #mats == 0 then holes = holes + 1 end
			local cat = safe(T.GetCategoryInfo, r.categoryID)
			-- Zauber | Name | Ergebnis | Menge | Gruppe | Fertigkeit | Mats
			out[#out + 1] = table.concat({ id, G.Clean(G.Str(r.name) or ""), G.Num(s.outputItemID) or 0, G.Num(s.quantityMin) or 1,
				G.Clean(type(cat) == "table" and G.Str(cat.name) or ""), G.Num(r.maxTrivialLevel) or 0, table.concat(mats, ",") }, "|")
		end
	end
	if #out == 0 then return end
	G.db.scan[prof] = { name = G.Str(info.professionName) or "?", build = build, lang = GetLocale(), format = FORMAT, t = time(), holes = holes, r = out }
	G.Print(L.COLLECTED:format(G.db.scan[prof].name, #out))
end
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE" }) do
	G.On(e, function() if not busy then busy = true G.After(1.5, collect) end end)
end
function G.ScanReport()
	local n = 0
	for _, s in pairs(G.db.scan or {}) do n = n + 1 G.Print(s.name .. ": " .. #s.r) end
	if n == 0 then G.Print(L.COLLECT_NONE) end
end
