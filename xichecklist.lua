_addon.name     = 'xichecklist'
_addon.author   = 'HiPotion'
_addon.version  = '0.26.2'
_addon.commands = {'xichecklist', 'xic', 'checklist'}

require('sets')
packets = require('packets')
local config = require('config')
res = require('resources')
require('chat')

-- Defaults
addon_settings = {}
addon_settings.ui_scale = 1
addon_settings.pos = {}
addon_settings.pos.x = 50
addon_settings.pos.y = 80
addon_settings.visibility = true
addon_settings.showcompleted = false -- true = display completed items listed in green
addon_settings.showexcluded = false -- true = display excluded Titles and Crafting shield KIs
addon_settings.checkins_days = 0 -- 0 = talking to an NPC once is enough; N = NPC is due again after N days
addon_settings.debug = false -- true = log update errors in chat
addon_settings.announce_new_items = true -- true = chat line when an item is newly completed, added or removed, or a level goes up
addon_settings.enable_timeline = true -- true = save newly completed, added or removed items with their time, for the Timeline tab
addon_settings.timeline_master_level_step = 5 -- a master level goes in the timeline every 5 levels and at 50, 0 = only at 50
--addon_settings.language = "en" -- "en" or "ja"


addon_settings = config.load(addon_settings)
--addon_lang = addon_settings.language == "ja" and "ja" or "en"
addon_lang = "en"

---what is saved for a new character, addon_clear() copies it to player_checklist
default_player_checklist = {
	-- most initial values are zero, to be updated by addon
	mastery_rank = 0,
	playtime = 0,
	mentor_rank_completed = 0,
	mentor_rank_total = 3,
	-- Missions
	bastokmissions_completed = 0,
	bastokmissions_total = 0,
	sandoriamissions_completed = 0,
	sandoriamissions_total = 0,
	windurstmissions_completed = 0,
	windurstmissions_total = 0,
	zilartmissions_completed = 0,
	zilartmissions_total = 0,
	copmissions_completed = 0,
	copmissions_total = 0,
	ahturhganmissions_completed = 0,
	ahturhganmissions_total = 0,
	wotgmissions_completed = 0,
	wotgmissions_total = 0,
	acpmissions_completed = 0,
	acpmissions_total = 0,
	mkdmissions_completed = 0,
	mkdmissions_total = 0,
	asamissions_completed = 0,
	asamissions_total = 0,
	soamissions_completed = 0,
	soamissions_total = 0,
	rovmissions_completed = 0,
	rovmissions_total = 0,
	tvrmissions_completed = 0,
	tvrmissions_total = 0,
	-- Quests
	bastok_completed = 0,
	bastok_total = 0,
	sandoria_completed = 0,
	sandoria_total = 0,
	windurst_completed = 0,
	windurst_total = 0,
	jeuno_completed = 0,
	jeuno_total = 0,
	ahturhgan_completed = 0,
	ahturhgan_total = 0,
	assaults_completed = 0,
	assaults_total = 0,
	crystalwar_completed = 0,
	crystalwar_total = 0,
	outlands_completed = 0,
	outlands_total = 0,
	other_completed = 0,
	other_total = 0,
	abysseaquests_completed = 0,
	abysseaquests_total = 0,
	adoulin_completed = 0,
	adoulin_total = 0,
	coalition_completed = 0,
	coalition_total = 0,
	campaign_completed = 0,
	campaign_total = 0,
	-- Key items
	Permanent_Key_Items_completed = 0,
	Permanent_Key_Items_total = 0,
	Magical_Maps_completed = 0,
	Magical_Maps_total = 0,
	Mounts_completed = 0,
	Mounts_total = 0,
	Claim_Slips_completed = 0,
	Claim_Slips_total = 0,
	Active_Effects_completed = 0,
	Active_Effects_total = 0,
	Abyssea_completed = 0,
	Abyssea_total = 0,
	Voidwatch_completed = 0,
	Voidwatch_total = 0,
	Mog_Garden_completed = 0,
	Mog_Garden_total = 0,
	MedalOfAltana_completed = 0,
	MedalOfAltana_total = 1,
	-- Magic / Corsair Roll / PUP attachments
	WhiteMagic_completed = 0,
	WhiteMagic_total = 0,
	BlackMagic_completed = 0,
	BlackMagic_total = 0,
	SummonerPact_completed = 0,
	SummonerPact_total = 0,
	Ninjutsu_completed = 0,
	Ninjutsu_total = 0,
	BardSong_completed = 0,
	BardSong_total = 0,
	BlueMagic_completed = 0,
	BlueMagic_total = 0,
	Geomancy_completed = 0,
	Geomancy_total = 0,
	Trust_completed = 0,
	Trust_total = 0,
	CorsairRoll_completed = 0,
	CorsairRoll_total = 31,
	pupattachments_completed = 0,
	pupattachments_total = 127,
	-- Exp
	meritpoints_completed = 0,
	meritpoints_total = 919,
	jobpoints_completed = 0,
	jobpoints_total = 22,
	masterlevels_completed = 0,
	masterlevels_total = 1100,
	masterlevels_highest = 0,
	-- Skills
	craftingskills_completed = 0,
	craftingskills_total = 790,
	combatskills_completed = 0,
	combatskills_total = 0,
	combatskills_detailcompleted = 0,
	combatskills_detailstotal = 0,
	combat_skills = {
		["Hand-to-Hand_completed"] = 0,
		["Hand-to-Hand_total"] = 424 + 16 + 50, -- [A+] MNK PUP
		["Dagger_completed"] = 0,
		["Dagger_total"] = 424 + 16 + 50, -- [A+] THF DNC
		["Sword_completed"] = 0,
		["Sword_total"] = 424 + 16 + 50, -- [A+] PLD BLU
		["Great_Sword_completed"] = 0,
		["Great_Sword_total"] = 424 + 16 + 50, -- [A+] RUN
		["Axe_completed"] = 0,
		["Axe_total"] = 424 + 16 + 50, -- [A+] BST
		["Great_Axe_completed"] = 0,
		["Great_Axe_total"] = 424 + 16 + 50, -- [A+] WAR
		["Scythe_completed"] = 0,
		["Scythe_total"] = 424 + 16 + 50, -- [A+] DRK
		["Polearm_completed"] = 0,
		["Polearm_total"] = 424 + 16 + 50, -- [A+] DRG
		["Katana_completed"] = 0,
		["Katana_total"] = 424 + 16 + 50, -- [A+] NIN
		["Great_Katana_completed"] = 0,
		["Great_Katana_total"] = 424 + 16 + 50, -- [A+] SAM
		["Club_completed"] = 0,
		["Club_total"] = 417 + 16 + 50, -- [A] PLD
		["Staff_completed"] = 0,
		["Staff_total"] = 417 + 16 + 50, -- [A] PLD
		--["Automaton_Melee_completed"] = 0,
		--["Automaton_Melee_total"] = 417 + 16 + 50, -- [A] PUP
		--["Automaton_Archery_completed"] = 0,
		--["Automaton_Archery_total"] = 417 + 16 + 50, -- [A] PUP
		--["Automaton_Magic_completed"] = 0,
		--["Automaton_Magic_total"] = 424 + 16 + 50, -- [A+] PUP
		["Archery_completed"] = 0,
		["Archery_total"] = 424 + 16 + 50, -- [A+] RNG
		["Marksmanship_completed"] = 0,
		["Marksmanship_total"] = 424 + 16 + 50, -- [A+] RNG
		["Throwing_completed"] = 0,
		["Throwing_total"] = 424 + 16 + 50, -- [A+] NIN
		["Guard_completed"] = 0,
		["Guard_total"] = 417 + 16 + (5+8+10+13) + 50, -- [A] MNK
		["Evasion_completed"] = 0,
		["Evasion_total"] = 424 + 16 + 50, -- [A+] THF
		["Shield_completed"] = 0,
		["Shield_total"] = 424 + 16 + 50, -- [A+] PLD
		["Parrying_completed"] = 0,
		["Parrying_total"] = 424 + 16 + 50, -- [A+] RUN
		["Divine_Magic_completed"] = 0,
		["Divine_Magic_total"] = 417 + 16 + (5+8+10+13) + 50, -- [A] WHM
		["Healing_Magic_completed"] = 0,
		["Healing_Magic_total"] = 424 + 16 + (5+8+10+13) + 50, -- [A+] WHM
		["Enhancing_Magic_completed"] = 0,
		["Enhancing_Magic_total"] = 404 + 16 + (5+8+10+13) + 50, -- [B+] RDM
		["Enfeebling_Magic_completed"] = 0,
		["Enfeebling_Magic_total"] = 424 + 16 + (5+8+10+13) + 50, -- [A+] RDM
		["Elemental_Magic_completed"] = 0,
		["Elemental_Magic_total"] = 424 + 16 + (5+8+10+13) + 50, -- [A+] BLM
		["Dark_Magic_completed"] = 0,
		["Dark_Magic_total"] = 417 + 16 + (5+8+10+13) + 50, -- [A] BLM DRK
		["Summoning_Magic_completed"] = 0,
		["Summoning_Magic_total"] = 417 + 16 + (5+8+10+13) + 50, -- [A] SMN
		["Ninjutsu_completed"] = 0,
		["Ninjutsu_total"] = 417 + 16 + (5+8+10+13) + 50, -- [A] NIN
		["Singing_completed"] = 0,
		["Singing_total"] = 373 + 16 + (5+8+10+13) + 50, -- [C] BRD
		["Stringed_Instrument_completed"] = 0,
		["Stringed_Instrument_total"] = 373 + 16 + (5+8+10+13) + 50, -- [C] BRD
		["Wind_Instrument_completed"] = 0,
		["Wind_Instrument_total"] = 373 + 16 + (5+8+10+13) + 50, -- [C] BRD
		["Blue_Magic_completed"] = 0,
		["Blue_Magic_total"] = 424 + 16 + (5+8+10+13) + 50, -- [A+] BLU
		["Geomancy_completed"] = 0,
		["Geomancy_total"] = 373 + 16 + (5+8+10+13) + 50, -- [C] GEO
		["Handbell_completed"] = 0,
		["Handbell_total"] = 373 + 16 + (5+8+10+13) + 50, -- [C] GEO
	},
	-- Alter Ego
	alter_ego_points_completed = 0,
	alter_ego_points_total = 660,
	alter_ego_points = {},
	celestite_completed = 0,
	celestite_total = 0,
	-- Warps
	zones_completed = 0,
	zones_total = 0,
	homepoints_completed = 0,
	homepoints_total = 0,
	survivalguides_completed = 0,
	survivalguides_total = 0,
	waypoints_completed = 0,
	waypoints_total = 0,
	telepoints_completed = 0,
	telepoints_total = 0,
	cavernousmaws_completed = 0,
	cavernousmaws_total = 9,
	lycopodium_completed = 0,
	lycopodium_total = 3,
	eschanportals_completed = 0,
	eschanportals_total = 0,
	-- unknown warp/map-related
	unknownwarps_unlocked = 0, -- not using _completed or _total, to avoid being calculated in total checklist progress
	unknownwarps_unlockable = 0,
	-- Monstrosity
	racejobinstincts_completed = 0,
	racejobinstincts_total = 0,
	monsterlevels_completed = 0,
	monsterlevels_total = 0,
	monstervariants_completed = 0,
	monstervariants_total = 0,
	monsterinstincts_completed = 0,
	monsterinstincts_total = 0,
	-- RoE
	roe_completed = 0,
	roe_total = 0,
	-- MMM
	mmmvouchers_completed = 0,
	mmmvouchers_total = 0,
	mmmrunes_completed = 0,
	mmmrunes_total = 0,
	-- NPC Menus
	mmm_mazecount_completed = 0,
	mmm_mazecount_total = 1000,
	wingskill_completed = 0,
	wingskill_total = 100,
	titles_completed = 0,
	titles_total = 0,
	outposts_completed = 0,
	outposts_total = 0,
	protowaypoints_completed = 0,
	protowaypoints_total = 0,
	fishes_completed = 0,
	fishes_total = 164,
	meebleburrows_completed = 0,
	meebleburrows_total = 0,
	atmacite_completed = 0,
	atmacite_total = 600,
	sheola_completed = 0,
	sheola_total = 0,
	sheolb_completed = 0,
	sheolb_total = 0,
	sheolc_completed = 0,
	sheolc_total = 0,
	sheolgaol_completed = 0,
	sheolgaol_total = 425,
	vorseals_completed = 0,
	vorseals_total = 0,
	ergonlocus_completed = 0,
	ergonlocus_total = 30,
	emporox_completed = 0,
	emporox_total = 0,
	titles = {}, -- {TitleId = true}
	outposts_unlocks = {}, -- {Menu Parameter Byte = true}
	protowaypoints_unlocks = {}, -- {Menu Parameter Byte = true}
	fishes_caught = {}, -- {Fish_ItemId = true}
	meeble_completed = {
		Sauromugue_Champaign = {},
		Batallia_Downs = {},
	},
	atmacite_levels = {},
	sheolabc = { --['Option Index'] = {[menu byte index] = value,},
		['2'] = {},
		['4'] = {},
		['5'] = {},
		['7'] = {},
	},
	sheolgaol = { --['Option Index'] = {[menu byte index] = true,},
		['8'] = {},
		['9'] = {},
		['10'] = {},
	},
	vorseals = {}, -- {Menu Parameter nibble = value}
	ergonlocus = {},
	emporox_unlocks = {}, -- {Menu Parameter Byte = true}
	abysseaconflux_completed = 0,
	abysseaconflux_total = 75,
	abysseaconflux_unlocks = { -- [zone id] = {menu bit index}
		["15"] = {}, -- Abyssea - Konschtat
		["45"] = {}, -- Abyssea - Tahrongi
		["132"] = {}, -- Abyssea - La Theine
		["215"] = {}, -- Abyssea - Attohwa
		["216"] = {}, -- Abyssea - Misareaux
		["217"] = {}, -- Abyssea - Vunkerl
		["218"] = {}, -- Abyssea - Altepa
		["253"] = {}, -- Abyssea - Uleguerand
		["254"] = {}, -- Abyssea - Grauberg
	},
	--
	corsairrolls = {},
	pup_attachments = {},
	master_levels = {}, -- {job = master level}, to tell which job went up
	talk_to_npc_time = {}, -- {npc key = os.time() of last visit}
	packets = {}, -- {packet key = whole zone-in packet as hex text}, sent again on load so nothing waits for a zone change
	talk_to_npc = {
		outpostnpc = false,
		chatnachoq = false,
		protowaypoint = false,
		meeble_sauromugue = false,
		meeble_batallia = false,
		katsunaga = false,
		atmacite_refiner = false,
		chocobokid = false,
		['Aligi-Kufongi'] = false,
		['Koyol-Futenol'] = false,
		['Tamba-Namba'] = false,
		['Bhio_Fehriata'] = false,
		['Cattah_Pamjah'] = false,
		['Moozo-Koozo'] = false,
		['Styi_Palneh'] = false,
		['Burute-Sorute'] = false,
		['Tuh_Almobankha'] = false,
		['Zuah_Lepahnyu'] = false,
		['Shupah_Mujuuk'] = false,
		['Yulon-Polon'] = false,
		['Willah_Maratahya'] = false,
		['Eron-Tomaron'] = false,
		['Quntsu-Nointsu'] = false,
		['Debadle-Levadle'] = false,
		sheola = false,
		sheolb = false,
		sheolc = false,
		sheolgaol = false,
		vorseals = false,
		ergonlocus = false,
		emporox = false,
		['veridicalconflux_15'] = false,
		['veridicalconflux_45'] = false,
		['veridicalconflux_132'] = false,
		['veridicalconflux_215'] = false,
		['veridicalconflux_216'] = false,
		['veridicalconflux_217'] = false,
		['veridicalconflux_218'] = false,
		['veridicalconflux_253'] = false,
		['veridicalconflux_254'] = false,
		pupattachments = false,
		corsairrolls = false,
	},
}

