---NPC menus: the handle_ functions read the menu packet of an NPC and save what it shows,
---the log_ and list_ functions build the lists from what is saved
local menus_util = {}
local bit = require('bit')
local menumaps = require('../maps/maps_menus')
local titlescontent = require('../maps/titles_bycontent')
local titlesexclusions = require('../maps/titles_exclusions')
local titles_obtainmethod = require('../maps/titles_obtainmethod')
local Unlocks = require('libs/unlocks')
local MenuState = require('libs/menu_state')
local timeline = require('libs/timeline')

---every group of saved unlocks, meeble holds one group for each burrow map
local unlocks = {
	outposts = Unlocks.new('outposts', function(id) return res.regions[menumaps.outposts[id]][addon_lang] end, 'outposts_unlocks'),
	protowaypoints = Unlocks.new('protowaypoints', function(id) return res.zones[menumaps.protowaypoints[id]][addon_lang] end, 'protowaypoints_unlocks'),
	fishes = Unlocks.new('fishes', function(id) return res.items[id][addon_lang] end, 'fishes_caught'),
	titles = Unlocks.new('titles', function(id) return res.titles[id][addon_lang] end, 'titles'),
	ergonlocus = Unlocks.new('ergonlocus', function(id) return menumaps.ergonlocus[id] end, 'ergonlocus'),
	emporox = Unlocks.new('emporox', function(id) return menumaps.emporox[id] end, 'emporox_unlocks'),
	meeble = {},
}
for map_name, burrows in pairs(menumaps.meeble_burrows) do
	unlocks.meeble[map_name] = Unlocks.new('meebleburrows', function(id) return burrows[id] end, 'meeble_completed', map_name)
end

---the NPC menu the player is in
menu_current = MenuState.new()

---an NPC menu opened (packet 0x033 or 0x034): when the NPC is in menu_npcs, with this zone and menu id, its menu_function reads the menu
---@param data string the whole packet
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

---an NPC menu changed page (packet 0x05C): the menu_function of the NPC the player is talking to reads it
---@param data string the whole packet
menus_util.handle_npc_submenu = function(data)
	local parseddata = packets.parse('incoming', data)
	local index = menu_current:in_zone() and menu_current.npcindex or parseddata['NPC Index']
	if not index then return false end
	local npc = index and windower.ffxi.get_mob_by_index(index).name
	if not npc or not menus_util.menu_npcs[npc] then
		return
	end
	if menus_util.menu_npcs[npc].zoneid:contains(windower.ffxi.get_info().zone) then
		menus_util.menu_npcs[npc].menu_function(parseddata)
	end
end

---forget the menu the player was in
menus_util.reset_current_menu = function()
	menu_current:reset()
end

---remember the menu choice the player sent (outgoing packet 0x05B)
---@param data string the whole packet
menus_util.handle_menu_options = function(data)
	menu_current:set_from(packets.parse('outgoing', data), data)
end

---outpost warp NPC: save the outposts the menu shows as unlocked, un-save the others
---@param parseddata table the parsed menu packet
menus_util.handle_op_warps = function(parseddata)
	local subdata = parseddata['Menu Parameters']:sub(0x1C+1, 0x1E+1)
	for key in pairs(menumaps.outposts) do
		if (not has_bit(subdata, key + 5)) then -- +5 because mapping starts from 6th byte
			unlocks.outposts:add(key)
		else
			unlocks.outposts:remove(key)
		end
	end
	menus_util.mark_talked('outpostnpc')
	player_checklist:save()
end

---build the Outpost Warps list
menus_util.log_outposts = function()
	local log = tab_logs.outposts
	log:start()
	for key, region_id in pairs(menumaps.outposts) do
		log:add(res.regions[region_id][addon_lang], unlocks.outposts:has(key))
	end
	log:save_counts()
end

---Chatnachoq: save the MMM maze count
---@param parseddata table the parsed menu packet
menus_util.handle_chatnachoq = function(parseddata)
	local menu = parseddata['Menu Parameters']
	local mazes = menu:unpack('I', 13)
	if mazes ~= player_checklist.mmm_mazecount_completed then
		timeline.changed(defaulttab_logs.mmm_mazecount.name, nil, player_checklist.mmm_mazecount_completed, mazes)
		player_checklist.mmm_mazecount_completed = mazes
	end
	menus_util.mark_talked('chatnachoq')
	player_checklist:save()
end

