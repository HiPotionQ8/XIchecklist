local quests_mutual_exclusive = require('../maps/quests_mutual_exclusive')
local maps_story = require('../maps/story')
local maps_warps = require('../maps/warps')
local map_markers = res.map_markers

---first and last byte of each warp list inside packet 0x063 (order 6)
---@type table<string, integer[]>
local warps_bytes = {
	homepoints = {0x08 + 1, 0x17 + 1},
	survivalguides = {0x18 + 1, 0x27 + 1},
	waypoints = {0x28 + 1, 0x37 + 1},
	telepoints = {0x38 + 1, 0x3B + 1},
	cavernousmaws = {0x3C + 1, 0x3F + 1},
	lycopodium = {0x3C + 1, 0x3F + 1},
	eschanportals = {0x40 + 1, 0x44 + 1},
	unknownwarps = {0x3C + 1, 0x3F + 1},
}

---the warp lists that are built from map_markers, the row text is the zone name of the marker
---types: the marker types of the list
---number: added to the zone name, with the number of the marker among the markers of its zone
---first: the number of the first marker of a zone, 1 when left out
---first_in: the same for single zones, by zone id
---warps: made below when the addon loads, the row text of every warp by its bit in packet 0x063 (order 6)
---@type table<string, {types: table, number: string, first: integer, first_in: table<integer, integer>, warps: table<integer, string>}>
local warps_markers = {
	homepoints = {types = S{0}, number = ' HP#%d'},
	telepoints = {types = S{1}},
	survivalguides = {types = S{2}},
	-- the first waypoint of a zone is its Frontier Station, numbered 0 so the bivouacs keep their own numbers
	-- Western and Eastern Adoulin have no Frontier Station
	waypoints = {types = S{3}, number = ' #%d', first = 0, first_in = {[256] = 1, [257] = 1}},
	cavernousmaws = {types = S{9}},
	eschanportals = {types = S{10, 11}, number = ' #%d'},
}

-- build the rows of every list once, when the addon loads
for _, list in pairs(warps_markers) do
	local ids = L(map_markers:filter(function(marker)
		return list.types:contains(marker.type)
	end):keyset()):sort()
	list.warps = {}
	local zone_count = {}
	for id in ids:it() do
		local marker = map_markers[id]
		-- a Cavernous Maw has two markers with the same order, the lower id is the present side and the other the [S] side
		if not list.warps[marker.order] then
			local text = res.zones[marker.zone][addon_lang]
			if list.number then
				local first = list.first_in and list.first_in[marker.zone] or list.first or 1
				zone_count[marker.zone] = (zone_count[marker.zone] or first - 1) + 1
				text = text .. list.number:format(zone_count[marker.zone])
			end
			list.warps[marker.order] = text
		end
	end
end

-- Lycopodium is not in map_markers, its rows are the zone names of the zone ids in maps/warps.lua
warps_markers.lycopodium = {warps = {}}
for index, zone_id in pairs(maps_warps.lycopodium) do
	warps_markers.lycopodium.warps[index] = res.zones[zone_id][addon_lang]
end

---the list a 0x056 packet carries, by its Type field
---@type table<integer, {type: string, area: string}>
quest_logs = {
    -- [0x0070] = {type = 'current', area = 'other'},
    [0x00B0] = {type = 'completed', area = 'other'},
    -- [0x00E0] = {type = 'current', area = 'abysseaquests'},
    [0x00E8] = {type = 'completed', area = 'abysseaquests'},
    -- [0x00F0] = {type = 'current', area = 'adoulin'},
    [0x00F8] = {type = 'completed', area = 'adoulin'},
    -- [0x0100] = {type = 'current', area = 'coalition'},
    [0x0108] = {type = 'completed', area = 'coalition'},
	[0x0090] = {type = 'completed', area = 'sandoria'},
	-- [0x0050] = {type = 'current', area = 'sandoria'},
	[0x0098] = {type = 'completed', area = 'bastok'},
	-- [0x0058] = {type = 'current', area = 'bastok'},
	[0x00A0] = {type = 'completed', area = 'windurst'},
	-- [0x0060] = {type = 'current', area = 'windurst'},
	[0x00A8] = {type = 'completed', area = 'jeuno'},
	-- [0x0068] = {type = 'current', area = 'jeuno'},
	[0x00C0] = {type = 'completed', area = 'ahturhgan'},
	-- [0x0080] = {type = 'current', area = 'ahturhgan'},
	[0x00C8] = {type = 'completed', area = 'crystalwar'},
	-- [0x0088] = {type = 'current', area = 'crystalwar'},
	[0x00B8] = {type = 'completed', area = 'outlands'},
	-- [0x0078] = {type = 'current', area = 'outlands'},
	[0x0030] = {type = 'completed', area = 'campaign1'},
	[0x0038] = {type = 'completed', area = 'campaign2'},
	[0x00D0] = {type = 'completed', area = 'nationzilartmissions'},
	[0x00D8] = {type = 'completed', area = 'toauwotgmissions'},
	[0xFFFE] = {type = 'current', area = 'currenttvrmissions'},
	[0xFFFF] = {type = 'current', area = 'currentothermissions'},
}