---every category (subtab) by its key: the name shown and the total shown before the first update
---@type table<string, {name: string, completed: integer, total: integer}>
defaulttab_logs = {
	sandoriamissions = {name = 'San d\'Oria Missions', completed = 0, total = 0},
	bastokmissions = {name = 'Bastok Missions', completed = 0, total = 0},
	windurstmissions = {name = 'Windurst Missions', completed = 0, total = 0},
	zilartmissions = {name = 'RotZ Missions', completed = 0, total = 0},
	copmissions = {name = 'CoP Missions', completed = 0, total = 0},
	assaults = {name = 'Assault Missions', completed = 0, total = 0},
	ahturhganmissions = {name = 'ToAU Missions', completed = 0, total = 0},
	campaign = {name = 'Campaign Ops', completed = 0, total = 0},
	wotgmissions = {name = 'WotG Missions', completed = 0, total = 0},
	acpmissions = {name = 'ACP Missions', completed = 0, total = 0},
	mkdmissions = {name = 'MKD Missions', completed = 0, total = 0},
	asamissions = {name = 'ASA Missions', completed = 0, total = 0},
	soamissions = {name = 'SoA Missions', completed = 0, total = 0},
	rovmissions = {name = 'RoV Missions', completed = 0, total = 0},
	tvrmissions = {name = 'TVR Missions', completed = 0, total = 0},
	sandoria = {name = 'San d\'Oria Quests', completed = 0, total = 0},
	bastok = {name = 'Bastok Quests', completed = 0, total = 0},
	windurst = {name = 'Windurst Quests', completed = 0, total = 0},
	jeuno = {name = 'Jeuno Quests', completed = 0, total = 0},
	ahturhgan = {name = 'Aht Urhgan Quests', completed = 0, total = 0},
	crystalwar = {name = 'Crystal War Quests', completed = 0, total = 0},
	outlands = {name = 'Outlands Quests', completed = 0, total = 0},
	other = {name = 'Other Quests', completed = 0, total = 0},
	abysseaquests = {name = 'Abyssea Quests', completed = 0, total = 0},
	adoulin = {name = 'Adoulin Quests', completed = 0, total = 0},
	coalition = {name = 'Coalition Assignments', completed = 0, total = 0},
	atmacite = {name = 'Atmacite Levels', completed = 0, total = 600},
	zones = {name = 'Zones Visited', completed = 0, total = 0},
	homepoints = {name = 'Home Points', completed = 0, total = 0},
	survivalguides = {name = 'Survival Guides', completed = 0, total = 0},
	waypoints = {name = 'Adoulin Waypoint', completed = 0, total = 0},
	telepoints = {name = 'Telepoints', completed = 0, total = 0},
	cavernousmaws = {name = 'Cavernous Maws', completed = 0, total = 0},
	unknownwarps = {name = 'Unknown Warps/Map-related', completed = 0, total = 0},
	lycopodium = {name = 'Lycopodium', completed = 0, total = 0},
	eschanportals = {name = 'Eschan Portals', completed = 0, total = 0},
	outposts = {name = 'Outpost Warps', completed = 0, total = 0},
	protowaypoints = {name = 'Proto-Waypoints', completed = 0, total = 0},
	titles = {name = 'Titles', completed = 0, total = 0},
	titles_by_content = {name = 'Titles by content (Sum)', completed = 0, total = 0},
	titles_by_content_detailed = {name = 'Titles by content', completed = 0, total = 0},
	fishes = {name = 'Types of Fishes Caught', completed = 0, total = 164},
	monsterlevels = {name = 'Species Levels', completed = 0, total = 0},
	monstervariants = {name = 'Monster Variants', completed = 0, total = 0},
	racejobinstincts = {name = 'Race / Job Instincts', completed = 0, total = 0},
	monsterinstincts = {name = 'Monster Instincts', completed = 0, total = 0},
	roe = {name = 'RoE', completed = 0, total = 0},
	mmm_mazecount = {name = 'MMM Maze count', completed = 0, total = 1000},
	mmmvouchers = {name = 'MMM Vouchers Unlocked', completed = 0, total = 0},
	mmmrunes = {name = 'MMM Runes Unlocked', completed = 0, total = 0},
	meebleburrows = {name = 'Meeble Burrows', completed = 0, total = 0},
	sheola = {name = 'Sheol A', completed = 0, total = 0},
	sheolb = {name = 'Sheol B', completed = 0, total = 0},
	sheolc = {name = 'Sheol C', completed = 0, total = 0},
	sheolgaol = {name = 'Sheol Gaol Vengeance', completed = 0, total = 425},
	vorseals = {name = 'Eschan Vorseals', completed = 0, total = 0},
	ergonlocus = {name = 'Ergon Locus', completed = 0, total = 0},
	emporox = {name = 'Emporox Goodness', completed = 0, total = 0},
	WhiteMagic = {name = 'White Magic', completed = 0, total = 0},
	BlackMagic = {name = 'Black Magic', completed = 0, total = 0},
	SummonerPact = {name = 'Summoner Pacts', completed = 0, total = 0},
	Ninjutsu = {name = 'Ninjutsu', completed = 0, total = 0},
	BardSong = {name = 'Bard Songs', completed = 0, total = 0},
	BlueMagic = {name = 'Blue Magic', completed = 0, total = 0},
	Geomancy = {name = 'Geomancy', completed = 0, total = 0},
	Trust = {name = 'Trust Magic', completed = 0, total = 0},
	CorsairRoll = {name = 'Corsair Rolls', completed = 0, total = 31},
	pupattachments = {name = 'PUP Attachments', completed = 0, total = 127},
	MedalOfAltana = {name = 'Medal Of Altana', completed = 0, total = 1},
	Permanent_Key_Items = {name = 'Permanent Key Items', completed = 0, total = 0},
	Magical_Maps = {name = 'Magical Maps', completed = 0, total = 0},
	Mounts = {name = 'Mounts', completed = 0, total = 0},
	Active_Effects = {name = 'Active Effects', completed = 0, total = 0},
	Voidwatch = {name = 'Voidwatch', completed = 0, total = 0},
	Abyssea = {name = 'Abyssea', completed = 0, total = 0},
	Mog_Garden = {name = 'Mog Garden', completed = 0, total = 0},
	Claim_Slips = {name = 'Claim Slips', completed = 0, total = 0},
	jobpoints = {name = 'Job Points', completed = 0, total = 22},
	masterlevels = {name = 'Master Levels', completed = 0, total = 1100},
	abysseaconflux = {name = 'Abyssea Conflux', completed = 0, total = 75},
	combatskills = {name = 'Combat Skills', completed = 0, total = 0},
	celestite = {name = 'Celestite', completed = 0, total = 0},
	alter_ego_points = {name = 'Alter Ego Points', completed = 0, total = 0},
	wingskill = {name = 'Wing Skill', completed = 0, total = 100},
	checkins = {name = 'Check-ins', completed = 0, total = 0},
	timeline = {name = 'Timeline', completed = 0, total = 0},
}