---Proto-Waypoint: save the proto-waypoints the menu shows as unlocked, un-save the others
---@param parseddata table the parsed menu packet
menus_util.handle_protowaypoint = function(parseddata)
	local menu = parseddata['Menu Parameters']
	for key in pairs(menumaps.protowaypoints) do
		if (has_bit(menu, key)) then
			unlocks.protowaypoints:add(key)
		else
			unlocks.protowaypoints:remove(key)
		end
	end
	menus_util.mark_talked('protowaypoint')
	player_checklist:save()
end

---build the Proto-Waypoints list
menus_util.log_protowaypoints = function()
	local log = tab_logs.protowaypoints
	log:start()
	for key, zone_id in pairs(menumaps.protowaypoints) do
		log:add(res.zones[zone_id][addon_lang], unlocks.protowaypoints:has(key))
	end
	log:save_counts()
end

---Burrow Investigator or Burrow Researcher: find which Meeble Burrows map the menu is for and save its goals
---@param parseddata table the parsed menu packet
menus_util.handle_burrowsnpc = function(parseddata)
	local map_name = nil
	if ((menu_current.zoneid == 244 and menu_current._unknown1 == 1) -- Upper Jeuno / Sauromugue Menu
		or (menu_current.zoneid == 120 and menu_current['Option Index'] == 14)) then
		map_name = 'Sauromugue_Champaign'
		menus_util.handle_sauromugueburrowsmenu(map_name, parseddata['Menu Parameters'])
		menus_util.mark_talked('meeble_sauromugue')
		player_checklist:save()
	elseif ((menu_current.zoneid == 244 and menu_current._unknown1 == 2) -- Upper Jeuno / Batallia Menu
			or (menu_current.zoneid == 105 and menu_current['Option Index'] == 14)) then
		map_name = 'Batallia_Downs'
		menus_util.handle_batalliaburrowsmenu(map_name, parseddata['Menu Parameters'])
		menus_util.mark_talked('meeble_batallia')
		player_checklist:save()
	end
end

---save the goals of the Sauromugue Champaign burrows, one bit for each goal
---@param map_name string key in menumaps.meeble_burrows
---@param menu_parameters string raw bytes, bit <goal id> is set when the goal is done
menus_util.handle_sauromugueburrowsmenu = function(map_name, menu_parameters)
	local burrowmap = menumaps.meeble_burrows[map_name]
	for id in pairs(burrowmap) do
		if has_bit(menu_parameters, id) then
			unlocks.meeble[map_name]:add(id)
		else
			unlocks.meeble[map_name]:remove(id)
		end
	end
end

---save the goals of the Batallia Downs burrows, 2 bits for each goal
---@param map_name string key in menumaps.meeble_burrows
---@param menu_parameters string raw bytes, the 2 bits of <goal id> are 3 when the goal is done
menus_util.handle_batalliaburrowsmenu = function(map_name, menu_parameters)
	local burrowmap = menumaps.meeble_burrows[map_name]
	local batallia_unlocks = twobits_to_table(menu_parameters)
	for id in pairs(burrowmap) do
		if batallia_unlocks[id] == 3 then
			unlocks.meeble[map_name]:add(id)
		else
			unlocks.meeble[map_name]:remove(id)
		end
	end
end

---build the Meeble Burrows list, the zone is the note in front of each goal
menus_util.log_meeble_burrows = function()
	local log = tab_logs.meebleburrows
	log:start()
	for zone, burrows in pairs(menumaps.meeble_burrows) do
		local zone_name = zone:gsub('_', ' ')
		for id, name in pairs(burrows) do
			log:add(name, unlocks.meeble[zone]:has(id), zone_name, true)
		end
	end
	log:save_counts()
end

---Katsunaga: save the types of fish the menu shows as caught, un-save the others
---@param parseddata table the parsed menu packet
menus_util.handle_katsunaga = function(parseddata)
	if menu_current._unknown1 == 0 then
		for flag, id in ipairs(menumaps.fishes_menu) do
			if (id ~= false) then
				if has_bit(parseddata['Menu Parameters'], flag) then
					unlocks.fishes:add(id)
				else
					unlocks.fishes:remove(id)
				end
			end
		end
		menus_util.mark_talked('katsunaga')
		player_checklist:save()
	end
end

