-- Alles, was sich mit dem Spiel ändert. ALLE PAAR WOCHEN PRÜFEN, danach G.META_DATE anpassen.
--   1. Gewichte:   https://wowhandbook.com/classes/<klasse>/stat-priority/
--   2. Rezepte:    https://www.wowhead.com/forever/items/recipes/enchanting (neue unten an Data.lua anhängen)
--   3. Nicht erhältlich: Liste HIDDEN unten
local _, G = ...
G.META_DATE = "2026-12-29"

-- Wert je Punkt, bei crit/dodge/block/haste je 1 %, bei wdmg je 1 Waffen-DPS.
-- Tempo steht nicht in der Quelle und ist geschätzt, Rüstung ebenso.
local W = {
	WARRIOR = {
		{ crit = 27.8, str = 2.2, agi = 1.54, sta = 0.4, wdmg = 14, haste = 12 },
		{ crit = 33, str = 2.2, agi = 1.65, sta = 0.4, wdmg = 14, haste = 14 },
		{ crit = 14.12, dodge = 4.35, def = 1.5, block = 1.5, str = 1.08, sta = 1, agi = 0.92, wdmg = 7.56, armor = 0.05, haste = 6 },
	},
	PALADIN = {
		{ crit = 26.7, mp5 = 2.9, int = 2.8, heal = 1, spi = 0.62, sta = 0.1, haste = 5 },
		{ dodge = 4.35, block = 2, sp = 2, holy = 2, def = 1.5, str = 1.08, sta = 1, agi = 0.92, wdmg = 7.56, armor = 0.05, haste = 3 },
		{ crit = 37.5, str = 2.42, sp = 1.97, agi = 1.95, holy = 1.81, int = 1.52, sta = 0.4, fire = 0.16, wdmg = 14, haste = 12 },
	},
	HUNTER = {
		{ crit = 38.1, agi = 3, int = 1.32, mp5 = 0.8, sta = 0.4, wdmg = 0.5, haste = 12 }, -- Waffen-DPS der Quelle meint die Fernkampfwaffe
		{ crit = 38.6, agi = 3, int = 1.47, mp5 = 1, sta = 0.4, wdmg = 0.5, haste = 12 },
		{ crit = 26.9, agi = 2.46, mp5 = 1.76, int = 1.63, str = 0.61, sta = 0.4, wdmg = 2, haste = 10 },
	},
	ROGUE = {
		{ crit = 24, agi = 2.01, str = 1.1, sta = 0.4, wdmg = 8, haste = 10, stealth = 1 },
		{ crit = 20.2, agi = 1.87, str = 1.1, sta = 0.4, wdmg = 14, haste = 12, stealth = 1 },
		{ crit = 19.6, agi = 1.85, str = 1.1, sta = 0.4, wdmg = 8.5, haste = 10, stealth = 1 },
	},
	PRIEST = {
		{ crit = 9.8, int = 1.47, mp5 = 1.37, heal = 1, spi = 0.95, sta = 0.1, haste = 5 },
		{ crit = 6.8, int = 1.47, mp5 = 1.37, heal = 1, spi = 0.95, sta = 0.1, haste = 5 },
		{ crit = 13.6, sp = 1, shadow = 1, int = 0.27, sta = 0.15, spi = 0.05, haste = 7 },
	},
	SHAMAN = {
		{ crit = 8.2, sp = 1, nature = 0.89, int = 0.16, fire = 0.11, sta = 0.1, haste = 7 },
		{ crit = 43, int = 2.25, str = 2.2, agi = 1.7, sp = 1.6, nature = 0.96, fire = 0.64, sta = 0.4, wdmg = 14, haste = 14 },
		{ crit = 5.8, mp5 = 1.79, int = 1.51, heal = 1, spi = 0.72, sta = 0.1, haste = 5 },
	},
	MAGE = {
		{ crit = 11.8, mp5 = 1.15, int = 1.11, sp = 1, spi = 0.99, arcane = 0.56, fire = 0.44, sta = 0.15, haste = 8 },
		{ crit = 10.7, sp = 1, fire = 0.87, int = 0.46, mp5 = 0.31, spi = 0.24, sta = 0.15, arcane = 0.13, haste = 8 },
		{ crit = 8.9, sp = 1, frost = 0.82, int = 0.18, arcane = 0.18, sta = 0.15, haste = 8 },
	},
	WARLOCK = {
		{ crit = 10.9, sp = 1, shadow = 0.9, int = 0.36, mp5 = 0.35, sta = 0.15, spi = 0.13, fire = 0.1, haste = 6 },
		{ crit = 9.1, sp = 1, shadow = 0.82, int = 0.36, mp5 = 0.29, fire = 0.18, sta = 0.15, spi = 0.1, haste = 7 },
		{ crit = 10, sp = 1, shadow = 0.79, int = 0.32, mp5 = 0.3, fire = 0.21, sta = 0.15, spi = 0.12, haste = 7 },
	},
	DRUID = {
		{ crit = 9.1, sp = 1, arcane = 0.65, nature = 0.35, int = 0.2, sta = 0.15, haste = 7 },
		{ crit = 29.2, agi = 2.7, str = 2.42, sta = 0.4, haste = 10 }, -- Katze; Waffenschaden-Verzauberungen wirken in Gestalt nicht wie bei Waffen
		{ crit = 7.6, mp5 = 2.33, int = 1.59, spi = 1.26, heal = 1, sta = 0.1, haste = 5 },
		{ crit = 14.12, dodge = 4.35, def = 1.5, str = 1.08, sta = 1, agi = 0.98, armor = 0.1, haste = 5 }, -- 4 = Bär, nur von Hand wählbar
	},
}
G.WEIGHTS = W

-- NICHT hier eintragen: 22749 Zaubermacht und 22750 Heilkraft, die droppen in Forever in Hyjal und den Barrow Deeps (Wowhead, 31.12.2026).
-- Bei Raid-Rezepten immer die Wowhead-Seite der Formel prüfen, viele Datenbanken zeigen noch Classic-Quellen.
-- Im Spiel vorhanden, aber derzeit nicht zu bekommen (Stand siehe oben).
-- Sobald ein eigener Charakter oder zwei Handwerker ein Rezept können, erscheint es von selbst.
G.HIDDEN = {
	[25072] = "AQ", [25073] = "AQ", [25074] = "AQ", [25078] = "AQ", [25079] = "AQ", [25080] = "AQ", -- Handschuhe: Ahn'Qiraj
	[25083] = "AQ", [25084] = "AQ", [25086] = "AQ", -- Umhang: Verstohlenheit, Feingefühl, Ausweichen
	[23799] = "TB", [23803] = "TB", [23804] = "TB", -- Thoriumbruderschaft: Händler Lokhtos fehlt noch im Spiel (von Simon am 31.12.2026 bestätigt)
}

-- Verzauberungen mit Zufallseffekt, umgerechnet auf Durchschnittswerte (geschätzt)
G.PROCS = {
	[20034] = { str = 28 }, [13898] = { wdmg = 1.8 }, [20032] = { wdmg = 1.5 }, [20033] = { wdmg = 0.8 }, [20029] = { wdmg = 0.4 }, [13915] = { wdmg = 0.3 },
	[7786] = { wdmg = 0.1 }, [13653] = { wdmg = 0.2 }, [13655] = { wdmg = 0.2 },
	[1248757] = { mp5 = 3 }, [1248760] = { sta = 6 }, [1248805] = { scrit = 1.5 },
	[7426] = { def = 0.3 }, [13538] = { def = 0.6 }, [1249071] = { def = 2 }, [25084] = { stealth = 0 },
}