---the help lines of each category: {text, talk_to_npc key, condition function}, HelpLine.convert_all() turns them into HelpLine objects
---@type table<string, table[]>
addonhelptext = {
	titles = {
		{'You must talk to \\cs(255,255,255)Aligi-Kufongi\\cr @ \\cs(50,150,255)Tavnazian Safehold (H-9)\\cr', 'Aligi-Kufongi'},
		{'You must talk to \\cs(255,255,255)Koyol-Futenol\\cr @ \\cs(50,150,255)Aht Urhgan Whitegate (E-9)\\cr', 'Koyol-Futenol'},
		{'You must talk to \\cs(255,255,255)Tamba-Namba\\cr @ \\cs(50,150,255)Southern San d\'Oria (S) (L-8)\\cr', 'Tamba-Namba'},
		{'You must talk to \\cs(255,255,255)Bhio Fehriata\\cr @ \\cs(50,150,255)Bastok Markets (S) (I-10)\\cr', 'Bhio_Fehriata'},
		{'You must talk to \\cs(255,255,255)Cattah Pamjah\\cr @ \\cs(50,150,255)Windurst Waters (S) (G-10)\\cr', 'Cattah_Pamjah'},
		{'You must talk to \\cs(255,255,255)Moozo-Koozo\\cr @ \\cs(50,150,255)Southern San d\'Oria (K-6)\\cr', 'Moozo-Koozo'},
		{'You must talk to \\cs(255,255,255)Styi Palneh\\cr @ \\cs(50,150,255)Port Bastok (I-7)\\cr', 'Styi_Palneh'},
		{'You must talk to \\cs(255,255,255)Burute-Sorute\\cr @ \\cs(50,150,255)Windurst Walls (H-10)\\cr', 'Burute-Sorute'},
		{'You must talk to \\cs(255,255,255)Tuh Almobankha\\cr @ \\cs(50,150,255)Lower Jeuno (I-8)\\cr', 'Tuh_Almobankha'},
		{'You must talk to \\cs(255,255,255)Zuah Lepahnyu\\cr @ \\cs(50,150,255)Port Jeuno (J-8)\\cr', 'Zuah_Lepahnyu'},
		{'You must talk to \\cs(255,255,255)Shupah Mujuuk\\cr @ \\cs(50,150,255)Rabao (G-8)\\cr', 'Shupah_Mujuuk'},
		{'You must talk to \\cs(255,255,255)Yulon-Polon\\cr @ \\cs(50,150,255)Selbina (I-9)\\cr', 'Yulon-Polon'},
		{'You must talk to \\cs(255,255,255)Willah Maratahya\\cr @ \\cs(50,150,255)Mhaura (I-8)\\cr', 'Willah_Maratahya'},
		{'You must talk to \\cs(255,255,255)Eron-Tomaron\\cr @ \\cs(50,150,255)Kazham (G-7)\\cr', 'Eron-Tomaron'},
		{'You must talk to \\cs(255,255,255)Quntsu-Nointsu\\cr @ \\cs(50,150,255)Norg (G-7)\\cr', 'Quntsu-Nointsu'},
		{'You must talk to \\cs(255,255,255)Debadle-Levadle\\cr @ \\cs(50,150,255)Western Adoulin (H-8)\\cr', 'Debadle-Levadle'},
	},
	meebleburrows = {
		{'You must talk to \\cs(255,255,255)Burrow Investigator\\cr @ \\cs(50,150,255)Upper Jeuno (I-8)\\cr', 'meeble_sauromugue'},
		{'Menu: Review expedition specifics -> \\cs(255,255,255)Sauromugue Champaign\\cr', 'meeble_sauromugue'},
		{'You must talk to \\cs(255,255,255)Burrow Investigator\\cr @ \\cs(50,150,255)Upper Jeuno (I-8)\\cr', 'meeble_batallia'},
		{'Menu: Review expedition specifics -> \\cs(255,255,255)Batallia Downs\\cr', 'meeble_batallia'},
	},
	sheola = {
		{'You must talk to \\cs(255,255,255)???\\cr @ \\cs(50,150,255)Rabao (I-8)\\cr (Status Report: Moogle Mastery)', 'sheola'},
	},
	sheolb = {
		{'You must talk to \\cs(255,255,255)???\\cr @ \\cs(50,150,255)Rabao (I-8)\\cr (Status Report: Moogle Mastery)', 'sheolb'},
	},
	sheolc = {
		{'You must talk to \\cs(255,255,255)???\\cr @ \\cs(50,150,255)Rabao (I-8)\\cr (Status Report: Moogle Mastery)', 'sheolc'},
	},
	sheolgaol = {
		{'You must talk to \\cs(255,255,255)???\\cr @ \\cs(50,150,255)Rabao (I-8)\\cr (Status Report: Sheol Gaol)', 'sheolgaol'},
	},
	vorseals = {
		{'You must talk to \\cs(255,255,255)Shiftrix\\cr @ \\cs(50,150,255)Reisenjima (F-12)\\cr', 'vorseals'},
	},
	outposts = {
		{'You must talk to any \\cs(255,255,255)Outpost Teleporter NPC\\cr @ \\cs(50,150,255)three nations\\cr.', 'outpostnpc'},
	},
	protowaypoints = {
		{'You must talk to any \\cs(255,255,255)Proto-Waypoint\\cr.', 'protowaypoint'},
	},
	fishes = {
		{'You must talk to \\cs(255,255,255)Katsunaga\\cr @ \\cs(50,150,255)Mhaura (H-9)\\cr \\cs(255,255,255)(Menu: Types of fishes caught)\\cr', 'katsunaga'},
	},
	atmacite = {
		{'You must talk to any \\cs(255,255,255)Atmacite Refiner\\cr \\cs(50,150,255)(Menu: Enrich Atmas)\\cr', 'atmacite_refiner'},
	},
	ergonlocus = {
		{'You must talk to \\cs(255,255,255)Rienne\\cr @ \\cs(50,150,255)Western Adoulin (J-9)\\cr', 'ergonlocus'},
	},
	emporox = {
		{'You must talk to \\cs(255,255,255)Emporox\\cr @ \\cs(50,150,255)Reisenjima #8\\cr', 'emporox'},
	},
	abysseaconflux = {
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Konschtat\\cr', 'veridicalconflux_15'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Tahrongi\\cr', 'veridicalconflux_45'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - La Theine\\cr', 'veridicalconflux_132'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Attohwa\\cr', 'veridicalconflux_215'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Misareaux\\cr', 'veridicalconflux_216'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Vunkerl\\cr', 'veridicalconflux_217'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Altepa\\cr', 'veridicalconflux_218'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Uleguerand\\cr', 'veridicalconflux_253'},
		{'You must talk to \\cs(255,255,255)Veridical Conflux #01\\cr @ \\cs(50,150,255)Abyssea - Grauberg\\cr', 'veridicalconflux_254'},
	},
	mmm_mazecount = {
		{'You must talk to any \\cs(255,255,255)Chatnachoq\\cr @ \\cs(50,150,255)Lower Jeuno (H-9) \\cr', 'chatnachoq'},
	},
	wingskill = {
		{'You must talk to any \\cs(255,255,255)Chocobo stats NPC\\cr @ \\cs(50,150,255)Nations Chocobo Stables\\cr', 'chocobokid'},
	},
	pupattachments = {
		{'Change to \\cs(255,255,255)Puppetmaster\\cr (main job) and open \\cs(50,150,255)Automaton Equipment\\cr menu', 'pupattachments'},
	},
	CorsairRoll = {
		{'Change to \\cs(255,255,255)Corsair\\cr (main or sub job) once to register your rolls', 'corsairrolls'},
	},
	timeline = {
		{'Enable timeline by \\cs(255,255,255)//xic timeline\\cr', nil, function() return addon_settings.enable_timeline == true end},
	},
}