---build the Types of Fishes Caught list, the total is always 164
menus_util.log_fishes = function()
	local log = tab_logs.fishes
	log:start()
	for _, id in pairs(menumaps.fishes_menu) do
		if (id) then
			log:add(res.items[id][addon_lang], unlocks.fishes:has(id))
		end
	end
	log.total = 164
	player_checklist.fishes_completed = log.completed
end

---Atmacite Refiner: save the level of every atmacite the player owns, 4 bits for each
---@param parseddata table the parsed menu packet
menus_util.handle_atmacitenpc = function(parseddata)
	local atmacite_levels = fourbits_to_table(parseddata['Menu Parameters'])
	local playerkeyitems = windower.ffxi.get_key_items()
	if (menu_current._unknown1 == 0 and menu_current['Option Index'] == 2) then
		for key, keyitem_id in pairs(menumaps.atmacite) do
			if (table.find(playerkeyitems, keyitem_id)) then
				local name = res.key_items[keyitem_id][addon_lang]
				if (player_checklist.atmacite_levels[tostring(key)] == nil) then
					timeline.changed(defaulttab_logs.atmacite.name, name, nil, 'Lv'..atmacite_levels[key])
				elseif (atmacite_levels[key] > player_checklist.atmacite_levels[tostring(key)]) then
					timeline.changed(defaulttab_logs.atmacite.name, name, 'Lv'..player_checklist.atmacite_levels[tostring(key)], 'Lv'..atmacite_levels[key])
				end
				player_checklist.atmacite_levels[tostring(key)] = atmacite_levels[key]
			end
		end
		menus_util.mark_talked('atmacite_refiner')
		player_checklist:save()
	end
end

---build the Atmacite Levels list, counted in levels: 15 for each atmacite, the total is always 600
menus_util.log_atmacitelevels = function()
	local log = tab_logs.atmacite
	log:start()
	-- completed = sum of all atmacite levels
	for key, keyitem_id in pairs(menumaps.atmacite) do
		local level = player_checklist.atmacite_levels[tostring(key)] or 0
		log:add_points('Lv. ('..level..'/15) ' .. res.key_items[keyitem_id][addon_lang], level, 15)
	end
	log.total = 600
	player_checklist.atmacite_completed = log.completed
end

---chocobo stable NPC: save the wing skill when it went up
---@param parseddata table the parsed menu packet
menus_util.handle_chocobostablenpc = function(parseddata)
	if (parseddata['Menu Parameters'] ~= nil) then
		local winglevel = string.byte(parseddata['Menu Parameters'], 5)
		menus_util.mark_talked('chocobokid')
		if (winglevel > player_checklist.wingskill_completed) then
			timeline.changed(defaulttab_logs.wingskill.name, nil, player_checklist.wingskill_completed, winglevel)
			player_checklist.wingskill_completed = winglevel
		end
		player_checklist:save()
	end
end

---title changer NPC: save the titles the menu offers, un-save the others
---@param parseddata table the parsed menu packet
---@param data string the whole packet, the title flags are read from its bytes 81 to 104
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
			else
				unlocks.titles:remove(id)
			end
		end
	end
	menus_util.mark_talked(cleanspaces(npc))
	player_checklist:save()
end

---save a title and write the file when it is new
---@param id integer title id
---@param defer_save boolean? true when the caller writes the file itself
menus_util.add_title = function(id, defer_save)
	if unlocks.titles:add(id) and not defer_save then
		player_checklist:save()
	end
end

---build the Titles list, how to obtain a title is the note in front of it
menus_util.log_titles = function()
	local log = tab_logs.titles
	log:start()
	for id in titleids:it() do
		local note = titles_obtainmethod[id] or ''
		log:add(res.titles[id][addon_lang], unlocks.titles:has(id), note, true)
	end
	log:save_counts()
end

---build the Titles by content (Sum) list: one row for each content with its own count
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
			if unlocks.titles:has(titleid) then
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

---build the Titles by content list: a header for each content, then its titles
menus_util.list_titles_bycontent_detailed = function()
	local log = tab_logs.titles_by_content_detailed
	log:start()
	for content, titles in pairs(titlescontent) do
		log:add_header(content)
		for _, titleid in pairs(titles) do
			log:add_row(res.titles[titleid][addon_lang], unlocks.titles:has(titleid), titles_obtainmethod[titleid])
		end
	end
	log.completed = tab_logs.titles.completed
	log.total = tab_logs.titles.total
end

