local menus_util = {}
local menumaps = require('../maps/maps_menus')
local titlescontent = require('../maps/titles_bycontent')
local titlesexclusions = require('../maps/titles_exclusions')
local titles_howtoobtain = require('../maps/titles_howtoobtain')

menu_current = {
	npcindex = nil,
	zoneid = nil,
	['Option Index'] = nil,
	['Secondary Option Index'] = nil,
	_unknown1 = nil,
	['Menu Parameters'] = nil,
}

menus_util.handle_npc_menu = function(data)
	local parseddata = packets.parse('incoming', data)
	local index = parseddata['NPC Index']
	local npc = index and windower.ffxi.get_mob_by_index(index).name
	if not npc or not menus_util.menu_npcs[npc] then
		return
	end
	if (menus_util.menu_npcs[npc].zoneid:contains(windower.ffxi.get_info().zone)
		and menus_util.menu_npcs[npc].menuid:contains(parseddata['Menu ID'])) then
		menus_util.menu_npcs[npc].menu_function(parseddata, data) -- second parameter is data because 0x033 menu is bugged, until kayte's PR fixes it.
	end
end

menus_util.handle_npc_submenu = function(data)
	local parseddata = packets.parse('incoming', data)
	local index = (menu_current.npcindex and menu_current.zoneid == windower.ffxi.get_info().zone) and menu_current.npcindex or parseddata['NPC Index']
	if not index then return false end
	local npc = index and windower.ffxi.get_mob_by_index(index).name
	if not npc or not menus_util.menu_npcs[npc] then
		return
	end
	if menus_util.menu_npcs[npc].zoneid:contains(windower.ffxi.get_info().zone) then
		menus_util.menu_npcs[npc].menu_function(parseddata)
	end
end

menus_util.reset_current_menu = function()
	menu_current = {
		npcindex = nil,
		zoneid = nil,
		['Option Index'] = nil,
		['Secondary Option Index'] = nil,
		_unknown1 = nil,
		['Menu Parameters'] = nil,
	}
end

menus_util.handle_menu_options = function(data)
	local parseddata = packets.parse('outgoing', data)
	menu_current = {
		npcindex = parseddata['Target Index'],
		zoneid = parseddata.Zone,
		['Option Index'] = parseddata['Option Index'],
		['Secondary Option Index'] = string.byte(data, 12),
		_unknown1 = parseddata._unknown1,
	}
end

menus_util.handle_op_warps = function(parseddata)
	local subdata = parseddata['Menu Parameters']:sub(0x1C+1, 0x1E+1)
	for key in pairs(menumaps.outposts) do
		if (not util.has_bit(subdata, key + 5)) then -- +5 because mapping starts from 6th byte
			menus_util.add_outpost(key)
		end
	end
	menus_util.mark_talked('outpostnpc')
	playertracker:save()
end

menus_util.add_outpost = function(id)
	if (not (playertracker.outposts_unlocks[tostring(id)] == true)) then
		playertracker.outposts_unlocks[tostring(id)] = true
		util.addon_log('Outpost added: ' .. menumaps.outposts[id])
	end
end

menus_util.log_outposts = function()
	local log = tab_logs.outposts
	log:start()
	for key, name in pairs(menumaps.outposts) do
		log:add(name, playertracker.outposts_unlocks[tostring(key)] == true)
	end
	log:save_counts()
end

menus_util.handle_chatnachoq = function(parseddata)
	local menu = parseddata['Menu Parameters']
	local mazes = menu:unpack('I', 13)
	playertracker.mmm_mazecount_completed = mazes
	menus_util.mark_talked('chatnachoq')
	playertracker:save()
	util.addon_log('Maze count: ' .. mazes)
end

menus_util.handle_protowaypoint = function(parseddata)
	local menu = parseddata['Menu Parameters']
	for key, name in pairs(menumaps.protowaypoints) do
		if (util.has_bit(menu, key)) then
			menus_util.add_protowaypoint(key)
		end
	end
	menus_util.mark_talked('protowaypoint')
	playertracker:save()
end

menus_util.add_protowaypoint = function(id)
	if (not (playertracker.protowaypoints_unlocks[tostring(id)] == true)) then
		playertracker.protowaypoints_unlocks[tostring(id)] = true
		util.addon_log('Proto-Waypoint added: ' .. menumaps.protowaypoints[id])
	end
end