require('libs/ui')
require('libs/util')
local TabLog = require('libs/tab_log')
local HelpLine = require('libs/help_line')
local IncomingPacket = require('libs/incoming_packet')
local timeline = require('libs/timeline')
help_lines = HelpLine.convert_all(addonhelptext) -- every help line, for the Check-ins tab
require('libs/packets_handlers')
menus_util = require('libs/menus_handlers')

---the words each //xic command answers to
local cmds = {
	help = S{'help','h'},
	hide = S{'hide'},
	show = S{'show'},
	copy = S{'copy'},
	log = S{'log'},
	showcompleted = S{'showcompleted'},
	showexcluded = S{'showexcluded'},
	scale = S{'scale'},
	find = S{'find', 'search'},
	checkindays = S{'checkindays'},
	save = S{'save'},
	debug = S{'debug'},
	timeline = S{'timeline'},
}

---build the id lists the categories are listed from (titles, key items, spells, ...), on load and when //xic showexcluded changes
addon_setup = function()
	-- setup value instead of recalling/filtering them everytime
	local keyitem_exclusions = require('maps/keyitems_exclusions')
	local spells_exclusions = require('maps/spells_exclusions')
	local titlesexclusions = require('maps/titles_exclusions')
	local roe_exclusions = require('maps/roe_exclusions')
	
	titleids = L(res.titles:filter(function(title)
		local exclusions = titlesexclusions
		if addon_settings.showexcluded then
			exclusions = S{}
		end
		return not exclusions:contains(title.id)
	end):keyset()):sort()
	res_keyitems = res.key_items:filter(function(keyitem)
		local hidden = addon_settings.showexcluded and S{} or keyitem_exclusions.hidden
		return not keyitem_exclusions.excluded:contains(keyitem.id) and not hidden:contains(keyitem.id)
	end)
	corsairrollsids = L(res.job_abilities:filter(function(job_ability)
		return job_ability.type == "CorsairRoll"
	end):keyset()):sort()
	spellids = L(res.spells:filter(function(spell)
		return (not spell.unlearnable) and (not spells_exclusions[spell.id])
	end):keyset()):sort()
	res_combatskills = res.skills:filter(function(skill)
		return (skill.category == 'Combat') or (skill.category == 'Magic') --or (skill.category == 'Puppet')
	end)
	mmmvouchersids = L(res.items:filter(function(item)
		return item.type == 24
	end):keyset()):sort()
	mmmrunesids = L(res.items:filter(function(item)
		return item.type == 25
	end):keyset()):sort()
	celestiteids = L(res.items:filter(function(item)
		return item.type == 32
	end):keyset()):sort()
	pupattachmentsids = L(res.items:filter(function(item)
		return item.category == "Automaton"
	end):keyset()):sort()
	roeids = L{}
	for _, cat in pairs(res.roe_categories) do
		if cat.objectives and not roe_exclusions.excluded_categories:contains(cat.id) then
			for _, id in ipairs(cat.objectives) do
				if not roe_exclusions.excluded:contains(id) then
					roeids:append(id)
				end
			end
		end
	end
	roeids:sort()
	monstrosity_speciesids = L(res.monstrosity:filter(function(monster)
		return monster.id == monster.species and not monster.unlearnable
	end):keyset()):sort()
	monstrosity_variantsids = L(res.monstrosity:filter(function(monster)
		return monster.id ~= monster.species and not monster.unlearnable
	end):keyset()):sort()
	racejobinstinctsids = L(res.items:filter(function(item)
		return item.type == 30 and item.id >= 30474
	end):keyset()):sort()
end
addon_setup()

