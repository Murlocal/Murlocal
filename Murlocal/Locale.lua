-- Texte: Englisch ist die Grundlage, Deutsch ersetzt sie auf deutschen Clients.
local _, G = ...
local EN = {
	SHOP = "Shop", CART = "Cart", ORDERS = "Orders", WORKSHOP = "Workshop", SETTINGS = "Settings",
	ALL = "All recipes", SEARCH = "Search",
	BACK = "Back",
	
	OWN = "Materials + fee", FULL = "Full price", FROM = "from %s", CA = "ca. %s", UNKNOWN = "unknown", 
	MATS = "Materials", HAVE_MATS = "You have all materials", MISSING_MATS = "Materials missing",
	BOUND = "Soulbound materials: only from the crafter", EMPTY_LIST = "No recipe found",
	CART_EMPTY = "Your cart is empty", CART_HINT = "Pick your enchants first.", FIND_ENCH = "Pick enchants", 
	PRICES_FRESH = "Material prices %d min old", PRICES_LEFT = "Full price possible for %d more min", PRICES_OLD = "Material prices needed",
	PRICES_OLD_HINT = "Max. 10 min old for full price", CHECK = "Check", CHECK_AT_AH = "Open the auction house first.",
	SCANNING = "Checking %d of %d", ESTIMATE = "Estimate for %d", ESTIMATE_HINT = "The exact price depends on the rarity fee.",
	WHO = "Who should do it?", ACTIVE_IN = "%d sellers active in %s", SEARCHING = "Searching sellers in %s...",
	NOBODY = "Nobody answered", NOBODY_HINT = "No matching seller with Murlocal in this city right now.", AGAIN = "Search again",
	NOT_CITY = "Go to a capital city of your faction first.", BEST = "Recommended", CHEAPEST = "Cheapest",
	CAN_ALL = "Can do all %d", CAN_SOME = "Can do %d of %d", NO_STOCK = "Lacks materials for full price", NEW = "New, no ratings yet", SELLER_LINE = "%s stars, %d orders, %d customers",
	DESIGN = "Design", CHOOSE = "Choose", CHOSEN_ONE = "Selected",
	THEME_SHOP = "Mail Order", THEME_NIGHT = "Night Delivery", THEME_GNOME = "Gnomeregan", THEME_STEEL = "Steel", THEME_GOLD = "Gold Bar", THEME_STORMWIND = "Stormwind", THEME_ORGRIMMAR = "Orgrimmar", THEME_FORGE = "Ironforge", THEME_PARCHMENT = "Quest Log", THEME_WINTER = "Winter Veil",
	BEAR = "Bear", META = "Values as of %s.",
	WHAT = "What do you need?", CAT_ench = "Enchanting", CAT_Portal = "Portals", CAT_Food = "Water & bread", CAT_Lock = "Lockpicking", N_RECIPES = "%d recipes", 
	SUB_Lock = "Opened by a rogue", HOME = "All categories", SLOT_Portal = "Portal", SLOT_Food = "Mage", SLOT_Lock = "Lock",
	
	SVC_PORTAL_SUB = "The mage invites you", FIXED = "Service", LEVEL = "level %d", 
	HINT_Lock = "The box goes into the slot \"{slot}\". It stays yours.", HINT_Portal = "Pay in the trade, then click the portal. You must be in the group.", HINT_Food = "The mage puts everything into the trade.",
	COLLECTED = "%s: %d recipes saved.", COLLECT_NONE = "Open your profession windows to collect recipes.",
	CAT_Cool = "Cooldowns", SLOT_Cool = "Cooldown", SVC_COOL = "Crafter with a free cooldown", SVC_SALT = "Refined Deeprock Salt", SUB_Cool = "Transmutes, Mooncloth",
	COOL_HINT = "You bring the materials, the crafter uses his cooldown for you.", COOL_NOW = "Ready now", COOL_NOT = "Nobody free here right now", COOL_LOOK = "Looking for crafters ...", COOL_N = "%d crafters free", COOL_1 = "1 crafter free", COOL_WELL = "%s, needs a moonwell",
	COOL_PAY = "Your materials first, %s on pickup", COOL_GET = "Materials first, %s on handover", CD_FREE = "Ready", CD_LEFT = "Ready in %s", CD_UNKNOWN = "Open your profession window once", COOL_OFFER = "Offer my cooldowns", COOL_OFFER_S = "Only visible while a cooldown is ready",
	HINT_Cool = "First trade: give the materials. Second trade: you get the result and pay.",
	SLOT_Sign = "Guild", SVC_MAGE = "From a mage", SVC_PRIEST = "From a priest", SVC_DRUID = "From a druid", SVC_WARLOCK = "From a warlock",
	
	
	AREAS = "Categories", 
	NOTHING_OFFERED = "You offer nothing right now", NOTHING_HINT = "What your character can offer shows up here.",
	KNOWN_AWAY = "Players who can do this: %d. None of them is free here right now.", B_FRESH = "New here", SEEN = "Seen %d min ago", ASKING = "Asking %s ...", MORE_50 = "Show %d more", HERE_N = "%d here", ONLINE = "You speak: %s", ONLINE_S = "Taken from \"Preferred Online Language\" in the game options. Sellers with the same language come first.", OTHER_LANG = "Show %d in other languages", OTHER_HEAD = "Other languages", LANG = "Language", LANG_AUTO = "Automatic (%s)", LANG_HINT = "Recipes and professions always keep the names from your game. Changing this reloads the interface.", VERSION = "Version %s", SYSTEM = "System", SELL = "Selling",
	GO_HOME = "Start page", SIZE = "Phone size", SIZE_small = "Small", SIZE_normal = "Normal", SIZE_big = "Large", 	TOP_SET = "Always on top", TOP_SET_S = "Above all, except game questions",
		BUFF_DO = "Buff", BUFF_MISSING = "Missing: %s", BUFF_SET = "Buff after a trade", BUFF_SET_HINT = "Offers a button if the buff is missing",
	BUFF_THANKS = "Buff & thank", THANKS_DO = "Say thanks", THANKS_SET = "Thank after an order", 
	TAB_HOME = "Home", TAGLINE = "Mrglglgl! Help is around the corner.", INTRO = "Start animation", INTRO_S = "Once after logging in", SOUND = "Murloc sound", SOUND_S = "At the start and for new orders", MOVED = "Your data was taken over. Once you logged in with all characters, delete the old folder Gnomazon.", THEME_LAGOON = "Murloc Coast",
	CAT_Summon = "Summons", SLOT_Summon = "Summon", HINT_Summon = "Join the group, accept the summon and pay in the trade once you arrive.", SVC_SUMMON_SUB = "Summon to the warlock", HAPPY_ench = "Achievements Happy Hour", HAPPY_travel = "Travel Happy Hour", HAPPY_ench_S = "From %s, all achievements count double", HAPPY_travel_S = "From %s, portals and summons half price", HAPPY_IN = "in %s", FULL_BAD = "%s: your price %s is hidden from customers. Recommended: at least %s, average %s, at most %s.", FULL_BAD_N = "%d of your prices are more than 30%% off the market and hidden. Please adjust them in the workshop.", FULL_HINT = "Your price including your materials. Empty = market price. More than 30%% off is not shown to customers.", BAND = "%s - %s, avg %s", BAND_NONE = "No market price yet", TAB_FEE = "Their materials", TAB_FULL = "My materials", TAUGHT = "Trainer enchants", TAUGHT_S = "All at the fee above", CAP_HIT = "At most %s is allowed here.", CAP_S = "At most %s", HELP_OUT_S = "Small enchants to learners, big ones to masters", HELP_PART = "Part 1: %d of %d, learners first", HELP_NEXT = "Thanks for helping! Now find a seller for the rest of your cart.", FEAT_sidekick = "Help another guy", FEAT_sidekick_S = "Small enchants ordered from learners", FEAT_Summon = "Shard collector", FEAT_Summon_S = "Customers summoned", SUMMON_DO = "Summon", SUMMON_READY = "Two helpers are there", SUMMON_NEED = "%d of 2 helpers in the group", SUMMON_A = "Warlocks, for players outside the cities", PORT_A = "Mages in your zone", RIDE_SEARCH = "Where to?", RIDE_READY = "Ready to go", RIDE_FREE = "Free, needs helpers", RIDE_FRIENDS = "Guild and friends", RIDE_LOOK = "Looking for warlocks...", RIDE_NONE = "No warlock found", RIDE_NONE_S = "Nobody offers a summon right now.", RIDE_MORE = "Show more", RIDE_N = "%d warlocks", RIDE_PICK = "Pick a warlock", RIDE_GO = "To %s for %s", RIDE_HINT = "You pay after you arrive, in the normal trade.", SOON = "Coming soon", NEW_SHORT = "New",
	TS_INVITED = "Invited, waiting for them to join", TS_JOIN = "Accept the group invite", TS_ACCEPT = "Accept the summon when it appears", TS_GET = "You get %s", TS_PUT = "Put in %s, plus a tip if you like", TS_COMING = "Customer is on the way to you", TS_GO = "Go to the mage", TS_THROUGH = "Paid! Click the portal when it opens", TS_OPENED = "Portal is open", TRADE_NOW = "Trade now", DONE = "Done", PORTAL_DO = "Portal", TO = "To %s", RIDE_WHERE = "Summon me", PORT_WHERE = "Mages near you", RIDE_CITY = "You are in a capital city", RIDE_CITY_S = "Use the mage portals here. Summons are for players outside the cities.", PORT_LOOK = "Looking for mages...", PORT_NONE = "No mage found", PORT_NONE_S = "Nobody offers a portal in this zone right now.", PORT_N = "%d mages", PORT_PICK = "Pick a portal", PORT_HINT = "You pay first, then the mage opens the portal.",
	TIP_SAY = "And thanks for the %s tip!", TIP_GOT = "Tip: %s",
	TIP_GAVE = "I added a %s tip.",
	PL_BUY = "Your materials + %s rarity fee", PL_SELL = "Buyer's materials + %s rarity fee", PL_FULL = "Enchanter's materials incl. rarity fee: %s", PL_MIX = "Partly your, partly the enchanter's materials: %s", TS_LAYER = "Other layer, wait a moment",
	DRY = "No enchanter with materials online", DRY_SEARCH = "Searching for one with materials...", DRY_S = "%d can do it but lack the materials right now.", DRY_OWN = "Order with my own materials",
	CHECK_ALL = "Check prices", RARE_FILL = "Fill in by rarity", RARE_DONE = "%d rarity fees filled in.", RARE_OPEN = "%d formulas have no price yet: check prices at the auction house.", RARE_TIP = "by rarity", RARE_UNKNOWN = "formula price unknown", UP_OFF = "Off", UP_HINT = "Market price plus %d%%, rounded. Prices you type in yourself stay as they are.", OVER = "%d%% above market price", OVER_WARN = "Careful: %s is %d%% above the market price.", OVER_OLD = "This seller looks expensive, but your prices are old. Please check prices.", OVER_GO = "Order anyway for %s",
	CONTACTS = "Contacts",
	CONTACT_NAME = "Name",
	CONTACT_ADD = "Add",
	CONTACT_SAVE = "Save as contact",
	CONTACT_NONE = "No contacts yet",
	CONTACT_HOW = "Right-click a player or a name in chat, type a name, or target someone and press Add.",
	CONTACT_ADDED = "%s is now in your contacts.",
	CONTACT_GONE = "%s was removed from your contacts.",
	CONTACT_UNKNOWN = "Class and level unknown",
	CONTACT_NOTE = "Your note",
	CONTACT_DEL = "Remove contact",
	SEEN_AGO = "last seen %s ago",
	AGO = "%s ago",
	ONLINE_NOW = "Online",
	GREY = "Offline or unknown",
	GREY_HINT = "Grey: offline or unknown. Only players with Murlocal who allow it can show green.",
	VISIBLE = "Show others that I'm online",
	VISIBLE_S = "Only online, never your location",
	ASK_VISIBLE = "May others see that you are online?",
	ASK_VISIBLE_S = "Players who saved you as a contact would see a green dot, plus class and level. Never where you are. You can change this any time under Settings, Private.",
	ASK_NO = "No, stay hidden",
	ASK_YES = "Yes, show it",
	MENU_ADD = "Add to Murlocal contacts",
	MENU_REMOVE = "Remove from Murlocal contacts",
	MENU_OPEN = "Open contact",
	MESSAGES = "Messages",
	MSG_WRITE = "Message",
	MSG_HINT = "Write a message",
	MSG_SEND = "Send",
	MSG_YOU = "You:",
	MSG_NONE = "No messages yet",
	MSG_NONE_S = "Whispers show up here, in addition to the normal chat.",
	MSG_EMPTY = "Nothing written yet",
	MSG_DEL = "Delete chat",
	MSG_ON = "Whispers on the phone",
	MSG_ON_S = "The normal chat stays as it is",
	MSG_KEEP = "Keep chats after logout",
	MSG_KEEP_S = "Only on this PC, 50 per person",
	MSG_OFF = "Messages are switched off",
	MSG_LOCKED = "The game blocks addon chat right now, for example in a boss fight.",
	MSG_LONG = "Too long: at most 255 characters.",
	INVITE = "Invite to group",
	SURE = "Sure? Click again",
	NOTEBOOK = "Notebook",
	NOTE_NEW = "New note",
	
	NOTE_NONE = "Nothing written yet",
	NOTE_NONE_S = "Write down whatever you like. Only you can see it.",
	NOTE_TITLE = "Title",
	NOTE_DEL = "Delete note",
	CAMERA = "Take a screenshot",
	CAM_COMBAT = "No photos in combat.",
	ORDER_RUNNING = "Order running, tap to open",
	ORDER_WAITING = "Waiting for the answer",
	BUY = "Buy",
	BUY_TITLE = "Buy materials",
	BUY_MISSING = "Missing materials: %d",
	BUY_NOPRICE = "Price partly unknown",
	BUY_SUM = "About %s in total",
	BUY_HAVE = "You have %d of %d",
	BUY_BOUND = "Soulbound, cannot be bought",
	BUY_SKIPPED = "Skipped",
	BUY_ASK = "%dx %s: get price",
	BUY_WAIT = "Asking for the price ...",
	BUY_NOW = "Buy for %s",
	BUY_BUYING = "Buying ...",
	BUY_DONE = "You have everything",
	BUY_MAIL = "Bought items may still be in your mailbox.",
	BUY_FAILED = "That did not work. Nothing was bought.",
	BUY_NONE = "Not enough in the auction house right now.",
	BUY_NOANSWER = "No answer from the auction house. Check your bags and mail before trying again.",
	SKIP = "Skip",
	CHECKOUT_BACK = "Back to the cart",
	GOLD_SHORT = "You are %s short.",
	GOLD_WARN = "With the missing materials you are about %s short.",
	
	
	SUG_SECOND = "Second best",
	SUG_SECOND_N = "Second best (%d%%)",
	SUG_TWO = "Second best and best value (%d%%)",
	STEP_1 = "What?", STEP_3 = "Who?", GEAR_TITLE = "Your gear",
	NO_GEAR = "No gear equipped", ST_MISS = "missing",
	ST_DONE = "done", ST_PICK = "selected", SHOW_ALL = "Show all",
	NEXT_N = "Continue (%d selected)", PICK_FIRST = "Pick something first", NEXT = "Continue", MATS_Q = "Who brings the materials?",
	MATS_ME = "I do", MATS_ME_S = "You pay only the rarity fee", MATS_THEM = "The enchanter", MATS_THEM_S = "Full price, everything included",
	MATS_BOUND = "Soulbound: comes from them", MATS_LIST = "You still need", MATS_ALL = "You have all the materials", YOUR_PICK = "Your selection",
	FOOD_BEST = "Best for level %d, per 20", FOOD_FROM = "From level %d, per 20", OTHER_TIERS = "Other levels",
	SVC_BOX = "Lockbox, skill %d", BOX_NEED = "Needs lockpicking %d", NO_BOXES = "No lockboxes in your bags",
	FIND = "Find providers", SVC_HINT = "Priced per stack or box, shown before you order.", CASTS = "Cast %d times", SEC_phone = "Phone",
	SEC_me = "My character", SEC_sell = "Selling", SEC_priv = "Private", ADJUST = "Adjust values",
	FREE_FOR = "Free of charge for", FRIENDS = "Friends", PER_STACK = "Per stack (20)",
	PER_BOX = "Per box",
	STD_FEE = "Standard fee",
	ENCH_HINT = "An enchanter too? Open your enchanting window once.",
	RARE_NONE = "Nothing to fill in: you set every fee yourself. Clear a field to include it again.",
	RARE_ZERO = "%d stay at 0g because the formula is cheap.",
	CONTACT_OWN = "Your own list in Murlocal: only you can see it. Not linked to Battle.net.",
	SEC_ver = "Version", CHANGES = "What's new", EARLY_S = "Murlocal is still in progress. Errors can happen.",
	ORDER_FINISHED = "Order finished", FRIEND = "Friend", MIN_FEE = "Minimum per order", MIN_FEE_S = "0 = off", B_MIN = "Minimum %s", B_FREE = "Free for you", RATE_ASK = "How was it?", TIP_AVG = "Gives %s extra tip on average", RATE_N = "%d of 5 stars", RATE_SAY = "%d of 5 stars from me!", RATED = "%s gave you %d of 5 stars. Your average: %s", RATING = "Rating: %s of 5 (votes: %d)",
	THANKS_PAGE = "Thank-you text", THANKS_ON = "Offer after an order", THANKS_AS_buyer = "When you bought", THANKS_AS_seller = "When you sold", EDIT = "Edit", PREVIEW = "Preview: %s", RESET = "Default",
	THANKS_HELP = "You can use: {items} what was ordered, {name} the other player, {me} your character.", STATE_ON = "On", STATE_OFF = "Off",
	SPAN_H = "%d h %d min", SPAN_M = "%d min", HAPPY_LEFT = "%s left", CLUB = "Club",
	FEAT_DONE = "Achievement unlocked", NEW_TITLE = "New title", TITLE_1 = "Newcomer", TITLE_2 = "Apprentice", TITLE_3 = "Journeyman", TITLE_4 = "Master", TITLE_5 = "Grand Master", TITLE_6 = "Legend",
	POINTS = "%d points", POINTS_NEXT = "%d more until %s", POINTS_MAX = "Highest title reached", FEATS = "Achievements", LOCKED = "From %d points",
	FEAT_sold = "Busy hands", FEAT_sold_S = "Complete orders as a seller", FEAT_customers = "Known in town", FEAT_customers_S = "Serve different customers", FEAT_crafts = "Assembly line", FEAT_crafts_S = "Single jobs done for customers",
	FEAT_bought = "Loyal shopper", FEAT_bought_S = "Complete orders as a customer", FEAT_sellers = "Out and about", FEAT_sellers_S = "Order from different sellers", FEAT_happy = "Happy hour guest", FEAT_happy_S = "Finish orders during Happy Hour",
	FEAT_learn = "Learning by doing", FEAT_learn_S = "Skill-up recipes made for customers", FEAT_helped = "Patron", FEAT_helped_S = "Order from crafters who still learn", FEAT_generous = "Big spender", FEAT_generous_S = "Extra tips given", FEAT_thanks = "Good manners", FEAT_thanks_S = "Say thanks after an order",
	FEAT_Portal = "Travel agency", FEAT_Portal_S = "Portals opened for customers", FEAT_Lock = "Safecracker", FEAT_Lock_S = "Boxes opened for customers", FEAT_Food = "Master baker", FEAT_Food_S = "Stacks of water and bread", FEAT_gear = "Fully equipped", FEAT_gear_S = "Everything you wear at 60 is enchanted", FEAT_themes = "Interior designer", FEAT_themes_S = "Try different designs",
	PROMO_happy = "Happy Hour", PROMO_happy_S = "Half your fees from 17:30 to 18:30.",
	PROMO_learn = "Apprentice offer", PROMO_learn_S = "Puts you higher in the search. In return, recipes that still give you a skill point cost no fee. Disappears once your crafting professions reach 300.", PROMO_stamp = "Stamp card", STAMP_none = "None", STAMP_all = "All", STAMP_own = "Only mine", STAMP_none_S = "You accept no stamp cards.", STAMP_all_S = "Customers collect stamps everywhere. A full card (10 stamps) gives half your fee once. Soulbound recipes don't count.", STAMP_own_S = "Only orders with you give stamps for your card. With 10 of them the next one costs half the fee. Soulbound recipes don't count.",
	CARD_OF = "Card of %s", B_OWN = "Own card: %d/%d",
	B_LEARN = "Still learning", B_HAPPY = "Happy Hour", B_STAMP = "Takes stamp card", B_STAMP_DUE = "Card full: half fee", CARD = "Stamp card", CARD_N = "%d of %d stamps", CARD_FULL = "Full! Next order for half the fee", CARD_HINT = "One stamp per order, whoever does it", FAV = "Favorite: shown first", HAPPY_TELL = "Announce Happy Hour", HAPPY_TELL_S = "Small note when it starts",
	THEME_MECHA = "Mechagnome", THEME_LEGEND = "Legendary",
	SUG_BEST = "Best", SUG_VALUE = "Best value", SUG_BOTH = "Best and best value", SUG_SHARE = "Best value (%d%%)", POINT = "1 point",
	ENCHANT = "Enchant", E_OPEN = "Open the trade", E_OTHER = "You are trading with someone else", E_ITEM = "Waiting for the item", E_WRONG = "Wrong: %s, not %s", E_CANT = "This item cannot be enchanted", E_DONE = "Enchant is on, now click {trade}", E_MATS = "Materials are not in your bags",
	E_REPLACE = "Careful, already enchanted", E_PAY = "%s still missing", E_READY = "Ready", E_FAIL = "Please enchant by hand, the game does not allow it here.",
	ORDER_JOIN = "Accepted! The group invite is coming.", ORDER_JOIN_S = "Join the group, then you will see what to put into the trade.", ORDER_ITEMS = "You ordered", ORDER_PLUS_THEIRS = "%s plus the customer's materials", ORDER_CANCEL = "Cancel order", ORDER_INVITED = "Invited, waiting for %s",
	ACCEPT_SET = "Accept invites from my seller", ACCEPT_SET_S = "Only from the one you just ordered from",
	SIGNAL = "Connection: %d ms", BATTERY = "Gear durability: %d%%",
	FREE_NOW = "Free now, takes ca. %d min", FREE_IN = "Busy, free in ca. %d min", BUSY_BUTTON = "%s is busy, ca. %d min",
	AWAY_HINT = "Away: customers do not see you until you move", MISSED = "You missed an order from %s. Customers see you again as soon as you move.",
	NEXT_SELLER = "Pick another seller.", ALL_DONE = "Order with %s finished.",
	EXTRA_AVG = "avg extra tip %s", ORDER_AT = "Order from %s, %s", ORDER_HINT = "%s gets a message with your order. You pay in the trade window.",
	NEED_CHECK = "Check mat prices first", PICK_SELLER = "Pick a seller",
	ORDER_NONE = "No order running", ORDER_NONE_HINT = "Your order shows up here.", ORDER_WAIT = "Waiting for %s to accept",
	ORDER_WITH = "Order with %s", ORDER_TRADE = "Put into the trade", ORDER_GET = "You get", ORDER_PLUS_MATS = "%s plus your materials", ORDER_END = "End order",
	ORDER_DECLINED = "%s declined the order.", ORDER_BUSY = "%s is busy right now.", ORDER_NOANSWER = "%s did not answer.", ORDER_ACCEPTED = "%s accepted. Take the group invite.",
	ORDER_TOTAL = "Total", ORDER_OTHER_ENDED = "%s ended the order.", ORDER_HOLD = "The item to enchant goes into the slot \"{slot}\". It stays yours.",
	NEW_ORDER = "New order", NEW_ORDER_FROM = "%s orders %dx for %s.", ACCEPT = "Accept", DECLINE = "Decline", ACCEPT_HINT = "Accept invites the player to your group.",
	PRICE_DIFF = "Your own material prices would make %s.", PRICE_NOCHECK = "No own material prices to compare.",
	ACTIVE = "Active", PAUSED = "Paused", ACTIVE_HINT = "Customers in %s can find you", ACTIVE_NOCITY = "Customers find you in capital cities", PAUSED_HINT = "Customers do not see you",
	LEARN_HINT = "Open your enchanting window once so Murlocal knows your recipes.", 
	TIP_PER = "Your prices", STANDARD = "Rarity fee", KNOWN = "%d offers", STANDARD_TIP = "fee from above", OWN_TIP = "own fee", NOT_OFFERED = "not offered",
	
	DETECTED = "Detected", CHOSEN = "Chosen by you", CHANGE = "Change", VALUES = "These values count for you", ONLY_CHAR = "Only for this character.",
	WHISPER = "Hi, I would like to order: %s. %s.", PAY_OWN = "My materials + %s rarity fee", PAY_FULL = "Total %s with your materials", PAY_SUM = "Total %s", MORE = "and %d more", 
	CANT_CHANNEL = "The hidden chat channel is not ready yet. Try again in a moment.", CART_FULL = "The cart is full.",
	LOADED = "Open with /murlocal", SLOT_Weapon = "Weapon", SLOT_2H = "Two-hand weapon", SLOT_Shield = "Shield", SLOT_Offhand = "Off-hand", SLOT_Chest = "Chest", SLOT_Cloak = "Cloak",
	SLOT_Bracer = "Bracer", SLOT_Gloves = "Gloves", SLOT_Boots = "Boots", SLOT_Necklace = "Necklace",
	T_agi = "Agility", T_str = "Strength", T_sta = "Stamina", T_all = "All stats", T_wdmg = "Weapon damage", T_int = "Intellect", T_spi = "Spirit", T_heal = "Healing", T_sp = "Spell power", T_mp5 = "Mana regen",
	T_fire = "Fire", T_frost = "Frost", T_shadow = "Shadow", T_holy = "Holy", T_arcane = "Arcane", T_nature = "Nature", T_haste = "Haste", T_crit = "Crit", T_def = "Defense", T_armor = "Armor", T_stealth = "Stealth",
	T_move = "Movement", T_prof = "Professions", T_res = "Resistances",
	G = "g", S = "s", C = "c",
}
local DE = {
	CART = "Warenkorb", ORDERS = "Aufträge", WORKSHOP = "Werkstatt", SETTINGS = "Einstellungen",
	ALL = "Alle Rezepte", SEARCH = "Suchen",
	BACK = "Zurück",
	
	OWN = "Material + Gebühr", FULL = "Vollpreis", FROM = "ab %s", CA = "ca. %s", UNKNOWN = "unbekannt", 
	HAVE_MATS = "Material vollständig", MISSING_MATS = "Material fehlt",
	BOUND = "Seelengebundene Materialien: nur vom Handwerker", EMPTY_LIST = "Kein Rezept gefunden",
	CART_EMPTY = "Dein Warenkorb ist leer", CART_HINT = "Such dir zuerst Verzauberungen aus.", FIND_ENCH = "Verzauberungen aussuchen", 
	PRICES_FRESH = "Materialpreise %d Min. alt", PRICES_LEFT = "Vollpreis geht noch %d Min.", PRICES_OLD = "Materialpreise fehlen",
	PRICES_OLD_HINT = "Höchstens 10 Min. alt für Vollpreis", CHECK = "Prüfen", CHECK_AT_AH = "Öffne zuerst das Auktionshaus.",
	SCANNING = "Prüfe %d von %d", ESTIMATE = "Geschätzt für %d", ESTIMATE_HINT = "Der genaue Preis hängt von der Seltenheitsgebühr ab.",
	WHO = "Wer soll es machen?", ACTIVE_IN = "%d Anbieter aktiv in %s", SEARCHING = "Suche Anbieter in %s ...",
	NOBODY = "Niemand hat geantwortet", NOBODY_HINT = "Gerade ist hier kein passender Anbieter mit Murlocal.", AGAIN = "Neu suchen",
	NOT_CITY = "Geh zuerst in eine Hauptstadt deiner Fraktion.", BEST = "Empfohlen", CHEAPEST = "Günstigste",
	CAN_ALL = "Kann alle %d", CAN_SOME = "Kann %d von %d", NO_STOCK = "Material für Vollpreis fehlt", NEW = "Neu, noch keine Bewertung", SELLER_LINE = "%s Sterne, %d Aufträge, %d Kunden",
	CHOOSE = "Auswählen", CHOSEN_ONE = "Ausgewählt",
	THEME_SHOP = "Versandhaus", THEME_NIGHT = "Nachtlieferung", THEME_GNOME = "Gnomeregan", THEME_STEEL = "Stahl", THEME_GOLD = "Goldbarren", THEME_STORMWIND = "Sturmwind", THEME_ORGRIMMAR = "Orgrimmar", THEME_FORGE = "Eisenschmiede", THEME_PARCHMENT = "Questlog", THEME_WINTER = "Winterhauch",
	BEAR = "Bär", META = "Werte vom %s.",
	WHAT = "Was brauchst du?", CAT_ench = "Verzauberkunst", CAT_Portal = "Portale", CAT_Food = "Wasser & Brot", CAT_Lock = "Schlossknacken", N_RECIPES = "%d Rezepte", 
	SUB_Lock = "Vom Schurken geöffnet", HOME = "Alle Bereiche", SLOT_Portal = "Portal", SLOT_Food = "Magier", SLOT_Lock = "Schloss",
	
	SVC_PORTAL_SUB = "Der Magier lädt dich ein", FIXED = "Dienst", LEVEL = "Stufe %d", 
	HINT_Lock = "Die Kiste kommt in den Platz \"{slot}\". Sie bleibt bei dir.", HINT_Portal = "Bezahl im Handel und klick dann aufs Portal. Du musst in der Gruppe sein.", HINT_Food = "Der Magier legt dir alles in den Handel.",
	COLLECTED = "%s: %d Rezepte gespeichert.", COLLECT_NONE = "Öffne deine Berufsfenster, um Rezepte zu sammeln.",
	CAT_Cool = "Cooldowns", SLOT_Cool = "Cooldown", SVC_COOL = "Handwerker mit freiem Cooldown", SVC_SALT = "Raffiniertes Tiefsteinsalz", SUB_Cool = "Transmutieren, Mondstoff",
	COOL_HINT = "Material von dir, Cooldown vom Handwerker.", COOL_NOW = "Jetzt frei", COOL_NOT = "Gerade bei niemandem hier frei", COOL_LOOK = "Suche Handwerker ...", COOL_N = "Bei %d Handwerkern frei", COOL_1 = "Bei 1 Handwerker frei", COOL_WELL = "%s, braucht Mondbrunnen",
	COOL_PAY = "Erst deine Materialien, beim Abholen %s", COOL_GET = "Erst die Materialien, beim Übergeben %s", CD_FREE = "Bereit", CD_LEFT = "Bereit in %s", CD_UNKNOWN = "Öffne einmal dein Berufsfenster", COOL_OFFER = "Meine Cooldowns anbieten", COOL_OFFER_S = "Nur sichtbar, solange einer bereit ist",
	HINT_Cool = "Erster Handel: Materialien geben. Zweiter Handel: Du bekommst das Ergebnis und bezahlst.",
	SLOT_Sign = "Gilde", SVC_MAGE = "Vom Magier", SVC_PRIEST = "Vom Priester", SVC_DRUID = "Vom Druiden", SVC_WARLOCK = "Vom Hexenmeister",
	
	
	AREAS = "Bereiche", 
	NOTHING_OFFERED = "Du bietest gerade nichts an", NOTHING_HINT = "Hier erscheint, was dein Charakter anbieten kann.",
	KNOWN_AWAY = "Spieler, die das können: %d. Gerade ist aber keiner davon hier frei.", B_FRESH = "Neu dabei", SEEN = "Vor %d Min. gemeldet", ASKING = "Frage %s ...", MORE_50 = "Weitere %d zeigen", HERE_N = "%d hier", ONLINE = "Du sprichst: %s", ONLINE_S = "Kommt aus \"Bevorzugte Online-Sprache\" in den Spieloptionen. Anbieter mit derselben Sprache stehen oben.", OTHER_LANG = "%d in anderen Sprachen zeigen", OTHER_HEAD = "Andere Sprachen", LANG = "Sprache", LANG_AUTO = "Automatisch (%s)", LANG_HINT = "Rezepte und Berufe heißen immer wie in deinem Spiel. Beim Ändern lädt die Oberfläche kurz neu.", VERSION = "Version %s", SYSTEM = "System", SELL = "Verkauf",
	GO_HOME = "Startseite", SIZE = "Größe des Handys", SIZE_small = "Klein", SIZE_normal = "Normal", SIZE_big = "Groß", 	TOP_SET = "Ganz im Vordergrund", TOP_SET_S = "Über allem, außer Fragen vom Spiel",
		BUFF_DO = "Buffen", BUFF_MISSING = "Fehlt: %s", BUFF_SET = "Buff nach dem Handel", BUFF_SET_HINT = "Zeigt einen Knopf, wenn der Buff fehlt",
	BUFF_THANKS = "Buff & Danke", THANKS_DO = "Danke sagen", THANKS_SET = "Danke nach dem Auftrag", 
	TAB_HOME = "Home", TAGLINE = "Mrglglgl! Hilfe direkt um die Ecke.", INTRO = "Startanimation", INTRO_S = "Einmal nach dem Einloggen", SOUND = "Murloc-Ruf", SOUND_S = "Beim Start und bei neuen Aufträgen", MOVED = "Deine Daten wurden übernommen. Warst du mit allen Charakteren einmal eingeloggt, lösch den alten Ordner Gnomazon.", THEME_LAGOON = "Murloc-Küste",
	CAT_Summon = "Beschwörungen", SLOT_Summon = "Beschwörung", HINT_Summon = "Komm in die Gruppe, nimm die Beschwörung an und bezahl nach der Ankunft im Handel.", SVC_SUMMON_SUB = "Beschwörung zum Hexenmeister", HAPPY_ench = "Happy Hour Erfolge", HAPPY_travel = "Happy Hour Reisen", HAPPY_ench_S = "Ab %s Uhr, alle Erfolge zählen doppelt", HAPPY_travel_S = "Ab %s Uhr, Portale und Summons zum halben Preis", HAPPY_IN = "in %s", FULL_BAD = "%s: Dein Preis %s ist für Kunden nicht sichtbar. Empfohlen: mindestens %s, im Schnitt %s, höchstens %s.", FULL_BAD_N = "%d deiner Preise liegen mehr als 30%% neben dem Markt und sind nicht sichtbar. Bitte pass sie in der Werkstatt an.", FULL_HINT = "Dein Preis mit deinen Materialien. Leer = Marktpreis. Mehr als 30%% daneben sehen Kunden nicht.", BAND = "%s - %s, Ø %s", BAND_NONE = "Noch kein Marktpreis bekannt", TAB_FEE = "Material vom Kunden", TAB_FULL = "Mit meinem Material", TAUGHT = "Verzauberungen vom Lehrer", TAUGHT_S = "Alle zur Gebühr oben", CAP_HIT = "Hier sind höchstens %s erlaubt.", CAP_S = "Höchstens %s", HELP_OUT_S = "Kleine an Lehrlinge, große an Ausgelernte", HELP_PART = "Teil 1: %d von %d, Lehrlinge zuerst", HELP_NEXT = "Danke fürs Helfen! Jetzt such dir jemanden für den Rest im Warenkorb.", FEAT_sidekick = "Help another guy", FEAT_sidekick_S = "Kleine Verzauberungen bei Lehrlingen", FEAT_Summon = "Splittersammler", FEAT_Summon_S = "Kunden beschworen", SUMMON_DO = "Beschwören", SUMMON_READY = "Zwei Helfer sind da", SUMMON_NEED = "%d von 2 Helfern in der Gruppe", SUMMON_A = "Hexer, für Spieler außerhalb der Städte", PORT_A = "Magier in deiner Zone", RIDE_SEARCH = "Wohin?", RIDE_READY = "Kann sofort los", RIDE_FREE = "Frei, braucht Helfer", RIDE_FRIENDS = "Gilde und Freunde", RIDE_LOOK = "Suche Hexenmeister ...", RIDE_NONE = "Kein Hexenmeister gefunden", RIDE_NONE_S = "Gerade bietet niemand eine Beschwörung an.", RIDE_MORE = "Weitere zeigen", RIDE_N = "%d Hexenmeister", RIDE_PICK = "Hexenmeister auswählen", RIDE_GO = "Nach %s für %s", RIDE_HINT = "Bezahlt wird nach der Ankunft im normalen Handel.", SOON = "Kommt bald", NEW_SHORT = "Neu",
	TS_INVITED = "Eingeladen, wartet auf Beitritt", TS_JOIN = "Nimm die Gruppeneinladung an", TS_ACCEPT = "Nimm gleich die Beschwörung an", TS_GET = "Du bekommst %s", TS_PUT = "Leg %s ein, gern auch Trinkgeld", TS_COMING = "Kunde ist auf dem Weg zu dir", TS_GO = "Geh zum Magier", TS_THROUGH = "Bezahlt! Klick gleich aufs Portal", TS_OPENED = "Das Portal steht", TRADE_NOW = "Jetzt handeln", DONE = "Fertig", PORTAL_DO = "Portal stellen", TO = "Nach %s", RIDE_WHERE = "Beschwör mich", PORT_WHERE = "Magier in deiner Nähe", RIDE_CITY = "Du bist in einer Hauptstadt", RIDE_CITY_S = "Nutz hier die Portale der Magier. Beschworen wird, wer außerhalb der Hauptstädte ist.", PORT_LOOK = "Suche Magier ...", PORT_NONE = "Kein Magier gefunden", PORT_NONE_S = "Gerade bietet hier niemand ein Portal an.", PORT_N = "%d Magier", PORT_PICK = "Portal auswählen", PORT_HINT = "Erst bezahlen, dann stellt der Magier das Portal.",
	TIP_SAY = "Und danke für %s Trinkgeld!", TIP_GOT = "Trinkgeld: %s",
	TIP_GAVE = "Dazu gab es %s Trinkgeld von mir.",
	PL_BUY = "Deine Materialien + %s Seltenheitsgebühr", PL_SELL = "Materialien des Käufers + %s Seltenheitsgebühr", PL_FULL = "Materialien des Verzauberers inkl. Seltenheitsgebühr: %s", PL_MIX = "Teils deine, teils Materialien des Verzauberers, inkl. Seltenheitsgebühr: %s", TS_LAYER = "Anderer Layer, kurz warten",
	DRY = "Kein Verzauberer mit Materialien online", DRY_SEARCH = "Suche jemanden mit Materialien ...", DRY_S = "%d könnten es, haben die Materialien aber gerade nicht dabei.", DRY_OWN = "Mit eigenen Materialien bestellen",
	CHECK_ALL = "Preise prüfen", RARE_FILL = "Nach Seltenheit eintragen", RARE_DONE = "%d Seltenheitsgebühren eingetragen.", RARE_OPEN = "Bei %d fehlt der Formelpreis: am Auktionshaus die Preise prüfen.", RARE_TIP = "nach Seltenheit", RARE_UNKNOWN = "Formelpreis unbekannt", UP_OFF = "Aus", UP_HINT = "Marktpreis plus %d%%, glatt gerundet. Von Hand eingetragene Preise bleiben, wie sie sind.", OVER = "%d%% über dem Marktpreis", OVER_WARN = "Achtung: %s liegt %d%% über dem Marktpreis.", OVER_OLD = "Der Anbieter wirkt teuer, aber deine Preise sind alt. Bitte Preise prüfen.", OVER_GO = "Trotzdem bestellen, %s",
	CONTACTS = "Kontakte",
	CONTACT_NAME = "Name",
	CONTACT_ADD = "Hinzufügen",
	CONTACT_SAVE = "Als Kontakt speichern",
	CONTACT_NONE = "Noch keine Kontakte",
	CONTACT_HOW = "Rechtsklick auf einen Spieler oder Namen im Chat, Namen eintippen oder jemanden anvisieren und Hinzufügen drücken.",
	CONTACT_ADDED = "%s steht jetzt in deinen Kontakten.",
	CONTACT_GONE = "%s ist nicht mehr in deinen Kontakten.",
	CONTACT_UNKNOWN = "Klasse und Stufe unbekannt",
	CONTACT_NOTE = "Deine Notiz",
	CONTACT_DEL = "Kontakt entfernen",
	SEEN_AGO = "zuletzt gesehen vor %s",
	AGO = "vor %s",
	ONLINE_NOW = "Online",
	GREY = "Offline oder unbekannt",
	GREY_HINT = "Grau: offline oder unbekannt. Grün geht nur bei Spielern mit Murlocal, die es erlauben.",
	VISIBLE = "Für andere als online sichtbar",
	VISIBLE_S = "Nur „online“, nie dein Ort",
	ASK_VISIBLE = "Dürfen andere sehen, dass du online bist?",
	ASK_VISIBLE_S = "Wer dich als Kontakt gespeichert hat, sieht dann einen grünen Punkt, dazu Klasse und Stufe. Nie, wo du bist. Du kannst das jederzeit unter Einstellungen, Privat ändern.",
	ASK_NO = "Nein, nicht zeigen",
	ASK_YES = "Ja, zeigen",
	MENU_ADD = "Zu Murlocal-Kontakten hinzufügen",
	MENU_REMOVE = "Aus Murlocal-Kontakten entfernen",
	MENU_OPEN = "Kontakt öffnen",
	MESSAGES = "Nachrichten",
	MSG_WRITE = "Nachricht",
	MSG_HINT = "Nachricht schreiben",
	MSG_SEND = "Senden",
	MSG_YOU = "Du:",
	MSG_NONE = "Noch keine Nachrichten",
	MSG_NONE_S = "Geflüstertes erscheint hier zusätzlich zum normalen Chat.",
	MSG_EMPTY = "Noch nichts geschrieben",
	MSG_DEL = "Verlauf löschen",
	MSG_ON = "Flüstern im Handy zeigen",
	MSG_ON_S = "Der normale Chat bleibt, wie er ist",
	MSG_KEEP = "Verlauf nach dem Ausloggen behalten",
	MSG_KEEP_S = "Nur auf diesem PC, 50 pro Person",
	MSG_OFF = "Nachrichten sind ausgeschaltet",
	MSG_LOCKED = "Das Spiel sperrt gerade den Chat für Addons, zum Beispiel im Bosskampf.",
	MSG_LONG = "Zu lang: höchstens 255 Zeichen.",
	INVITE = "In Gruppe einladen",
	SURE = "Sicher? Noch einmal klicken",
	NOTEBOOK = "Notizbuch",
	NOTE_NEW = "Neue Notiz",
	
	NOTE_NONE = "Noch nichts notiert",
	NOTE_NONE_S = "Schreib auf, was du willst. Nur du siehst es.",
	NOTE_TITLE = "Titel",
	NOTE_DEL = "Notiz löschen",
	CAMERA = "Bild machen",
	CAM_COMBAT = "Im Kampf geht das nicht.",
	ORDER_RUNNING = "Auftrag läuft, antippen zum Öffnen",
	ORDER_WAITING = "Wartet auf die Antwort",
	BUY = "Kaufen",
	BUY_TITLE = "Materialien kaufen",
	BUY_MISSING = "Fehlende Materialien: %d",
	BUY_NOPRICE = "Preis teils unbekannt",
	BUY_SUM = "Zusammen etwa %s",
	BUY_HAVE = "Du hast %d von %d",
	BUY_BOUND = "Seelengebunden, nicht kaufbar",
	BUY_SKIPPED = "Übersprungen",
	BUY_ASK = "%dx %s: Preis holen",
	BUY_WAIT = "Preis wird geholt ...",
	BUY_NOW = "Kaufen für %s",
	BUY_BUYING = "Wird gekauft ...",
	BUY_DONE = "Alles da",
	BUY_MAIL = "Gekauftes liegt eventuell noch im Briefkasten.",
	BUY_FAILED = "Das hat nicht geklappt. Es wurde nichts gekauft.",
	BUY_NONE = "Davon gibt es gerade nicht genug im Auktionshaus.",
	BUY_NOANSWER = "Keine Antwort vom Auktionshaus. Schau vor dem nächsten Versuch in Taschen und Briefkasten.",
	SKIP = "Überspringen",
	CHECKOUT_BACK = "Zurück zum Warenkorb",
	GOLD_SHORT = "Dir fehlen %s.",
	GOLD_WARN = "Mit den fehlenden Materialien fehlen dir etwa %s.",
	
	
	SUG_SECOND = "Zweitbeste",
	SUG_SECOND_N = "Zweitbeste (%d %%)",
	SUG_TWO = "Zweitbeste, Preis-Leistung (%d %%)",
	STEP_1 = "Was?", STEP_3 = "Wer?", GEAR_TITLE = "Deine Ausrüstung",
	NO_GEAR = "Keine Ausrüstung angelegt", ST_MISS = "fehlt",
	ST_DONE = "fertig", ST_PICK = "ausgewählt", SHOW_ALL = "Alle anzeigen",
	NEXT_N = "Weiter (%d ausgewählt)", PICK_FIRST = "Such dir etwas aus", NEXT = "Weiter", MATS_Q = "Wer bringt das Material?",
	MATS_ME = "Ich", MATS_ME_S = "Du zahlst nur die Seltenheitsgebühr", MATS_THEM = "Der Verzauberer", MATS_THEM_S = "Vollpreis, alles inklusive",
	MATS_BOUND = "Seelengebunden: bringt er mit", MATS_LIST = "Das fehlt dir noch", MATS_ALL = "Du hast alles dabei", YOUR_PICK = "Deine Auswahl",
	FOOD_BEST = "Beste für Stufe %d, je 20", FOOD_FROM = "Ab Stufe %d, je 20", OTHER_TIERS = "Andere Stufen",
	SVC_BOX = "Kiste, Fertigkeit %d", BOX_NEED = "Braucht Schlossknacken %d", NO_BOXES = "Keine Schließkassetten in deinen Taschen",
	FIND = "Anbieter suchen", SVC_HINT = "Preis pro Stapel oder Kiste, du siehst ihn vor dem Bestellen.", CASTS = "%dx zaubern", SEC_phone = "Handy",
	SEC_me = "Mein Charakter", SEC_sell = "Verkauf", SEC_priv = "Privat", ADJUST = "Werte anpassen",
	FREE_FOR = "Kostenlos für", FRIENDS = "Freunde", PER_STACK = "Pro Stapel (20 Stück)",
	PER_BOX = "Pro Kiste",
	STD_FEE = "Standardgebühr",
	ENCH_HINT = "Auch Verzauberer? Öffne einmal dein Verzauberkunst-Fenster.",
	RARE_NONE = "Nichts einzutragen: Alle Gebühren hast du selbst gesetzt. Leere ein Feld, dann ist es wieder dabei.",
	RARE_ZERO = "%d bleiben bei 0g, weil die Formel billig ist.",
	CONTACT_OWN = "Deine eigene Liste in Murlocal: Nur du siehst sie. Sie ist nicht mit dem Battle.net verknüpft.",
	SEC_ver = "Version", CHANGES = "Neuerungen", EARLY_S = "Murlocal ist noch in Arbeit. Es können Fehler auftreten.",
	ORDER_FINISHED = "Auftrag fertig", FRIEND = "Freund", MIN_FEE = "Mindestbetrag pro Auftrag", MIN_FEE_S = "0 = aus", B_MIN = "Mindestens %s", B_FREE = "Für dich kostenlos", RATE_ASK = "Wie war es?", TIP_AVG = "Gibt im Schnitt %s Extra-Trinkgeld", RATE_N = "%d von 5 Sternen", RATE_SAY = "%d von 5 Sternen von mir!", RATED = "%s gibt dir %d von 5 Sternen. Dein Schnitt: %s", RATING = "Bewertung: %s von 5 (Stimmen: %d)",
	THANKS_PAGE = "Dankestext", THANKS_ON = "Nach dem Auftrag anbieten", THANKS_AS_buyer = "Wenn du gekauft hast", THANKS_AS_seller = "Wenn du verkauft hast", EDIT = "Ändern", PREVIEW = "Vorschau: %s", RESET = "Standard",
	THANKS_HELP = "Platzhalter: {ware} was bestellt wurde, {name} der andere Spieler, {ich} dein Charakter.", STATE_ON = "An", STATE_OFF = "Aus",
	SPAN_H = "%d Std. %d Min.", SPAN_M = "%d Min.", HAPPY_LEFT = "noch %s", CLUB = "Club",
	FEAT_DONE = "Erfolg freigeschaltet", NEW_TITLE = "Neuer Titel", TITLE_1 = "Neuling", TITLE_2 = "Lehrling", TITLE_3 = "Geselle", TITLE_4 = "Meister", TITLE_5 = "Großmeister", TITLE_6 = "Legende",
	POINTS = "%d Punkte", POINTS_NEXT = "Noch %d bis %s", POINTS_MAX = "Höchster Titel erreicht", FEATS = "Erfolge", LOCKED = "Ab %d Punkten",
	FEAT_sold = "Fleißige Hände", FEAT_sold_S = "Aufträge als Anbieter erledigen", FEAT_customers = "Stadtbekannt", FEAT_customers_S = "Verschiedene Kunden bedienen", FEAT_crafts = "Fließband", FEAT_crafts_S = "Einzelne Arbeiten für Kunden",
	FEAT_bought = "Treuer Kunde", FEAT_bought_S = "Aufträge als Kunde abschließen", FEAT_sellers = "Rumgekommen", FEAT_sellers_S = "Bei verschiedenen Anbietern bestellen", FEAT_happy = "Stammgast", FEAT_happy_S = "Aufträge in der Happy Hour",
	FEAT_learn = "Übung macht den Meister", FEAT_learn_S = "Rezepte mit Skillpunkt für Kunden", FEAT_helped = "Förderer", FEAT_helped_S = "Bei Lehrlingen bestellen", FEAT_generous = "Spendierhosen", FEAT_generous_S = "Extra-Trinkgeld gegeben", FEAT_thanks = "Gute Kinderstube", FEAT_thanks_S = "Nach dem Auftrag Danke sagen",
	FEAT_Portal = "Reisebüro", FEAT_Portal_S = "Portale für Kunden", FEAT_Lock = "Panzerknacker", FEAT_Lock_S = "Kisten für Kunden geöffnet", FEAT_Food = "Bäckermeister", FEAT_Food_S = "Portionen Wasser und Brot", FEAT_gear = "Rundum versorgt", FEAT_gear_S = "Mit 60 ist alles an dir verzaubert", FEAT_themes = "Innenausstatter", FEAT_themes_S = "Verschiedene Designs ausprobieren",
	PROMO_happy = "Happy Hour", PROMO_happy_S = "Halbe Gebühr von 17:30 bis 18:30 Uhr.",
	PROMO_learn = "Lehrlingsangebot", PROMO_learn_S = "Du stehst in der Suche weiter oben. Dafür kosten Rezepte, die dir noch einen Skillpunkt bringen, keine Gebühr. Verschwindet, wenn deine Hauptberufe auf 300 sind.", PROMO_stamp = "Stempelkarte", STAMP_none = "Keine", STAMP_all = "Alle", STAMP_own = "Nur eigene", STAMP_none_S = "Du nimmst keine Stempelkarten an.", STAMP_all_S = "Kunden sammeln überall Stempel. Eine volle Karte (10 Stempel) bringt bei dir einmal die halbe Gebühr. Seelengebundene Rezepte zählen nicht.", STAMP_own_S = "Nur Aufträge bei dir geben Stempel für deine Karte. Mit 10 Stempeln kostet der nächste nur die halbe Gebühr. Seelengebundene Rezepte zählen nicht.",
	CARD_OF = "Karte von %s", B_OWN = "Eigene Karte: %d/%d",
	B_LEARN = "Lernt noch", B_HAPPY = "Happy Hour", B_STAMP = "Nimmt Stempelkarte", B_STAMP_DUE = "Halbe Gebühr", CARD = "Stempelkarte", CARD_N = "%d von %d Stempeln", CARD_FULL = "Voll! Beim nächsten Mal halbe Gebühr", CARD_HINT = "Pro Auftrag ein Stempel, egal bei wem", FAV = "Liebling: steht oben", HAPPY_TELL = "Happy Hour ansagen", HAPPY_TELL_S = "Kurzer Hinweis, wenn sie beginnt",
	THEME_MECHA = "Mechagnom", THEME_LEGEND = "Legendär",
	SUG_BEST = "Beste", SUG_VALUE = "Preis-Leistung", SUG_BOTH = "Beste und Preis-Leistung", SUG_SHARE = "Preis-Leistung (%d %%)", POINT = "1 Punkt",
	ENCHANT = "Verzaubern", E_OPEN = "Öffne den Handel", E_OTHER = "Du handelst mit jemand anderem", E_ITEM = "Warte auf den Gegenstand", E_WRONG = "Falsch: %s statt %s", E_CANT = "Das lässt sich nicht verzaubern", E_DONE = "Liegt bereit, jetzt auf {trade} klicken", E_MATS = "Material fehlt in deinen Taschen",
	E_REPLACE = "Achtung, ist schon verzaubert", E_PAY = "Es fehlen noch %s", E_READY = "Bereit", E_FAIL = "Bitte von Hand verzaubern, das Spiel lässt es hier nicht zu.",
	ORDER_JOIN = "Angenommen! Die Einladung kommt.", ORDER_JOIN_S = "Sobald du in der Gruppe bist, siehst du hier, was in den Handel kommt.", ORDER_ITEMS = "Du hast bestellt", ORDER_PLUS_THEIRS = "%s plus Materialien vom Kunden", ORDER_CANCEL = "Auftrag abbrechen", ORDER_INVITED = "Eingeladen, warte auf %s",
	ACCEPT_SET = "Einladung vom Anbieter annehmen", ACCEPT_SET_S = "Nur von dem, bei dem du bestellt hast",
	SIGNAL = "Verbindung: %d ms", BATTERY = "Haltbarkeit der Ausrüstung: %d%%",
	FREE_NOW = "Sofort frei, dauert ca. %d Min.", FREE_IN = "Beschäftigt, frei in ca. %d Min.", BUSY_BUTTON = "%s ist beschäftigt, ca. %d Min.",
	AWAY_HINT = "Abwesend: unsichtbar, bis du dich bewegst", MISSED = "Du hast einen Auftrag von %s verpasst. Kunden sehen dich wieder, sobald du dich bewegst.",
	NEXT_SELLER = "Such dir einen anderen Anbieter aus.", ALL_DONE = "Auftrag mit %s ist fertig.",
	EXTRA_AVG = "Ø extra %s", ORDER_AT = "Bei %s bestellen, %s", ORDER_HINT = "%s bekommt eine Nachricht mit deiner Bestellung. Bezahlt wird im Handelsfenster.",
	NEED_CHECK = "Erst Materialpreise prüfen", PICK_SELLER = "Anbieter auswählen",
	ORDER_NONE = "Kein Auftrag aktiv", ORDER_NONE_HINT = "Nach dem Bestellen erscheint dein Auftrag hier.", ORDER_WAIT = "Warte auf Antwort von %s",
	ORDER_WITH = "Auftrag mit %s", ORDER_TRADE = "Leg in den Handel", ORDER_GET = "Du bekommst", ORDER_PLUS_MATS = "%s plus deine Materialien", ORDER_END = "Auftrag beenden",
	ORDER_DECLINED = "%s hat den Auftrag abgelehnt.", ORDER_BUSY = "%s ist gerade beschäftigt.", ORDER_NOANSWER = "%s hat nicht geantwortet.", ORDER_ACCEPTED = "%s hat angenommen. Nimm die Gruppeneinladung an.",
	ORDER_TOTAL = "Zusammen", ORDER_OTHER_ENDED = "%s hat den Auftrag beendet.", ORDER_HOLD = "Der Gegenstand kommt in den Platz \"{slot}\". Er bleibt bei dir.",
	NEW_ORDER = "Neuer Auftrag", NEW_ORDER_FROM = "%s bestellt %dx für %s.", ACCEPT = "Annehmen", DECLINE = "Ablehnen", ACCEPT_HINT = "Annehmen lädt den Spieler in deine Gruppe ein.",
	PRICE_DIFF = "Mit deinen Materialpreisen wären es %s.", PRICE_NOCHECK = "Keine eigenen Materialpreise zum Vergleich.",
	ACTIVE = "Aktiv", PAUSED = "Pause", ACTIVE_HINT = "Kunden in %s können dich finden", ACTIVE_NOCITY = "Kunden finden dich in Hauptstädten", PAUSED_HINT = "Kunden sehen dich nicht",
	LEARN_HINT = "Öffne einmal dein Verzauberkunst-Fenster, damit Murlocal deine Rezepte kennt.", 
	TIP_PER = "Deine Preise", STANDARD = "Seltenheitsgebühr", KNOWN = "%d Angebote", STANDARD_TIP = "Gebühr von oben", OWN_TIP = "eigene Gebühr", NOT_OFFERED = "biete ich nicht an",
	
	DETECTED = "Automatisch erkannt", CHOSEN = "Von dir gewählt", CHANGE = "Ändern", VALUES = "Diese Werte zählen für dich", ONLY_CHAR = "Gilt nur für diesen Charakter.",
	WHISPER = "Hallo, ich möchte bestellen: %s. %s.", PAY_OWN = "Meine Materialien + %s Seltenheitsgebühr", PAY_FULL = "Zusammen %s mit deinen Materialien", PAY_SUM = "Zusammen %s", MORE = "und %d weitere", 
	CANT_CHANNEL = "Der versteckte Chatkanal ist noch nicht bereit. Versuch es gleich noch einmal.", CART_FULL = "Der Warenkorb ist voll.",
	LOADED = "Öffnen mit /murlocal", SLOT_Weapon = "Waffe", SLOT_2H = "Zweihandwaffe", SLOT_Shield = "Schild", SLOT_Offhand = "Nebenhand", SLOT_Chest = "Brust", SLOT_Cloak = "Umhang",
	SLOT_Bracer = "Armschiene", SLOT_Gloves = "Handschuhe", SLOT_Boots = "Stiefel", SLOT_Necklace = "Halskette",
	T_agi = "Beweglichkeit", T_str = "Stärke", T_sta = "Ausdauer", T_all = "Alle Werte", T_wdmg = "Waffenschaden", T_int = "Intelligenz", T_spi = "Willenskraft", T_heal = "Heilkraft", T_sp = "Zaubermacht", T_mp5 = "Manareg.",
	T_fire = "Feuer", T_shadow = "Schatten", T_holy = "Heilig", T_arcane = "Arkan", T_nature = "Natur", T_haste = "Tempo", T_def = "Verteidigung", T_armor = "Rüstung", T_stealth = "Tarnung",
	T_move = "Lauftempo", T_prof = "Berufe", T_res = "Widerstand", C = "k",
}
-- Sprache: normal die des Spiels, in den Einstellungen änderbar. Weitere Sprachen stehen in Languages.lua.
G.LANG = { enUS = EN, deDE = DE }
G.LANGS = { { "enUS", "English" }, { "deDE", "Deutsch" }, { "frFR", "Français" }, { "esES", "Español" }, { "ptBR", "Português" }, { "ruRU", "Русский", "Fonts\\FRIZQT___CYR.TTF" },
	{ "koKR", "한국어", "Fonts\\2002.TTF" }, { "zhCN", "简体中文", "Fonts\\ARKai_T.ttf" }, { "zhTW", "繁體中文", "Fonts\\blei00d.TTF" } }