menus_util.log_protowaypoints = function()
	local log = tab_logs.protowaypoints
	log:start()
	for key, name in pairs(menumaps.protowaypoints) do
		log:add(name, playertracker.protowaypoints_unlocks[tostring(key)] == true)
	end
	log:save_counts()
end

menus_util.handle_burrowsnpc = function(parseddata)
	local map_name = nil
	if ((menu_current.zoneid == 244 and menu_current._unknown1 == 1) -- Upper Jeuno / Sauromugue Menu
		or (menu_current.zoneid == 120 and menu_current['Option Index'] == 14)) then
		map_name = 'Sauromugue_Champaign'
		menus_util.handle_sauromugueburrowsmenu(map_name, parseddata['Menu Parameters'])
		menus_util.mark_talked('meeble_sauromugue')
		playertracker:save()
	elseif ((menu_current.zoneid == 244 and menu_current._unknown1 == 2) -- Upper Jeuno / Batallia Menu
			or (menu_current.zoneid == 105 and menu_current['Option Index'] == 14)) then
		map_name = 'Batallia_Downs'
		menus_util.handle_batalliaburrowsmenu(map_name, parseddata['Menu Parameters'])
		menus_util.mark_talked('meeble_batallia')
		playertracker:save()
	end
end

menus_util.handle_sauromugueburrowsmenu = function(map_name, menu_parameters)
	local burrowmap = menumaps.meeble_burrows[map_name]
	for id in pairs(burrowmap) do
		if util.has_bit(menu_parameters, id) then
			menus_util.add_meeble_burrows(id,map_name)
		end
	end
end

menus_util.handle_batalliaburrowsmenu = function(map_name, menu_parameters)
	local burrowmap = menumaps.meeble_burrows[map_name]
	local batallia_unlocks = util.twobits_to_table(menu_parameters)
	for id in pairs(burrowmap) do
		if batallia_unlocks[id] == 3 then
			menus_util.add_meeble_burrows(id,map_name)
		end
	end
end

menus_util.add_meeble_burrows = function(id,map_name)
	if (not (playertracker.meeble_completed[map_name][tostring(id)] == true)) then
		playertracker.meeble_completed[map_name][tostring(id)] = true
		playertracker:save()
		util.addon_log('Meeble Burrow added: ' .. menumaps.meeble_burrows[map_name][id])
	end
end

menus_util.log_meeble_burrows = function()
	local log = tab_logs.meebleburrows
	log:start()
	for zone, burrows in pairs(menumaps.meeble_burrows) do
		for id, name in pairs(burrows) do
			log:add(name, playertracker.meeble_completed[zone][tostring(id)] == true, nil, zone)
		end
	end
	log:save_counts()
end

menus_util.handle_katsunaga = function(parseddata)
	if menu_current._unknown1 == 0 then
		for flag, id in ipairs(menumaps.fishes_menu) do
			if (id ~= false) then
				if util.has_bit(parseddata['Menu Parameters'], flag) then
					menus_util.add_fish_caught(id)
				end
			end
		end
		menus_util.mark_talked('katsunaga')
		playertracker:save()
	end
end

menus_util.add_fish_caught = function(id)
	if (not (playertracker.fishes_caught[tostring(id)] == true)) then
		playertracker.fishes_caught[tostring(id)] = true
		util.addon_log('Fish added: ' .. res.items[id][addon_lang])
	end
end

menus_util.log_fishes = function()
	local log = tab_logs.fishes
	log:start()
	for _, id in pairs(menumaps.fishes_menu) do
		if (id) then
			log:add(res.items[id][addon_lang], playertracker.fishes_caught[tostring(id)] == true)
		end
	end
	log.total = 164
	playertracker.fishes_completed = log.completed
end

menus_util.handle_atmacitenpc = function(parseddata)
	local atmacite_levels = util.fourbits_to_table(parseddata['Menu Parameters'])
	local playerkeyitems = windower.ffxi.get_key_items()
	if (menu_current._unknown1 == 0 and menu_current['Option Index'] == 2) then
		for key, atmacite in pairs(menumaps.atmacite) do
			if (table.find(playerkeyitems, atmacite.id)) then
				if (playertracker.atmacite_levels[tostring(key)] == nil) then
					util.addon_log('Atmacite added: Lv'..atmacite_levels[key].. ' ' .. atmacite.en)
				elseif (atmacite_levels[key] > playertracker.atmacite_levels[tostring(key)]) then
					util.addon_log('Atmacite Updated: Lv'..atmacite_levels[key].. ' ' .. atmacite.en)
				end
				playertracker.atmacite_levels[tostring(key)] = atmacite_levels[key]
			end
		end
		menus_util.mark_talked('atmacite_refiner')
		playertracker:save()
	end