---rebuild the rows of the Main tab from the saved counts
update_maintab = function()
	
	tabs[1].items = L{}
	
	append_maintab('Mastery Rank: %d', player_checklist.mastery_rank)
	append_maintab('Playtime: %d Days', player_checklist.playtime)
	append_maintab('Checklist Progress %d/%d', totalpoints())
	append_header(1, 'General')
	append_maintab('Mentor Rank: %d/%d', player_checklist.mentor_rank_completed, player_checklist.mentor_rank_total)
	append_maintab('roe')
	append_maintab('zones')
	append_maintab('Titles %d/%d', player_checklist.titles_completed, player_checklist.titles_total)
	append_maintab('Missions %d/%d', (player_checklist.sandoriamissions_completed+player_checklist.bastokmissions_completed+player_checklist.windurstmissions_completed+player_checklist.zilartmissions_completed+player_checklist.copmissions_completed+player_checklist.ahturhganmissions_completed+player_checklist.assaults_completed+player_checklist.wotgmissions_completed+player_checklist.acpmissions_completed+player_checklist.mkdmissions_completed+player_checklist.asamissions_completed+player_checklist.soamissions_completed+player_checklist.rovmissions_completed+player_checklist.tvrmissions_completed+player_checklist.campaign_completed), (player_checklist.sandoriamissions_total+player_checklist.bastokmissions_total+player_checklist.windurstmissions_total+player_checklist.zilartmissions_total+player_checklist.copmissions_total+player_checklist.ahturhganmissions_total+player_checklist.assaults_total+player_checklist.wotgmissions_total+player_checklist.acpmissions_total+player_checklist.mkdmissions_total+player_checklist.asamissions_total+player_checklist.soamissions_total+player_checklist.rovmissions_total+player_checklist.tvrmissions_total+player_checklist.campaign_total))
	append_maintab('Quests %d/%d', (player_checklist.bastok_completed+player_checklist.sandoria_completed+player_checklist.windurst_completed+player_checklist.jeuno_completed+player_checklist.ahturhgan_completed+player_checklist.crystalwar_completed+player_checklist.outlands_completed+player_checklist.other_completed+player_checklist.abysseaquests_completed+player_checklist.adoulin_completed+player_checklist.coalition_completed), (player_checklist.bastok_total+player_checklist.sandoria_total+player_checklist.windurst_total+player_checklist.jeuno_total+player_checklist.ahturhgan_total+player_checklist.crystalwar_total+player_checklist.outlands_total+player_checklist.other_total+player_checklist.abysseaquests_total+player_checklist.adoulin_total+player_checklist.coalition_total))
	append_maintab('Magic %d/%d', (player_checklist.WhiteMagic_completed+player_checklist.BlackMagic_completed+player_checklist.SummonerPact_completed+player_checklist.Ninjutsu_completed+player_checklist.BardSong_completed+player_checklist.BlueMagic_completed+player_checklist.Geomancy_completed+player_checklist.Trust_completed), (player_checklist.WhiteMagic_total+player_checklist.BlackMagic_total+player_checklist.SummonerPact_total+player_checklist.Ninjutsu_total+player_checklist.BardSong_total+player_checklist.BlueMagic_total+player_checklist.Geomancy_total+player_checklist.Trust_total))
	append_maintab('Warps %d/%d', (player_checklist.homepoints_completed+player_checklist.survivalguides_completed+player_checklist.waypoints_completed+player_checklist.telepoints_completed+player_checklist.cavernousmaws_completed+player_checklist.lycopodium_completed+player_checklist.eschanportals_completed+player_checklist.outposts_completed+player_checklist.protowaypoints_completed+player_checklist.abysseaconflux_completed), (player_checklist.homepoints_total+player_checklist.survivalguides_total+player_checklist.waypoints_total+player_checklist.telepoints_total+player_checklist.cavernousmaws_total+player_checklist.lycopodium_total+player_checklist.eschanportals_total+player_checklist.outposts_total+player_checklist.protowaypoints_total+player_checklist.abysseaconflux_total))
	
	append_header(1, 'Story')
	append_maintab('sandoriamissions')
	append_maintab('bastokmissions')
	append_maintab('windurstmissions')
	append_maintab('zilartmissions')
	append_maintab('copmissions')
	append_maintab('assaults')
	append_maintab('ahturhganmissions')
	append_maintab('campaign')
	append_maintab('wotgmissions')
	append_maintab('acpmissions')
	append_maintab('mkdmissions')
	append_maintab('asamissions')
	append_maintab('soamissions')
	append_maintab('rovmissions')
	append_maintab('tvrmissions')
	append_maintab('sandoria')
	append_maintab('bastok')
	append_maintab('windurst')
	append_maintab('jeuno')
	append_maintab('other')
	append_maintab('outlands')
	append_maintab('ahturhgan')
	append_maintab('crystalwar')
	append_maintab('abysseaquests')
	append_maintab('adoulin')
	append_maintab('coalition')
	
	append_header(1, 'Key Items')
	append_maintab('MedalOfAltana')
	append_maintab('Permanent_Key_Items')
	append_maintab('Magical_Maps')
	append_maintab('Mounts')
	append_maintab('Claim_Slips')
	append_maintab('Abyssea')
	append_maintab('Voidwatch')
	append_maintab('Mog_Garden')
	append_maintab('Active_Effects')
	append_maintab('atmacite')
	
	append_header(1, 'Magic')
	append_maintab('WhiteMagic')
	append_maintab('BlackMagic')
	append_maintab('SummonerPact')
	append_maintab('Ninjutsu')
	append_maintab('BardSong')
	append_maintab('BlueMagic')
	append_maintab('Geomancy')
	append_maintab('Trust')
	append_maintab('CorsairRoll')
	append_maintab('pupattachments')

	append_header(1, 'Leveling')
	append_maintab('Craft Skills %d/%d', player_checklist.craftingskills_completed, 790)
	append_maintab('wingskill')
	append_maintab('Merit Points %d/%d', player_checklist.meritpoints_completed, 919)
	append_maintab('jobpoints')
	append_maintab('Master Levels %d/%d (Highest: %d)', player_checklist.masterlevels_completed, 1100, player_checklist.masterlevels_highest)
	append_maintab('alter_ego_points')
	append_maintab('celestite')
	append_maintab('combatskills')
	append_maintab('Combat Skills (detailed) %d/%d', player_checklist.combatskills_detailcompleted, player_checklist.combatskills_detailstotal)
	
	append_header(1, 'Warps')
	append_maintab('homepoints')
	append_maintab('survivalguides')
	append_maintab('waypoints')
	append_maintab('telepoints')
	append_maintab('cavernousmaws')
	append_maintab('lycopodium')
	append_maintab('eschanportals')
	append_maintab('outposts')
	append_maintab('protowaypoints')
	append_maintab('abysseaconflux')
	
	append_header(1, 'Other Content')
	append_maintab('fishes')
	append_maintab('ergonlocus')
	
	append_header(1, 'Monstrosity')
	append_maintab('monsterlevels')
	append_maintab('racejobinstincts')
	append_maintab('monstervariants')
	append_maintab('monsterinstincts')
	
	append_header(1, 'Battle Content')
	append_maintab('mmmvouchers')
	append_maintab('mmmrunes')
	append_maintab('mmm_mazecount')
	append_maintab('meebleburrows')
	append_maintab('sheola')
	append_maintab('sheolb')
	append_maintab('sheolc')
	append_maintab('sheolgaol')
	append_maintab('vorseals')
	append_maintab('emporox')
	
	append_header(1, 'Titles')
	append_maintab('titles')
	tabs[1].items:extend(tab_logs.titles_by_content.items)
end

---the IncomingPacket of every packet id the addon reads
---@type table<integer, IncomingPacket>
local incoming_packets = {}

-- visited zones
incoming_packets[0x008] = IncomingPacket.new({
	last_incoming = true,
	handle = function(self, data)
		self:remember('p008', data)
		log_visitedzones(data)
	end,
})

-- playtime
incoming_packets[0x00A] = IncomingPacket.new({
	handle = function(self, data)
		local parseddata = packets.parse('incoming', data)
		player_checklist.playtime = math.floor(parseddata['Abyssea Timestamp']/86400)
	end,
})

-- mastery rank
incoming_packets[0x01B] = IncomingPacket.new({
	handle = function(self, data)
		local parseddata = packets.parse('incoming', data)
		local rank = parseddata['Mastery Rank']
		if rank ~= player_checklist.mastery_rank then
			-- the first rank seen is only saved
			if player_checklist.mastery_rank > 0 then
				timeline.changed('Mastery Rank', nil, player_checklist.mastery_rank, rank)
			end
			player_checklist.mastery_rank = rank
			player_checklist:save()
		end
		player_checklist.mentor_rank_completed = parseddata['Mentor Icon']
	end,
})

-- PUP attachments
incoming_packets[0x044] = IncomingPacket.new({
	handle = function(self, data)
		local parseddata = packets.parse('incoming', data)
		if parseddata.Job == 18 and not parseddata.Subjob then -- if PUP main
			update_pupattachments(data)
		end
	end,
})

-- quests and missions
incoming_packets[0x056] = IncomingPacket.new({
	handle = function(self, data)
		local p = packets.parse('incoming', data)
		local log = quest_logs[p.Type]
		if not log then return end
		self:remember(('p056_%04x'):format(p.Type), data)
		if (p.Type == 0x00C0) then -- if Aht Urhgan Completed Quests / Assaults
			log_quests(log.area, p['Completed TOAU Quests'])
			log_quests('assaults', p['Completed Assaults'])
		elseif (p.Type == 0x00D0) then -- if Nation, Zilart Completed Missions
			log_quests('sandoriamissions', p['Completed San d\'Oria Missions'])
			log_quests('bastokmissions', p['Completed Bastok Missions'])
			log_quests('windurstmissions', p['Completed Windurst Missions'])
			log_quests('zilartmissions', p['Completed Zilart Missions'])
		elseif (p.Type == 0x00D8) then -- if TOAU, WOTG Completed Missions
			log_quests('ahturhganmissions', p['Completed TOAU Missions'])
			log_quests('wotgmissions', p['Completed WOTG Missions'])
		elseif (p.Type == 0xFFFE) then -- if TVR Current Missions
			log_missions('tvrmissions', p['Current TVR Mission'])
		elseif (p.Type == 0xFFFF) then -- if Other Current Missions
			log_missions('copmissions', p['Current COP Mission'])
			log_missions('acpmissions', p['Current ACP Mission'])
			log_missions('mkdmissions', p['Current MKD Mission'])
			log_missions('asamissions', p['Current ASA Mission'])
			log_missions('soamissions', p['Current SOA Mission'])
			log_missions('rovmissions', p['Current ROV Mission'])
		elseif (log.area == 'campaign1' or log.area == 'campaign2') then
			-- Campaign Ops come in two packets, gather both first
			self.state[log.area] = p['Quest Flags']
			if self.state.campaign1 and self.state.campaign2 then
				log_quests('campaign', self.state.campaign1 .. self.state.campaign2)
			end
		else
			log_quests(log.area, p['Quest Flags'])
		end
	end,
})