local SAME = { enGB = "enUS", esMX = "esES", ptPT = "ptBR" }
local client = GetLocale and GetLocale() or "enUS"
client = SAME[client] or client
local lang, cur, cache
function G.UseLang(code)
	lang = code and G.LANG[code] and code or G.LANG[client] and client or "enUS"
	cur, cache = G.LANG[lang], {}
end
function G.Lang() return lang, client end
function G.LangTag(code) return code == "zhCN" and "ZH" or code == "zhTW" and "TW" or code:sub(1, 2):upper() end -- DE, EN, FR ...
-- Online-Sprache: die Sprache, die jemand wirklich spricht (Optionen, Sprachen und Soziales). Sie gilt für den ganzen Account und ist
-- unabhängig von der Sprache des Spiels. Das Spiel liefert eine Nummer und dazu die Namen, wir erkennen sie am Namen.
local NAMES = { { "Deutsch", "deDE" }, { "Fran", "frFR" }, { "Espa", "esES" }, { "English", "enUS" }, { "Рус", "ruRU" }, { "Portug", "ptBR" }, { "한국", "koKR" }, { "繁", "zhTW" }, { "正體", "zhTW" }, { "简", "zhCN" }, { "中文", "zhTW" } }
local online
function G.ReadOnline()
	local A = C_AccountServices
	if not A or not A.GetPreferredPlaySettings or not A.GetPreferredLocales then return end
	local ok, loaded, id = pcall(A.GetPreferredPlaySettings)
	id = ok and G.Plain(loaded) and G.Num(id) or nil
	if not id then return end
	local okL, ids, names = pcall(A.GetPreferredLocales)
	local found
	if okL and type(ids) == "table" and type(names) == "table" then
		for i, v in ipairs(ids) do
			local name = v == id and G.Str(names[i])
			for _, n in ipairs(name and NAMES or {}) do if not found and name:find(n[1], 1, true) then found = n[2] end end
		end
	end
	if not found and GetAvailableLocaleInfo then -- Name unbekannt: über die Nummer der Sprache
		local okI, infos = pcall(GetAvailableLocaleInfo, true)
		for _, l in ipairs(okI and type(infos) == "table" and infos or {}) do if l.localeId == id then found = SAME[l.localeName] or l.localeName end end
	end
	if found and G.LANG[found] then online = found end