end

menus_util.log_atmacitelevels = function()
	local log = tab_logs.atmacite
	log:start()
	-- completed = sum of all atmacite levels
	for key, atmacite in pairs(menumaps.atmacite) do
		local level = playertracker.atmacite_levels[tostring(key)] or 0
		log:add_points('Lv. ('..level..'/15) ' .. atmacite.en, level, 15)
	end
	log.total = 600
	playertracker.atmacite_completed = log.completed
end

menus_util.handle_chocobostablenpc = function(parseddata)
	if (parseddata['Menu Parameters'] ~= nil) then
		local winglevel = string.byte(parseddata['Menu Parameters'], 5)
		menus_util.mark_talked('chocobokid')
		if (winglevel > playertracker.wingskill_completed) then
			playertracker.wingskill_completed = winglevel
			util.addon_log('Wing Skill updated: '..winglevel)
		end
		playertracker:save()
	end
end

menus_util.handle_titles_npc = function(parseddata, data)
	--local flags = parseddata['Menu Parameters']:sub(1, 24) -- commented until kayte PR 
	local flags = data:sub(81, 104)
	local index = parseddata['NPC Index']
	local npc = index and windower.ffxi.get_mob_by_index(index).name
	for cat, ids in ipairs(menumaps.titlesnpc_menu[npc]) do
		local category = flags:unpack('I', 1 + (cat - 1) * 4)
		for flag, id in ipairs(ids) do
			if bit.band(category, bit.lshift(1, flag)) == 0 then
				menus_util.add_title(id, true)
			end
		end
	end
	menus_util.mark_talked(util.cleanspaces(npc))
	playertracker:save()
end

menus_util.add_title = function(id, defer_save)
	if (not (playertracker.titles[tostring(id)] == true)) then
		playertracker.titles[tostring(id)] = true
		util.addon_log('Title added: ' .. res.titles[id][addon_lang])
		if not defer_save then
			playertracker:save()
		end
	end
end

menus_util.log_titles = function()
	local log = tab_logs.titles
	log:start()
	for id in titleids:it() do
		local obtainmethod = titles_howtoobtain[res.titles[id].en] or ''
		log:add(res.titles[id][addon_lang], playertracker.titles[tostring(id)] == true, obtainmethod, 'Titles')
	end
	log:save_counts()
end

menus_util.list_titles_bycontent = function()
	local log = tab_logs.titles_by_content
	log:start()
	-- one row per content, with its own count; the subtab shows the Titles count
	for content, titles in pairs(titlescontent) do
		local total, complete = 0, 0
		for _, titleid in pairs(titles) do
			total = total + 1
			if titlesexclusions:contains(titleid) then
				total = total - 1
			end
			if (playertracker.titles[tostring(titleid)] == true) then
				complete = complete + 1
				if titlesexclusions:contains(titleid) then
					total = total + 1
				end
			end
		end
		log:add_row('--' .. content ..' titles %d/%d':format(complete, total), complete == total)
	end
	log.completed = tab_logs.titles.completed
	log.total = tab_logs.titles.total
end

menus_util.list_titles_bycontent_detailed = function()
	local log = tab_logs.titles_by_content_detailed
	log:start()
	for content, titles in pairs(titlescontent) do
		log:add_header(content)
		for _, titleid in pairs(titles) do
			log:add_row(res.titles[titleid][addon_lang], playertracker.titles[tostring(titleid)] == true, titles_howtoobtain[res.titles[titleid].en])
		end
	end
	log.completed = tab_logs.titles.completed
	log.total = tab_logs.titles.total
end