-- crafting and combat skills
incoming_packets[0x062] = IncomingPacket.new({
	handle = function(self, data)
		-- crafting skills
		local p = packets.parse('incoming', data)
		player_checklist.craftingskills_completed = p['Fishing Level']+p['Woodworking Level']+p['Smithing Level']+p['Goldsmithing Level']+p['Clothcraft Level']
		+p['Leathercraft Level']+p['Bonecraft Level']+p['Alchemy Level']+p['Cooking Level']+p['Synergy Level']
		-- combat skills
		if is_naked() and (windower.ffxi.get_player().main_job ~= 'MON') then
			for _, skill in pairs(res_combatskills) do
				local packet_name = skill.en .. ' Level'
				local xml_name = cleanspaces(skill.en) .. '_completed'
				if p[packet_name] > player_checklist.combat_skills[xml_name] then
					timeline.changed(defaulttab_logs.combatskills.name, skill[addon_lang], player_checklist.combat_skills[xml_name], p[packet_name])
					player_checklist.combat_skills[xml_name] = p[packet_name]
				end
			end
		end
	end,
})

-- warps and monstrosity
incoming_packets[0x063] = IncomingPacket.new({
	handle = function(self, data)
		local parseddata = packets.parse('incoming', data)
		-- do warps
		if (parseddata.Order == 6) then
			self:remember('p063_6', data)
			log_warps('homepoints', data)
			log_warps('survivalguides', data)
			log_warps('waypoints', data)
			log_warps('telepoints', data)
			log_warps('cavernousmaws', data)
			log_unknownwarps('unknownwarps', data)
			log_warps('lycopodium', data)
			log_warps('eschanportals', data)
		end
		-- do monstrosity, the levels come in two packets
		if (parseddata.Order == 3) then
			self:remember('p063_3', data)
			self.state.levels1 = parseddata['Monster Level Char field']
			log_monsterlevels(self.state.levels1, self.state.levels2)
			log_monsterinstincts(parseddata['Instinct Bitfield 1'])
		end
		if (parseddata.Order == 4) then
			self:remember('p063_4', data)
			self.state.levels2 = data:sub(0x08+1, 0x87+1)
			log_monsterlevels(self.state.levels1, self.state.levels2)
			log_variants(parseddata['Variants Bitfield'])
			log_racejobinstincts(parseddata['Instinct Bitfield 3'])
		end
	end,
})

-- npc menu
incoming_packets[0x033] = IncomingPacket.new({
	handle = function(self, data)
		menus_util.handle_npc_menu(data)
		xichecklist_updatemenulogs()
	end,
})
incoming_packets[0x034] = incoming_packets[0x033]

-- player info (updated when opening menu)
incoming_packets[0x061] = IncomingPacket.new({
	handle = function(self, data)
		local parseddata = packets.parse('incoming', data)
		menus_util.add_title(parseddata.Title)
		xichecklist_updatemenulogs()
	end,
})

-- npc submenu
incoming_packets[0x05C] = IncomingPacket.new({
	handle = function(self, data)
		if menu_current.npcindex then
			menus_util.handle_npc_submenu(data)
		end
		xichecklist_updatemenulogs()
	end,
})

-- RoE
incoming_packets[0x112] = IncomingPacket.new({
	handle = function(self, data)
		self.state.parts = self.state.parts or {}
		local parseddata = packets.parse('incoming', data)
		self:remember('p112_' .. parseddata.Order, data)
		-- the packet will be repeated four times, gather the data first
		self.state.parts[parseddata.Order + 1] = parseddata['RoE Quest Bitfield']
		if #self.state.parts == 4 then
			log_roe(table.concat(self.state.parts))
		end
	end,
})

-- MMM
incoming_packets[0x0AD] = IncomingPacket.new({
	last_incoming = true,
	handle = function(self, data)
		self:remember('p0ad', data)
		log_mmmvouchers(data:sub(0x04+1, 0x0B+1))
		log_mmmrunes(data:sub(0x0C+1, 0x4B+1))
	end,
})

-- clear npc menu
incoming_packets[0x052] = IncomingPacket.new({
	handle = function(self, data)
		menus_util.reset_current_menu()
	end,
})

-- Alter Ego Points
incoming_packets[0x08E] = IncomingPacket.new({
	last_incoming = true,
	handle = function(self, data)
		self:remember('p08e', data)
		--local parseddata = packets.parse('incoming', data) -- commented until Rubenator PR
		for id in pairs(res.alter_ego_points) do
			player_checklist.alter_ego_points[tostring(id)] = string.byte(data, id + 9) --parseddata[alter_ego_point.en]
		end
		log_alteregopoints()
	end,
})

-- Trust Celestite
incoming_packets[0x08F] = IncomingPacket.new({
	last_incoming = true,
	handle = function(self, data)
		self:remember('p08f', data)
		--local parseddata = packets.parse('incoming', data)
		--log_celestite(parseddata['Owned']) -- commented until Rubenator PR
		local owned = data:sub(5, 8)
		log_celestite(owned)
	end,
})

windower.register_event('incoming chunk', function(id, data, modified, injected, blocked)
	if injected then return end
	local packet = incoming_packets[id]
	if not packet then return end
	packet:receive(data)
	throttled_update()
end)

THROTTLED = false
---rebuild the lists and redraw the menu after 0.1 second, calls that arrive while one is running are dropped
throttled_update = function()
	if THROTTLED then return end
	THROTTLED = true
	coroutine.sleep(0.1)
	-- Drop errors on the ground so we're never locked in THROTTLED = true
	local ok, err = pcall(function ()
		update_maintab()
		xichecklist_updatetabs()
		build_tab_items()
		if addon_settings.visibility then
			draw()
		end
	end)
	if not ok and addon_settings.debug then
		addon_log('Update error: '..tostring(err))
	end
	THROTTLED = false
end

windower.register_event('outgoing chunk', function(id, data, modified, injected, blocked)
	-- listen to menu options
	if id == 0x05B then
		menus_util.handle_menu_options(data) -- READ outgoing menu selection to determine which submenu
	end
end)

---build every list that comes from NPC menus and saved unlocks, then the rows of the open tab
xichecklist_updatemenulogs = function()
	menus_util.log_outposts()
	menus_util.log_protowaypoints()
	menus_util.log_fishes()
	menus_util.log_atmacitelevels()
	menus_util.log_meeble_burrows()
	menus_util.log_titles()
	menus_util.list_titles_bycontent()
	menus_util.list_titles_bycontent_detailed()
	menus_util.log_sheolabc('sheola')
	menus_util.log_sheolabc('sheolb')
	menus_util.log_sheolabc('sheolc')
	menus_util.log_sheolgaol()
	menus_util.log_vorseals()
	menus_util.log_ergonlocus()
	menus_util.log_emporox()
	menus_util.log_abyssea_conflux()
	menus_util.log_checkins()
	build_tab_items()
end

---build every list that is read from the game client: spells, key items, corsair rolls, PUP attachments, job points, master levels, combat skills, and the Timeline tab
xichecklist_updatetabs = function()
	if not player then return false end
	--setup
	local playerspells = windower.ffxi.get_spells()
	local playerkeyitems = S(windower.ffxi.get_key_items())
	local playerjobabilities = S(windower.ffxi.get_abilities().job_abilities)
	
	log_spells('WhiteMagic', playerspells)
	log_spells('BlackMagic', playerspells)
	log_spells('SummonerPact', playerspells)
	log_spells('Ninjutsu', playerspells)
	log_spells('BardSong', playerspells)
	log_spells('BlueMagic', playerspells)
	log_spells('Geomancy', playerspells)
	log_spells('Trust', playerspells)
	
	log_keyitems('Permanent Key Items', playerkeyitems)
	log_keyitems('Magical Maps', playerkeyitems)
	log_keyitems('Mounts', playerkeyitems)
	log_keyitems('Active Effects', playerkeyitems)
	log_keyitems('Voidwatch', playerkeyitems)
	log_keyitems('Abyssea', playerkeyitems)
	log_keyitems('Mog Garden', playerkeyitems)
	log_keyitems('Claim Slips', playerkeyitems)
	
	log_corsairrolls(playerjobabilities)
	log_pupattachments()
	log_exp()
	log_combat_skills()
	timeline.log()
	timeline.save()
	
	tab_logs.mmm_mazecount.completed = player_checklist.mmm_mazecount_completed
	tab_logs.wingskill.completed = player_checklist.wingskill_completed
	player_checklist.MedalOfAltana_completed = playerkeyitems:contains(943) and 1 or 0 -- Medal of Altana
end

---build the list of one key item category
---@param category string category name as in res.key_items, the tab_logs key is the same with _ for spaces
---@param playerkeyitems table an S{} set of the key item ids the player has
log_keyitems = function(category, playerkeyitems)
	local log = tab_logs[cleanspaces(category)]
	log:start()
	for id in pairs(res_keyitems) do
		if res.key_items[id].category == category then
			log:add(res.key_items[id][addon_lang], playerkeyitems[id] == true)
		end
	end
	log:save_counts()
end