---??? in Rabao (Odyssey): save the Sheol A, B or C progress, or the Sheol Gaol vengeance levels, by the option the player picked
---@param parseddata table the parsed menu packet
menus_util.handle_odyssey_questionmark = function(parseddata)
	local need_save = false
	if (menu_current['Option Index'] == 2 or menu_current['Option Index'] == 4 or menu_current['Option Index'] == 5 or menu_current['Option Index'] == 7) then 
		-- SheolABC
		local nostos = 0
		for byteidx, entry in pairs(menumaps.odyssey.sheolabc[menu_current['Option Index']]) do
			byteidx = tonumber(byteidx)
			if (byteidx) then -- if its a number, aka not nostos or talk_to_npc
				player_checklist.sheolabc[tostring(menu_current['Option Index'])][tostring(byteidx)] = string.byte(parseddata['Menu Parameters'], byteidx)
				need_save = true
			end
		end
		if menumaps.odyssey.sheolabc[menu_current['Option Index']].nostos then
			nostos = parseddata['Menu Parameters']:unpack('I2', menumaps.odyssey.sheolabc[menu_current['Option Index']].nostos.data)
			player_checklist.sheolabc[tostring(menu_current['Option Index'])].nostos = nostos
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
			if (not player_checklist.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)]) then
				timeline.changed(defaulttab_logs.sheolgaol.name, name, nil, 'V'..venglevel, venglevel > 0)
			elseif (venglevel > player_checklist.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)]) then
				timeline.changed(defaulttab_logs.sheolgaol.name, name, 'V'..player_checklist.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)], 'V'..venglevel)
			end 
			player_checklist.sheolgaol[tostring(menu_current['Option Index'])][tostring(byteidx)] = venglevel
		end
		menus_util.mark_talked('sheolgaol')
		need_save = true
	end
	if need_save then
		player_checklist:save()
	end
end

---build the Sheol Gaol Vengeance list, counted in vengeance levels: 25 for each, the total is always 425
menus_util.log_sheolgaol = function()
	local log = tab_logs.sheolgaol
	log:start()
	-- completed = sum of all vengeance levels
	for optionidx, optiontbl in pairs(menumaps.odyssey.gaol) do
		for byteidx, name in pairs(optiontbl) do
			local venglevel = player_checklist.sheolgaol[tostring(optionidx)][tostring(byteidx)] or 0
			log:add_points('V'..venglevel..' '..name, venglevel, 25)
		end
	end
	log.total = 425
	player_checklist.sheolgaol_completed = log.completed
end

---build the list of one Sheol
---@param sheol 'sheola'|'sheolb'|'sheolc' tab_logs key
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
				local value = player_checklist.sheolabc[tostring(optionindex)][tostring(byteidx)]
				log:add((value or 0)..'/'..entry.goal..' '..entry.name, value ~= nil and value >= entry.goal)
			end
		end
	end
	log:save_counts()
end

---Shiftrix: save the points of every vorseal, 4 bits for each
---@param parseddata table the parsed menu packet
menus_util.handle_vorseals_npc = function(parseddata)
	local nibble_table = fourbits_to_table(parseddata['Menu Parameters'])
	if (parseddata['Menu ID'] == 9701) then -- initial interaction with NPC, no Option Index
		for nibble, vorseal in pairs(menumaps.vorseals) do
			if (player_checklist.vorseals[tostring(nibble)] == nil) then
				timeline.changed(defaulttab_logs.vorseals.name, vorseal.name, nil, nibble_table[nibble]..'/'..vorseal.goal, nibble_table[nibble] > 0)
			elseif (nibble_table[nibble] > player_checklist.vorseals[tostring(nibble)]) then
				timeline.changed(defaulttab_logs.vorseals.name, vorseal.name, player_checklist.vorseals[tostring(nibble)]..'/'..vorseal.goal, nibble_table[nibble]..'/'..vorseal.goal)
			end
			player_checklist.vorseals[tostring(nibble)] = nibble_table[nibble]
		end
	end
	menus_util.mark_talked('vorseals')
	player_checklist:save()
end

---build the Eschan Vorseals list, counted in vorseal points
menus_util.log_vorseals = function()
	local log = tab_logs.vorseals
	log:start()
	-- counts are vorseal points, not rows
	for nibble, vorseal in pairs(menumaps.vorseals) do
		local points = player_checklist.vorseals[tostring(nibble)] or 0
		log:add_points(points..'/'..vorseal.goal..' '..vorseal.name, points, vorseal.goal)
	end
	log:save_counts()