---build a quest list from the completed bits of packet 0x056, also used for the missions that are sent as bits
---@param quest_type string tab_logs key, also the key of the list in maps/story.lua
---@param completed_bits string raw bytes, bit <quest id> is set when the quest is completed
log_quests = function(quest_type, completed_bits)
	if not completed_bits then return false end
	local log = tab_logs[quest_type]
	local mutual_quests = quests_mutual_exclusive[quest_type]
	log:start()
	local ids = L(maps_story[quest_type]:keyset()):sort()
	for id in ids:it() do
		local quest = maps_story[quest_type][id]
		if quest then
			local completion = has_bit(completed_bits, id)
			local alternative_completed = false
			if not completion and mutual_quests and mutual_quests[id] then
				for alternative in pairs(mutual_quests) do
					if has_bit(completed_bits, alternative) then
						alternative_completed = true
					end
				end
			end
			-- a mutually exclusive quest is not listed or counted when one of its alternatives is completed
			if not alternative_completed then
				log:add(quest.name, completion, quest.extra)
			end
		end
	end
	log:save_counts()
	log:announce_changes()
end

---build a mission list from the current mission of packet 0x056, every mission before it is completed
---@param mission_type string tab_logs key, also the key of the list in maps/story.lua
---@param current_mission_id integer over 999 when the expansion is not started
log_missions = function(mission_type, current_mission_id)
	if not maps_story[mission_type] then return false end
	if current_mission_id > 999 then
		current_mission_id = 0
	end
	if current_mission_id < 0 then
		current_mission_id = current_mission_id + 2147483648
	end
	local log = tab_logs[mission_type]
	log:start()
	local keys = L(maps_story[mission_type]:keyset()):sort()
	for key in keys:it() do
		local mission = maps_story[mission_type][key]
		log:add(mission.name, current_mission_id > mission.id)
	end
	log:save_counts()
	log:announce_changes()
end

---build one warp list from packet 0x063 (order 6)
---@param warptype string tab_logs key, also the key in warps_bytes and in warps_markers
---@param warps_data string the whole packet, the bytes of the list are cut out with warps_bytes
log_warps = function(warptype, warps_data)
	if not warps_data then return end
	local subdata = warps_data:sub(unpack(warps_bytes[warptype]))
	local log = tab_logs[warptype]
	log:start()
	for index, text in pairs(warps_markers[warptype].warps) do
		log:add(text, has_bit(subdata, index))
	end
	log:save_counts()
	log:announce_changes()
end

---build the visited zones list from packet 0x008
---@param data string the whole packet, bytes 5 to 52 hold one bit for each zone id
log_visitedzones = function(data)
	local subdata = data:sub(5, 52)
	local zones_exclusion = S{0, 131} -- unknown and jail
	local log = tab_logs.zones
	log:start()
	for _, zone in pairs(res.zones) do
		if not zones_exclusion:contains(zone.id) then
			local name = zone.en
			if zone.id == 227 or zone.id == 228 then
				name = zone.en .. ' (Pirates)'
			end
			log:add(name, has_bit(subdata, zone.id))
		end
	end
	log:save_counts()
	log:announce_changes()
end

---like log_warps, but saved under other names so it's not counted in total checklist progress, until we figure out what they mean
---@param warptype string tab_logs key, also the key in warps_bytes and maps/warps.lua
---@param warps_data string the whole packet
log_unknownwarps = function(warptype, warps_data)
	if not warps_data then return end
	local subdata = warps_data:sub(unpack(warps_bytes[warptype]))
	local log = tab_logs[warptype]
	log:start()
	for index, name in pairs(maps_warps[warptype]) do
		log:add(name, has_bit(subdata, index))
	end
	player_checklist.unknownwarps_unlocked = log.completed
	player_checklist.unknownwarps_unlockable = log.total
	log:announce_changes()
end

---build the Monstrosity race and job instincts list from packet 0x063 (order 4)
---@param racejobinstincts string raw bytes, bit <item id - 30474> is set when the instinct is owned
log_racejobinstincts = function(racejobinstincts)
	if not racejobinstincts then return end
	local log = tab_logs.racejobinstincts
	log:start()
	for id in racejobinstinctsids:it() do
		log:add(res.items[id][addon_lang], has_bit(racejobinstincts, id - 30474))
	end
	log:save_counts()
	log:announce_changes()
end

---build the Monstrosity levels list, a species is completed at level 99
---@param levels1 string first half of the levels, from packet 0x063 (order 3), one byte for each species
---@param levels2 string second half of the levels, from packet 0x063 (order 4)
log_monsterlevels = function(levels1, levels2)
	if not levels1 or not levels2 then return end
	local levels = levels1 .. levels2
	local log = tab_logs.monsterlevels
	log:start()
	for id in monstrosity_speciesids:it() do
		local level = levels:byte(id + 1)
		log:add('Lv. ' .. level .. ' ' .. res.monstrosity[id][addon_lang], level == 99)
	end
	log:save_counts()
	log:announce_changes()