menus_util.handle_odyssey_questionmark = function(parseddata)
	local need_save = false
	if (menu_current['Option Index'] == 2 or menu_current['Option Index'] == 4 or menu_current['Option Index'] == 5 or menu_current['Option Index'] == 7) then 
		-- SheolABC
		local nostos = 0
		for byteidx, entry in pairs(menumaps.odyssey.sheolabc[menu_current['Option Index']]) do
			byteidx = tonumber(byteidx)
			if (byteidx) then -- if its a number, aka not nostos or talk_to_npc
				playertracker.sheolabc[tostring(menu_current['Option Index'])][tostring(byteidx)] = string.byte(parseddata['Menu Parameters'], byteidx)
				need_save = true
			end
		end
		if menumaps.odyssey.sheolabc[menu_current['Option Index']].nostos then
			nostos = parseddata['Menu Parameters']:unpack('I2', menumaps.odyssey.sheolabc[menu_current['Option Index']].nostos.data)
			playertracker.sheolabc[tostring(menu_current['Option Index'])].nostos = nostos
			need_save = true
		end
		if menumaps.odyssey.sheolabc[menu_current['Option Index']].talk_to_npc then
			menus_util.mark_talked(menumaps.odyssey.sheolabc[menu_current['Option Index']].talk_to_npc)
			need_save = true
		end
	elseif (menu_current['Option Index'] == 8 or menu_current['Option Index'] == 9 or menu_current['Option Index'] == 10) then -- Choose Sheo Gaol status report
		-- Sheol Gaol
		for byteidx, name in pairs(menumaps.odyssey.gaol[menu_current['Option Index']]) do
			local venglevel = bit.band(string.byte(parseddata['Menu Parameters'], byteidx), 0x1F) -- 5 bits are the veng level
			if (not playertracker.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)]) then
				util.addon_log(name..' V'..venglevel..' Added')
			elseif (venglevel > playertracker.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)]) then
				util.addon_log(name..' V'..venglevel..' Updated')
			end 
			playertracker.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)] = venglevel
		end
		menus_util.mark_talked('sheolgaol')
		need_save = true
	end
	if need_save then
		playertracker:save()
	end
end

menus_util.log_sheolgaol = function()
	local log = tab_logs.sheolgaol
	log:start()
	-- completed = sum of all vengeance levels
	for optionidx, optiontbl in pairs(menumaps.odyssey.gaol) do
		for byteidx, name in pairs(optiontbl) do
			local venglevel = playertracker.sheolgaol[tostring(optionidx)][tostring(byteidx)] or 0
			log:add_points('V'..venglevel..' '..name, venglevel, 25)
		end
	end
	log.total = 425
	playertracker.sheolgaol_completed = log.completed
end

menus_util.log_sheolabc = function(sheol)
	local log = tab_logs[sheol]
	local map_optionindex = 0
	if sheol == 'sheola' then map_optionindex = {2}
	elseif sheol == 'sheolb' then map_optionindex = {4, 5}
	elseif sheol == 'sheolc' then map_optionindex = {7}
	end
	log:start()
	for _, optionindex in pairs(map_optionindex) do
		for byteidx, entry in pairs(menumaps.odyssey.sheolabc[optionindex]) do
			if byteidx ~= 'talk_to_npc' then
				local value = playertracker.sheolabc[tostring(optionindex)][tostring(byteidx)]
				log:add((value or 0)..'/'..entry.goal..' '..entry.name, value ~= nil and value >= entry.goal)
			end
		end
	end
	log:save_counts()
end

menus_util.handle_vorseals_npc = function(parseddata)
	local nibble_table = util.fourbits_to_table(parseddata['Menu Parameters'])
	if (parseddata['Menu ID'] == 9701) then -- initial interaction with NPC, no Option Index
		for nibble, vorseal in pairs(menumaps.vorseals) do
			if (playertracker.vorseals[tostring(nibble)] == nil) then
				util.addon_log('Vorseal added: ['..nibble_table[nibble]..'/'..vorseal.goal..'] '..vorseal.name)
			elseif (nibble_table[nibble] > playertracker.vorseals[tostring(nibble)]) then
				util.addon_log('Vorseal updated: ['..nibble_table[nibble]..'/'..vorseal.goal..'] '..vorseal.name)
			end
			playertracker.vorseals[tostring(nibble)] = nibble_table[nibble]
		end
	end
	menus_util.mark_talked('vorseals')
	playertracker:save()
end

menus_util.log_vorseals = function()
	local log = tab_logs.vorseals
	log:start()
	-- counts are vorseal points, not rows
	for nibble, vorseal in pairs(menumaps.vorseals) do
		local points = playertracker.vorseals[tostring(nibble)] or 0
		log:add_points(points..'/'..vorseal.goal..' '..vorseal.name, points, vorseal.goal)
	end
	log:save_counts()
end