---build the list of one spell type
---@param spelltype string spell type as in res.spells, also the tab_logs key
---@param playerspells table from windower.ffxi.get_spells(), spell id = true when learned
log_spells = function(spelltype, playerspells)
	local log = tab_logs[spelltype]
	log:start()
	for id in spellids:it() do
		if res.spells[id].type == spelltype then
			log:add(res.spells[id][addon_lang], playerspells[id] == true)
		end
	end
	log:save_counts()
end

---build the Job Points and Master Levels lists and save the merit points count, a master level that went up is announced
log_exp = function()
	local jobpoints = tab_logs.jobpoints
	local masterlevels = tab_logs.masterlevels
	local total_merit_upgrades = 0
	local highest_master_level = 0
	local playerinfo = windower.ffxi.get_player()
	-- merits points
	if (type(playerinfo.merits) == 'table') then
		for _, value in pairs(playerinfo.merits) do
			total_merit_upgrades = total_merit_upgrades + value
		end
	end
	player_checklist.meritpoints_completed = total_merit_upgrades
	-- job points
	jobpoints:start()
	if (type(playerinfo.job_points) == 'table') then
		for job, jp in pairs(playerinfo.job_points) do
			jobpoints:add(job..' '..jp.jp_spent..'/2100', jp.jp_spent >= 2100)
		end
	end
	jobpoints.total = 22
	jobpoints:save_counts()
	-- master levels (completed = sum of all master levels)
	masterlevels:start()
	if (type(playerinfo.master_levels) == 'table') then
		local need_save = false
		for job, level in pairs(playerinfo.master_levels) do
			masterlevels:add_points(job..' '..level..'/50', level, 50)
			highest_master_level = math.max(highest_master_level, level)
			-- the first level seen for a job is only saved, after that every level up is announced
			local saved_level = player_checklist.master_levels[tostring(job):lower()] or 0
			if level > saved_level then
				if saved_level > 0 then
					timeline.changed(defaulttab_logs.masterlevels.name, job, saved_level, level, timeline.passed_step(saved_level, level, addon_settings.timeline_master_level_step, 50))
				end
				player_checklist.master_levels[tostring(job):lower()] = level
				need_save = true
			end
		end
		if need_save then
			player_checklist:save()
		end
	end
	masterlevels.total = 1100
	player_checklist.masterlevels_completed = masterlevels.completed
	player_checklist.masterlevels_highest = highest_master_level
end

---build the Corsair Rolls list, a roll is saved when seen because the game only lists rolls while on COR
---@param playerjobabilities table an S{} set of the job ability ids the player has now
log_corsairrolls = function(playerjobabilities)
	local log = tab_logs.CorsairRoll
	log:start()
	for id in corsairrollsids:it() do
		if playerjobabilities[id] == true then
			-- roll learned, remember it for when the player is not on COR
			menus_util.mark_talked('corsairrolls')
			player_checklist.corsairrolls[tostring(id)] = true
		end
		log:add(res.job_abilities[id][addon_lang], player_checklist.corsairrolls[tostring(id)] == true)
	end
	player_checklist.CorsairRoll_total = log.total
	if log.completed > player_checklist.CorsairRoll_completed then -- to avoid spam save()
		player_checklist.CorsairRoll_completed = log.completed
		player_checklist:save()
	end
end

---build the Combat Skills list from the saved skill levels
log_combat_skills = function()
	local log = tab_logs.combatskills
	local detailtotal, detailcomplete = 0, 0
	log:start()
	for _, skill in pairs(res_combatskills) do
		local skill_completed = player_checklist.combat_skills[cleanspaces(skill.en) .. '_completed']
		local skill_total = player_checklist.combat_skills[cleanspaces(skill.en) .. '_total']
		detailcomplete = detailcomplete + skill_completed
		detailtotal = detailtotal + skill_total
		log:add('[%d/%d] ':format(skill_completed, skill_total) .. skill[addon_lang], skill_completed == skill_total)
	end
	player_checklist.combatskills_detailcompleted = detailcomplete
	player_checklist.combatskills_detailstotal = detailtotal
	log:save_counts()
end

---build the Alter Ego Points list, counted in points
log_alteregopoints = function()
	local log = tab_logs.alter_ego_points
	log:start()
	-- counts are points, not rows
	for id, alter_ego_point in pairs(res.alter_ego_points) do
		local points = player_checklist.alter_ego_points[tostring(id)] or 0
		log:add_points('[%d/%d] ':format(points, alter_ego_point.max_level) .. alter_ego_point[addon_lang], points, alter_ego_point.max_level)
	end
	log:save_counts()
	log:announce_changes()
end

---true when the player has nothing equipped
---@return boolean
is_naked = function()
	local equipment = windower.ffxi.get_items().equipment
	local slots = {'main','sub','range','ammo','head','neck','left_ear','right_ear','body','hands','left_ring','right_ring','back','waist','legs','feet'}
	for _, slot in ipairs(slots) do
		local bag_id = equipment[slot..'_bag'] -- get the bag id from main_bag etc
		local bag_index = equipment[slot] -- get the item's index in the bag id
		local item = windower.ffxi.get_items(bag_id, bag_index)
		if item.id and (item.id ~= 65535) then -- when empty the equipped item is 65535 (Gil)
			return false
		end
	end
	return true
end

draw()

-- //xic find
local SKIP_FIND = S{'titles_by_content', 'titles_by_content_detailed', 'checkins', 'timeline'} -- duplicates of other tabs
local FIND_MAX_RESULTS = 30

---every row whose text contains query, for //xic find, sorted by category then text
---@param query string lowercase text to look for
---@return {category: string, text: string, completed: boolean, how: string}[] results
local find_items = function(query)
	local results = {}
	for key, log in pairs(tab_logs) do
		if not SKIP_FIND:contains(key) and type(log.items) == 'table' then
			for _, item in ipairs(log.items) do
				local text = item.text and strip_cs(item.text)
				if text and not item.header and text:lower():find(query, 1, true) then
					results[#results + 1] = {
						category = log.name,
						text = text,
						completed = item.completed,
						how = item.note,
					}
				end
			end
		end
	end
	table.sort(results, function(a, b)
		if a.category ~= b.category then return a.category < b.category end
		return a.text < b.text
	end)
	return results
end

---words for //xic log that print several categories at once
---@type table<string, string[]>
local log_groups = {
	monstrosity = {'monsterlevels', 'monstervariants', 'racejobinstincts', 'monsterinstincts'},
	mmm = {'mmmvouchers', 'mmmrunes'},
	meeble = {'meebleburrows'},
	fish = {'fishes'},
	warps = {'homepoints', 'survivalguides', 'waypoints', 'outposts', 'protowaypoints', 'cavernousmaws', 'lycopodium', 'eschanportals'},
	missions = {'sandoriamissions', 'bastokmissions', 'windurstmissions', 'zilartmissions', 'copmissions', 'ahturhganmissions', 'assaults', 'wotgmissions', 'acpmissions', 'mkdmissions', 'asamissions', 'soamissions', 'rovmissions', 'tvrmissions'},
	quests = {'sandoria', 'bastok', 'windurst', 'jeuno', 'ahturhgan', 'crystalwar', 'outlands', 'other', 'abysseaquests', 'adoulin', 'coalition', 'campaign'},
	sheol = {'sheola', 'sheolb', 'sheolc', 'sheolgaol'},
}
log_groups.odyssey = log_groups.sheol

---print one category in chat: a header with its count, then its rows
---@param key string tab_logs key
local log_category = function(key)
	if key ~= 'titles_by_content' then
		local completed = player_checklist[key..'_completed'] or tab_logs[key].completed
		local total = player_checklist[key..'_total'] or tab_logs[key].total
		windower.add_to_chat(160, '=== %s (%d/%d) ===':format(tab_logs[key].name, completed, total))
	end
	log_tablog(tab_logs[key].items)
end