end

---build the Monstrosity variants list from packet 0x063 (order 4)
---@param variants_bitfield string raw bytes, bit <monstrosity id - 256> is set when the variant is unlocked
log_variants = function(variants_bitfield)
	if not variants_bitfield then return end
	local log = tab_logs.monstervariants
	log:start()
	for id in monstrosity_variantsids:it() do
		log:add(res.monstrosity[id][addon_lang], has_bit(variants_bitfield, (id - 256)))
	end
	log:save_counts()
	log:announce_changes()
end

---build the Monstrosity instincts list, three tiers for each species
---@param instinct_bitfield string raw bytes, 2 bits for each species: the tiers owned (0 to 3)
log_monsterinstincts = function(instinct_bitfield)
	if not instinct_bitfield then return end
	local monsterinstincts = twobits_to_table(instinct_bitfield)
	local log = tab_logs.monsterinstincts
	log:start()
	for id in monstrosity_speciesids:it() do
		for instinct_index = 1, 3 do -- loop 1 to 3 for 3 tiers
			-- +1 because the table starts with monster index 0
			log:add(res.items[(id * 3) + 0x7400 + instinct_index - 1][addon_lang], monsterinstincts[id + 1] >= instinct_index)
		end
	end
	log:save_counts()
	log:announce_changes()
end

---build the RoE list from the four parts of packet 0x112 joined together
---@param roe_data string raw bytes, bit <objective id> is set when the objective is completed
log_roe = function(roe_data)
	local log = tab_logs.roe
	local roe_shields = {
		["Guild Master's Request 1"] = {2168, 2172, 2176, 2180, 2184, 2188, 2192, 2196},
		["Guild Master's Request 2"] = {2169, 2173, 2177, 2181, 2185, 2189, 2193, 2197},
		["Guild Master's Request 3"] = {2170, 2174, 2178, 2182, 2186, 2190, 2194, 2198},
		["Guild Master's Request 4"] = {2171, 2175, 2179, 2183, 2187, 2191, 2195, 2199},
	}
	log:start()
	for id in roeids:it() do
		log:add(res.roe_objectives[id][addon_lang], has_bit(roe_data, id))
	end
	-- do only crafting shields: a tier is completed when any of its objectives is
	for guildmaster_request_tier, roelist in pairs(roe_shields) do
		local completion = false
		for _, id in pairs(roelist) do
			if has_bit(roe_data, id) then
				completion = true
			end
		end
		log:add(guildmaster_request_tier, completion)
	end
	log:save_counts()
	log:announce_changes()
end

---build the MMM vouchers list from packet 0x0AD
---@param bitfield string raw bytes, bit <item id - 28736> is set when the voucher is owned
log_mmmvouchers = function(bitfield)
	if not bitfield then return end
	local log = tab_logs.mmmvouchers
	log:start()
	for id in mmmvouchersids:it() do
		log:add(res.items[id][addon_lang], has_bit(bitfield, id - 28736))
	end
	log:save_counts()
	log:announce_changes()
end

---build the MMM runes list from packet 0x0AD
---@param bitfield string raw bytes, bit <item id - 28800> is set when the rune is owned
log_mmmrunes = function(bitfield)
	if not bitfield then return end
	local log = tab_logs.mmmrunes
	log:start()
	for id in mmmrunesids:it() do
		log:add(res.items[id][addon_lang], has_bit(bitfield, id - 28800))
	end
	log:save_counts()
	log:announce_changes()
end

---save the automaton attachments the player owns, from packet 0x044 (sent when PUP is the main job)
---@param data string the whole packet
update_pupattachments = function(data)
	local total, complete = 0, 0
	local pup_bitfields = data:sub(0x018 + 1, 0x018 + 68) -- mapped to pupattachmentsids-8192
	menus_util.mark_talked('pupattachments')
	for id in pupattachmentsids:it() do
		total = total + 1
		if has_bit(pup_bitfields, id - 8192) then
			complete = complete + 1
			player_checklist.pup_attachments[tostring(id)] = true
		end
	end
	player_checklist.pupattachments_total = total
	if complete > player_checklist.pupattachments_completed then -- to avoid spam save()
		player_checklist.pupattachments_completed = complete
		player_checklist:save()
	end
end

---build the automaton attachments list from the saved attachments
log_pupattachments = function()
	local log = tab_logs.pupattachments
	log:start()
	for id in pupattachmentsids:it() do
		log:add(res.items[id][addon_lang], player_checklist.pup_attachments[tostring(id)] == true)
	end
end

---build the Trust celestite list from packet 0x08F
---@param bitfield string raw bytes, bit <item id - 29424> is set when the celestite is owned
log_celestite = function(bitfield)
	local log = tab_logs.celestite
	log:start()
	for id in celestiteids:it() do
		log:add(res.items[id][addon_lang], has_bit(bitfield, id - 29424))
	end
	log:save_counts()
	log:announce_changes()
end