menus_util.handle_rienne = function(parseddata)
	local nibble_table = util.fourbits_to_table(parseddata['Menu Parameters'])
	local subdata = parseddata['Menu Parameters']:sub(17, 20)
	for idx, ergonlocus in pairs(menumaps.ergonlocus) do
		if util.has_bit(subdata, idx) and not playertracker.ergonlocus[tostring(idx)] then
			util.addon_log('Ergon Locus added: '..ergonlocus)
			playertracker.ergonlocus[tostring(idx)] = true
		end
	end
	menus_util.mark_talked('ergonlocus')
	playertracker:save()
end

menus_util.log_ergonlocus = function()
	local log = tab_logs.ergonlocus
	log:start()
	for id, ergonlocus in pairs(menumaps.ergonlocus) do
		log:add(ergonlocus, playertracker.ergonlocus[tostring(id)] == true)
	end
	log:save_counts()
end

menus_util.handle_emporox = function(parseddata)
	if parseddata._id ~= 52 then return end
	for key in pairs(menumaps.emporox) do
		if (util.has_bit(parseddata['Menu Parameters'], key)) then
			menus_util.add_emporox(key)
		end
	end
	menus_util.mark_talked('emporox')
	playertracker:save()
end

menus_util.add_emporox = function(id)
	if (not (playertracker.emporox_unlocks[tostring(id)] == true)) then
		playertracker.emporox_unlocks[tostring(id)] = true
		util.addon_log('Emporox added: ' .. menumaps.emporox[id])
	end
end

menus_util.log_emporox = function()
	local log = tab_logs.emporox
	log:start()
	for key, name in pairs(menumaps.emporox) do
		log:add(name, playertracker.emporox_unlocks[tostring(key)] == true)
	end
	log:save_counts()
end

menus_util.handle_abyssea_conflux = function(parseddata)
	if parseddata._id ~= 52 then return end
	local zoneid = windower.ffxi.get_info().zone
	for bit_index, conflux in pairs(menumaps.abysseaconflux_unlocks[zoneid]) do
		if util.has_bit(parseddata['Menu Parameters'], bit_index) and not playertracker.abysseaconflux_unlocks[tostring(zoneid)][tostring(bit_index)] then
			playertracker.abysseaconflux_unlocks[tostring(zoneid)][tostring(bit_index)] = true
			util.addon_log(conflux..' Unlocked')
		end
	end
	menus_util.mark_talked('veridicalconflux_'..zoneid)
	playertracker:save()
end

menus_util.log_abyssea_conflux = function()
	local log = tab_logs.abysseaconflux
	log:start()
	for zoneid, tbl in pairs(menumaps.abysseaconflux_unlocks) do
		log:add_header(res.zones[zoneid][addon_lang])
		for bit_index, conflux in pairs(tbl) do
			log:add(conflux, playertracker.abysseaconflux_unlocks[tostring(zoneid)][tostring(bit_index)] == true)
		end
	end
	log:save_counts()
end

menus_util.mark_talked = function(key)
	playertracker.talk_to_npc[key] = true
	playertracker.talk_to_npc_time[key] = os.time()
end

menus_util.log_checkins = function()
	local log = tab_logs.checkins
	local max_age = (tonumber(addon_settings.checkins_days) or 0) * 86400
	log:start()
	for category, helps in pairs(addonhelptext) do
		for _, help in ipairs(helps) do
			local key = help[2]
			local completion = playertracker.talk_to_npc[key] == true
			if completion and max_age > 0 then
				local last = playertracker.talk_to_npc_time[key]
				completion = last ~= nil and (os.time() - last) < max_age
			end
			log:add(defaulttab_logs[category].name .. ': ' .. help[1], completion)
		end
	end
end