end
function G.Online() return online or G.LANG[client] and client or "enUS" end
function G.Foreign(code) return code ~= nil and G.LANG[code] ~= nil and code ~= G.Online() end -- spricht eine andere Sprache als ich
function G.Say(code, key) return G.LANG[code] and G.LANG[code][key] or EN[key] end -- ein Text in der Sprache des anderen
function G.LangName(code) for _, l in ipairs(G.LANGS) do if l[1] == code then return l[2], l[3] end end return "English" end
-- Schrift: Eine fremde Schrift (kyrillisch, koreanisch, chinesisch) braucht ihre eigene Datei, sie liegt jedem Client bei
function G.LangFont(code) local _, f = G.LangName(code) return code ~= client and f or STANDARD_TEXT_FONT end
function G.Font() return G.LangFont(lang) end

-- Namen, die das Spiel selbst kennt, kommen vom Spiel: Berufe immer, der Rest nur in der Sprache des Spiels
local function spell(id)
	local fn = C_Spell and C_Spell.GetSpellName
	local ok, v = pcall(fn or error, id)
	return ok and type(v) == "string" and v ~= "" and v or nil
end
local function item(id) local n = G.ItemName and G.ItemName(id) return n and n:sub(1, 1) ~= "#" and n or nil end
local function map(id)
	local ok, v = pcall(function() return C_Map.GetMapInfo(id).name end)
	return ok and type(v) == "string" and v ~= "" and v or nil