end

---Rienne: save the Ergon Locus the menu shows as found, un-save the others
---@param parseddata table the parsed menu packet
menus_util.handle_rienne = function(parseddata)
	local subdata = parseddata['Menu Parameters']:sub(17, 20)
	for idx in pairs(menumaps.ergonlocus) do
		if has_bit(subdata, idx) then
			unlocks.ergonlocus:add(idx)
		else
			unlocks.ergonlocus:remove(idx)
		end
	end
	menus_util.mark_talked('ergonlocus')
	player_checklist:save()
end

---build the Ergon Locus list
menus_util.log_ergonlocus = function()
	local log = tab_logs.ergonlocus
	log:start()
	for id, ergonlocus in pairs(menumaps.ergonlocus) do
		log:add(ergonlocus, unlocks.ergonlocus:has(id))
	end
	log:save_counts()
end

---Emporox: save what the menu shows as unlocked, un-save the rest (packet 0x034 only)
---@param parseddata table the parsed menu packet
menus_util.handle_emporox = function(parseddata)
	if parseddata._id ~= 52 then return end
	for key in pairs(menumaps.emporox) do
		if (has_bit(parseddata['Menu Parameters'], key)) then
			unlocks.emporox:add(key)
		else
			unlocks.emporox:remove(key)
		end
	end
	menus_util.mark_talked('emporox')
	player_checklist:save()
end

---build the Emporox Goodness list
menus_util.log_emporox = function()
	local log = tab_logs.emporox
	log:start()
	for key, name in pairs(menumaps.emporox) do
		log:add(name, unlocks.emporox:has(key))
	end
	log:save_counts()
end

---Veridical Conflux: save the confluxes of this Abyssea zone the menu shows as unlocked (packet 0x034 only)
---@param parseddata table the parsed menu packet
menus_util.handle_abyssea_conflux = function(parseddata)
	if parseddata._id ~= 52 then return end
	local zoneid = windower.ffxi.get_info().zone
	for bit_index, conflux in pairs(menumaps.abysseaconflux_unlocks[zoneid]) do
		if has_bit(parseddata['Menu Parameters'], bit_index) and not player_checklist.abysseaconflux_unlocks[tostring(zoneid)][tostring(bit_index)] then
			player_checklist.abysseaconflux_unlocks[tostring(zoneid)][tostring(bit_index)] = true
			timeline.new_item(defaulttab_logs.abysseaconflux.name, res.zones[zoneid][addon_lang] .. ' ' .. conflux, 'added')
		end
	end
	menus_util.mark_talked('veridicalconflux_'..zoneid)
	player_checklist:save()
end

---build the Abyssea Conflux list, a header for each zone
menus_util.log_abyssea_conflux = function()
	local log = tab_logs.abysseaconflux
	log:start()
	for zoneid, tbl in pairs(menumaps.abysseaconflux_unlocks) do
		log:add_header(res.zones[zoneid][addon_lang])
		for bit_index, conflux in pairs(tbl) do
			log:add(conflux, player_checklist.abysseaconflux_unlocks[tostring(zoneid)][tostring(bit_index)] == true)
		end
	end
	log:save_counts()
end

---mark a help line as done now, for the help lines in the tabs and the Check-ins tab
---@param key string player_checklist.talk_to_npc key
menus_util.mark_talked = function(key)
	player_checklist.talk_to_npc[key] = true
	player_checklist.talk_to_npc_time[key] = os.time()
end

---build the Check-ins list from every help line: never talked first, then the oldest visit
menus_util.log_checkins = function()
	local log = tab_logs.checkins
	local now = os.time() -- read once, so the sort compares stable ages
	local lines = {unpack(help_lines)}
	-- never talked first, then the oldest visit; same age sorted by tab name, then text
	table.sort(lines, function(a, b)
		if a:age(now) ~= b:age(now) then
			return a:age(now) > b:age(now)
		end
		if a.category ~= b.category then
			return defaulttab_logs[a.category].name < defaulttab_logs[b.category].name
		end
		return a.text < b.text
	end)
	log:start()
	for _, line in ipairs(lines) do
		log:add(defaulttab_logs[line.category].name .. ': ' .. line.text, line:is_done(now))
	end
end

---the NPCs whose menus are read, by name: the zones they are in and their menu ids (both S{} sets), and the function that reads the menu
---@type table<string, {zoneid: table, menuid: table, menu_function: function}>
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