menus_util.menu_npcs = {
	-- Outpost Warp NPCs
	['Conrad'] = {zoneid = S{234}, menuid = S{584, 581}, menu_function = menus_util.handle_op_warps},
	['Jeanvirgaud'] = {zoneid = S{231}, menuid = S{716, 864}, menu_function = menus_util.handle_op_warps},
	['Rottata'] = {zoneid = S{240}, menuid = S{653, 552}, menu_function = menus_util.handle_op_warps},
	-- MMM NPC
	['Chatnachoq'] = {zoneid = S{245}, menuid = S{10095}, menu_function = menus_util.handle_chatnachoq},
	-- Proto-Waypoint NPCs
	['Proto-Waypoint'] = {zoneid = S{243, 248, 249, 247, 252}, menuid = S{10209, 10012, 345, 141, 266}, menu_function = menus_util.handle_protowaypoint},

	-- Meenle Burrow
	['Burrow Investigator'] = {zoneid = S{244}, menuid = S{5500}, menu_function = menus_util.handle_burrowsnpc},
	['Burrow Researcher'] = {zoneid = S{120, 105}, menuid = S{5500}, menu_function = menus_util.handle_burrowsnpc},

	-- Fishing NPC
	['Katsunaga'] = {zoneid = S{249}, menuid = S{197}, menu_function = menus_util.handle_katsunaga},

	-- Atmacite Refiner
	['Atmacite Refiner'] = {
	zoneid = S{26, 51, 80, 84, 87, 91, 94, 98, 105, 110, 120, 126, 230, 235, 238, 247, 250, 252},
	menuid = S{6, 7, 8, 15, 16, 24, 25, 46, 49, 79, 264, 627, 657, 962, 1023},
	menu_function = menus_util.handle_atmacitenpc},

	-- Chocobo NPC
	['Arvilauge'] = {zoneid = S{230}, menuid = S{846}, menu_function = menus_util.handle_chocobostablenpc},
	['Gonija'] = {zoneid = S{234}, menuid = S{534}, menu_function = menus_util.handle_chocobostablenpc},
	['Kiria-Romaria'] = {zoneid = S{241}, menuid = S{761}, menu_function = menus_util.handle_chocobostablenpc},

	-- Title Changer NPCs
	["Aligi-Kufongi"] = {zoneid = S{26}, menuid = S{342}, menu_function = menus_util.handle_titles_npc},
	["Koyol-Futenol"] = {zoneid = S{50}, menuid = S{644}, menu_function = menus_util.handle_titles_npc},
	["Tamba-Namba"] = {zoneid = S{80}, menuid = S{306}, menu_function = menus_util.handle_titles_npc},
	["Bhio Fehriata"] = {zoneid = S{87}, menuid = S{167}, menu_function = menus_util.handle_titles_npc},
	["Cattah Pamjah"] = {zoneid = S{94}, menuid = S{138}, menu_function = menus_util.handle_titles_npc},
	["Moozo-Koozo"] = {zoneid = S{230}, menuid = S{675}, menu_function = menus_util.handle_titles_npc},
	["Styi Palneh"] = {zoneid = S{236}, menuid = S{200}, menu_function = menus_util.handle_titles_npc},
	["Burute-Sorute"] = {zoneid = S{239}, menuid = S{10004}, menu_function = menus_util.handle_titles_npc},
	["Tuh Almobankha"] = {zoneid = S{245}, menuid = S{10014}, menu_function = menus_util.handle_titles_npc},
	["Zuah Lepahnyu"] = {zoneid = S{246}, menuid = S{330}, menu_function = menus_util.handle_titles_npc},
	["Shupah Mujuuk"] = {zoneid = S{247}, menuid = S{1011}, menu_function = menus_util.handle_titles_npc},
	["Yulon-Polon"] = {zoneid = S{248}, menuid = S{10001}, menu_function = menus_util.handle_titles_npc},
	["Willah Maratahya"] = {zoneid = S{249}, menuid = S{10001}, menu_function = menus_util.handle_titles_npc},
	["Eron-Tomaron"] = {zoneid = S{250}, menuid = S{10013}, menu_function = menus_util.handle_titles_npc},
	["Quntsu-Nointsu"] = {zoneid = S{252}, menuid = S{1011}, menu_function = menus_util.handle_titles_npc},
	["Debadle-Levadle"] = {zoneid = S{256}, menuid = S{15}, menu_function = menus_util.handle_titles_npc},

	-- ??? Odyssey
	["???"] = {zoneid = S{247}, menuid = S{2001}, menu_function = menus_util.handle_odyssey_questionmark},

	-- Vorseals
	["Shiftrix"] = {zoneid = S{291}, menuid = S{9701}, menu_function = menus_util.handle_vorseals_npc},

	-- Ergon Locus
	["Rienne"] = {zoneid = S{256}, menuid = S{7543}, menu_function = menus_util.handle_rienne},

	-- Emporox
	["Emporox"] = {zoneid = S{291}, menuid = S{9751}, menu_function = menus_util.handle_emporox},

	-- Abyssea Veridical Conflux
	["Veridical Conflux #01"] = {
	zoneid = S{15, 45, 132, 215, 216, 217, 218, 253, 254},
	menuid = S{2132}, menu_function = menus_util.handle_abyssea_conflux},
}

return menus_util