end
local function global(k) local v = _G[k] return type(v) == "string" and v ~= "" and v or nil end
local ALWAYS = { CAT_ench = function() return spell(7411) end, CAT_Lock = function() return spell(1804) end }
local GAME = {
	THEME_STORMWIND = function() return map(1453) end, THEME_ORGRIMMAR = function() return map(1454) end, THEME_FORGE = function() return map(1455) end,
	SUB_Cool = function() local a, b = item(12360), item(14342) return a and b and a .. ", " .. b end,
	T_str = function() return global("SPELL_STAT1_NAME") end, T_agi = function() return global("SPELL_STAT2_NAME") end, T_sta = function() return global("SPELL_STAT3_NAME") end,
	T_int = function() return global("SPELL_STAT4_NAME") end, T_spi = function() return global("SPELL_STAT5_NAME") end, T_armor = function() return global("ARMOR") end,
}
local TRADE_TEXT = { deDE = { "Wird nicht gehandelt", "Handeln" } }
local function fill(v)
	local own = TRADE_TEXT[lang] or { "Will not be traded", "Trade" }
	return (v:gsub("{slot}", function() return global("TRADEFRAME_NOT_MODIFIED_TEXT") or own[1] end):gsub("{trade}", function() return global("TRADE") or own[2] end))
end
local L = setmetatable({}, { __index = function(_, k)
	local v = cache[k]
	if v then return v end
	local fn = ALWAYS[k] or lang == client and GAME[k]
	v = fn and fn()
	if not v then
		local text = cur[k] or EN[k]
		if not text then return k end
		if fn then return text end -- das Spiel hat den Namen vielleicht gleich geladen
		v = fill(text)
	end
	cache[k] = v
	return v
end })
G.L, G.EN, G.DE = L, EN, DE
G.UseLang()