windower.register_event('addon command', function(...)
	if cmds.help:contains(arg[1]) then
		windower.add_to_chat(161,'==== xichecklist / xic ====')
		windower.add_to_chat(161,'//xic [show|hide] to show / hide UI')
		windower.add_to_chat(161,'//xic copy to copy current tab to clipboard')
		windower.add_to_chat(161,'//xic showcompleted to toggle show completed items on-off')
		windower.add_to_chat(161,'//xic showexcluded to toggle show hidden Titles/KIs items on-off')
		windower.add_to_chat(161,'//xic log <category> to log in chat')
		windower.add_to_chat(161,'//xic find <text> to search all categories')
		windower.add_to_chat(161, '//xic checkindays <days> to remind rechecking NPCs after <days> days (0 = off)')
		windower.add_to_chat(161, '//xic timeline to toggle saving new items to the Timeline tab on-off')
		windower.add_to_chat(161, '//xic save to save your data now')
		windower.add_to_chat(161,'==== ==== ==== ====')
		windower.add_to_chat(161,'Require zoning to update Quests / Warps / Monstrosity / MMM')
		windower.add_to_chat(161,'==== ==== ==== ====')
		windower.add_to_chat(161,'Require talking to NPCs to register the following (Check README)')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Titles', 261)..'-> 16 Title Changer NPCs')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Fish caught', 261)..'-> Katsunaga in Mhaura (Menu: Types of fish caught)')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Meeble Burrows', 261)..'-> any Burrow Researcher or Burrow Investigator')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Outpost Warps', 261)..'-> any Nation Teleporter')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('MMM Maze Count', 261)..'-> Chatnachoq (LowerJeuno)')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Proto-Waypoint', 261)..'-> any Proto-Waypoints')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Atmacite Levels', 261)..'-> any Atmacite Refiner (Enrich Atmacite)')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Wing Skill', 261)..'-> Nation Chocobo Stable kids')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Sheol Gaol Vengeance', 261)..'-> ??? in Rabao (Status Report: Sheol Gaol)')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Escha Vorseals', 261)..'-> Shiftrix in Reisenjima')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Ergon Locus', 261)..'-> Rienne in Western Adoulin')
		windower.add_to_chat(161,string.char(0x81, 0xA1)..string.color('Emporox Goodness', 261)..'-> Emporox in Reisenjima')
	elseif cmds.show:contains(arg[1]) then
		addon_settings.visibility = true
		subtabs_drawn = false
		addon_settings:save()
		draw()
		ui.menu:show()
	elseif cmds.hide:contains(arg[1]) then
		addon_settings.visibility = false
		subtabs_drawn = false
		addon_settings:save()
		ui.menu:hide()
	elseif cmds.showcompleted:contains(arg[1]) then
		addon_settings.showcompleted = not addon_settings.showcompleted
		addon_log('showcompleted: '..tostring(addon_settings.showcompleted))
		addon_settings:save()
		xichecklist_updatemenulogs()
		draw()
	elseif cmds.showexcluded:contains(arg[1]) then
		addon_settings.showexcluded = not addon_settings.showexcluded
		addon_setup()
		addon_log('showexcluded: '..tostring(addon_settings.showexcluded))
		addon_settings:save()
		xichecklist_updatemenulogs()
		draw()
	elseif cmds.checkindays:contains(arg[1]) then
		addon_settings.checkins_days = math.max(0, tonumber(arg[2]) or 0)
		addon_settings:save()
		addon_log('checkins_days: '..addon_settings.checkins_days)
		xichecklist_updatemenulogs()
		draw()
	elseif cmds.save:contains(arg[1]) then
		if player_checklist.save then
			player_checklist:save()
		end
		addon_settings:save()
		addon_log('Saved')
	elseif cmds.debug:contains(arg[1]) then
		addon_settings.debug = not addon_settings.debug
		addon_log('debug: '..tostring(addon_settings.debug))
		addon_settings:save()
	elseif cmds.timeline:contains(arg[1]) then
		if arg[2] == 'clear' then
			timeline.clear()
			addon_log('Timeline cleared')
		else
			addon_settings.enable_timeline = not addon_settings.enable_timeline
			addon_log('enable_timeline: '..tostring(addon_settings.enable_timeline))
			addon_settings:save()
		end
		xichecklist_updatemenulogs()
		timeline.log()
		build_tab_items()
		draw()
	elseif cmds.copy:contains(arg[1]) then
		windower.copy_to_clipboard(items_to_text(tabs[active_tab].items, addon_settings.showcompleted))
		windower.add_to_chat(100, 'Copy to clipboard')
	elseif cmds.scale:contains(arg[1]) then
		UI_SCALE 	= tonumber(arg[2]) or 1
		subtabs_drawn = false
		ui.menu:size(FONT_SIZE())
		ui.menu:pad(PADDING())
		ui.showcompleted:size(FONT_SIZE())
		ui.showcompleted:pad(PADDING())
		addon_settings.ui_scale = UI_SCALE
		addon_settings:save()
		addon_log('UI Scale: '..addon_settings.ui_scale)
	elseif cmds.log:contains(arg[1]) then
		local category = arg[2] and arg[2]:lower()
		if category == 'main' or category == 'summary' then
			for _, item in ipairs(tabs[1].items) do
				windower.add_to_chat(160, strip_cs(item.text))
			end
		elseif log_groups[category] then
			for _, key in ipairs(log_groups[category]) do
				log_category(key)
			end
		elseif tab_logs[category] then
			log_category(category)
		else
			windower.add_to_chat(160, 'Must specify category')
			windower.add_to_chat(160, 'Example: //xic log '..string.color('titles', 221))
			windower.add_to_chat(160, 'Available categories: main summary titles titles_by_content roe monstrosity mmm meeble zones warps fish odyssey missions quests')
			windower.add_to_chat(160, 'homepoints survivalguides waypoints telepoints cavernousmaws lycopodium eschanportals outposts protowaypoints atmacite vorseals ergonlocus emporox')
			windower.add_to_chat(160, 'monsterlevels monstervariants racejobinstincts monsterinstincts mmmvouchers mmmrunes sheola sheolb sheolc sheolgaol')
			windower.add_to_chat(160, 'sandoria bastok windurst jeuno ahturhgan crystalwar outlands other abysseaquests adoulin coalition campaign')
			windower.add_to_chat(160, 'sandoriamissions bastokmissions windurstmissions zilartmissions ahturhganmissions wotgmissions copmissions acpmissions mkdmissions asamissions soamissions rovmissions tvrmissions')
		end
	elseif cmds.find:contains(arg[1]) then
		local query = table.concat(arg, ' ', 2):lower()
		if query == '' then
			windower.add_to_chat(160, 'Usage: //xic find <text>   e.g. //xic find cait sith')
			return
		end
		local results = find_items(query)
		windower.add_to_chat(160, ('=== Find "%s": %d result(s) ==='):format(query, #results))
		for i = 1, math.min(#results, FIND_MAX_RESULTS) do
			local r = results[i]
			local mark = r.completed and '[x]' or '[ ]'
			local how = (r.how and r.how ~= '') and (' - '..r.how) or ''
			local color = r.completed and 158 or 155 -- green or yellow
			windower.add_to_chat(color, ('%s %s: %s%s'):format(mark, r.category, r.text, how))
		end
		if #results > FIND_MAX_RESULTS then
			windower.add_to_chat(160, ('...and %d more, try a longer search'):format(#results - FIND_MAX_RESULTS))
		elseif #results == 0 then
			windower.add_to_chat(160, 'Nothing found. (Quests/Warps/Monstrosity need a zone change to load)')
		end
	end
end)

-- Init & Cleanup
---forget the character: player_checklist back to the defaults, new empty tab_logs, menu hidden. On logout and before every (re)load and login
addon_clear = function()
	player_checklist = table.copy(default_player_checklist)
	for _, packet in pairs(incoming_packets) do
		packet:reset()
	end
	IncomingPacket.changed = false
	timeline.close()
	tab_logs = {}
	for key, log in pairs(defaulttab_logs) do
		tab_logs[key] = TabLog.new(key, log.name, log.total)
	end
	player = nil
	menus_util.reset_current_menu()
	ui.menu:hide()
	subtabs_drawn = false
end

---one-time rename of keys from versions before 0.25.0
---@type table<string, string>
local renamed_keys = {
	mmm_mazecount = 'mmm_mazecount_completed',
	Titles_completed = 'titles_completed',
	Titles_total = 'titles_total',
	sheolgaoltiers_completed = 'sheolgaol_completed',
	sheolgaoltiers_total = 'sheolgaol_total',
	racejobinstinct_completed = 'racejobinstincts_completed',
	racejobinstinct_total = 'racejobinstincts_total',
	monsterinsincts_completed = 'monsterinstincts_completed',
	monsterinsincts_total = 'monsterinstincts_total',
	alteregopoint_completed = 'alter_ego_points_completed',
	alteregopoint_total = 'alter_ego_points_total',
}

---move the saved values of renamed_keys to their new keys, and save the file when something moved
migrate_player_checklist = function()
	local changed = false
	for old, new in pairs(renamed_keys) do
		if player_checklist[old] ~= nil then
			-- only copy if the new key is still at its default (avoid overwriting newer data)
			if player_checklist[new] == nil or player_checklist[new] == default_player_checklist[new] then
				player_checklist[new] = player_checklist[old]
			end
			player_checklist[old] = nil
			changed = true
		end
	end
	if changed then
		player_checklist:save()
		addon_log('Saved data updated to the new format.')
	end
end

---load the character: saved data, timeline and saved packets, then build the lists and show the menu
---@param on_load boolean true on addon (re)load, false on login
addon_init = function(on_load)
	addon_clear() -- clear on (re)load
	player = windower.ffxi.get_player()
	if not player then return end
	player_checklist = config.load('data/'.. windower.ffxi.get_player().name .. '.xml', player_checklist)
	migrate_player_checklist()
	timeline.load(player.name)
	-- no need to zone: send the saved zone-in packets again, then the newer ones Windower still has
	IncomingPacket.replay(incoming_packets)
	if on_load then
		IncomingPacket.load_last(incoming_packets)
	end
	xichecklist_updatemenulogs()
	if (addon_settings.visibility and player) then
		ui.menu:show()
		subtabs_drawn = false
	end
	throttled_update()
end

windower.register_event('load', function()
	addon_init(true)
end)
windower.register_event('login', function()
	addon_init(false)
end)
windower.register_event('logout', addon_clear)
windower.register_event('unload', function()
	ui.menu:destroy()
	IncomingPacket.save_changed()
	timeline.close()
end)
