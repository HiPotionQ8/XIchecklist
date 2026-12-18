local quests_mutual_exclusive = require('../maps/quests_mutual_exclusive')
local maps_story = require('../maps/story')
local maps_warps = require('../maps/warps')

local warps_bytes = {
	homepoints = {0x08+1, 0x17+1},
	survivalguides = {0x18+1, 0x27+1},
	waypoints = {0x28+1 , 0x37+1},
	telepoints = {0x38+1, 0x3B+1},
	cavernousmaws = {0x3C+1, 0x3F+1},
	lycopodium = {0x3C+1, 0x3F+1},
	eschanportals = {0x40+1, 0x44+1},
	unknownwarps = {0x3C+1, 0x3F+1},
}

_G.quest_logs = {
    --[0x0070] = {type='current', area='other'},
    [0x00B0] = {type='completed', area='other'},
    --[0x00E0] = {type='current', area='abyssea'},
    [0x00E8] = {type='completed', area='abyssea'},
    --[0x00F0] = {type='current', area='adoulin'},
    [0x00F8] = {type='completed', area='adoulin'},
    --[0x0100] = {type='current', area='coalition'},
    [0x0108] = {type='completed', area='coalition'},
	[0x0090] = {type='completed', area='sandoria'},
	--[0x0050] = {type='current', area='sandoria'},
	[0x0098] = {type='completed', area='bastok'},
	--[0x0058] = {type='current', area='bastok'},
	[0x00A0] = {type='completed', area='windurst'},
	--[0x0060] = {type='current', area='windurst'},
	[0x00A8] = {type='completed', area='jeuno'},
	--[0x0068] = {type='current', area='jeuno'},
	[0x00C0] = {type='completed', area='ahturhgan'},
	--[0x0080] = {type='current', area='ahturhgan'},
	[0x00C8] = {type='completed', area='crystalwar'},
	--[0x0088] = {type='current', area='crystalwar'},
	[0x00B8] = {type='completed', area='outlands'},
	--[0x0078] = {type='current', area='outlands'},
	[0x0030] = {type='completed', area='campaign1'},
	[0x0038] = {type='completed', area='campaign2'},
	[0x00D0] = {type='completed', area='nationzilartmissions'},
	[0x00D8] = {type='completed', area='toauwotgmissions'},
	[0xFFFE] = {type='current', area='currenttvrmissions'},
	[0xFFFF] = {type='current', area='currentothermissions'},
}

log_quests = function(quest_type)
    if not packetslog.quests.completed[quest_type] then return false end
	if (quest_type == 'campaign1' or quest_type == 'campaign2') then
		quest_type = 'campaign'
	end
	if (quest_type == 'campaign') then
		if not packetslog.quests.completed.campaign1 then return false end
		if not packetslog.quests.completed.campaign2 then return false end
		packetslog.quests.completed[quest_type] = packetslog.quests.completed.campaign1 .. packetslog.quests.completed.campaign2
	end
	local log = tab_logs[quest_type]
	local completed_bits = packetslog.quests.completed[quest_type]
	local mutual_quests = quests_mutual_exclusive[quest_type]
	log:start()
	local ids = L(maps_story[quest_type]:keyset()):sort()
	for id in ids:it() do
		local quest = maps_story[quest_type][id]
		if quest then
			local completion = util.has_bit(completed_bits, id)
			local alternative_completed = false
			if not completion and mutual_quests and mutual_quests[id] then
				for alternative in pairs(mutual_quests) do
					if util.has_bit(completed_bits, alternative) then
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
end

log_missions = function(mission_type, current_mission_id)
	if (not maps_story[mission_type]) then return false end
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
end

log_warps = function(warptype)
	if not packetslog.warps_data then return end
	local subdata = packetslog.warps_data:sub(unpack(warps_bytes[warptype]))
	local log = tab_logs[warptype]
	log:start()
	for index, name in pairs(maps_warps[warptype]) do
		log:add(name, util.has_bit(subdata, index), nil, warptype)
	end
	log:save_counts()
end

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
			log:add(name, util.has_bit(subdata, zone.id))
		end
	end
	log:save_counts()
end

log_unknownwarps = function(warptype) -- like log_warps, but saved under other names so it's not counted in total checklist progress, until we figure out what they mean
	if not packetslog.warps_data then return end
	local subdata = packetslog.warps_data:sub(unpack(warps_bytes[warptype]))
	local log = tab_logs[warptype]
	log:start()
	for index, name in pairs(maps_warps[warptype]) do
		log:add(name, util.has_bit(subdata, index), nil, warptype)
	end
	player_checklist.unknownwarps_unlocked = log.completed
	player_checklist.unknownwarps_unlockable = log.total
end

log_racejobinstincts = function(racejobinstincts)
	if not racejobinstincts then return end
	local log = tab_logs.racejobinstincts
	log:start()
	for id in racejobinstinctsids:it() do
		log:add(res.items[id][addon_lang], util.has_bit(racejobinstincts, id - 30474))
	end
	log:save_counts()
end

log_monsterlevels = function()
	local monsterlevels = nil
	if not packetslog.monstrosity_levels[1] or not packetslog.monstrosity_levels[2] then 
		return
	else 
		monsterlevels = util.bytes_to_table(packetslog.monstrosity_levels[1] .. packetslog.monstrosity_levels[2])
	end
	if not monsterlevels then return end
	local log = tab_logs.monsterlevels
	log:start()
	for id in monstrosity_speciesids:it() do
		log:add('Lv. ' .. monsterlevels[id] .. ' ' .. res.monstrosity[id][addon_lang], monsterlevels[id] == 99)
	end
	log:save_counts()
end

log_variants = function(variants_bitfield)
	if not variants_bitfield then return end
	local log = tab_logs.monstervariants
	log:start()
	for id in monstrosity_variantsids:it() do
		log:add(res.monstrosity[id][addon_lang], util.has_bit(variants_bitfield, (id - 256)))
	end
	log:save_counts()
end

log_monsterinstincts = function(monsterinstincts)
	if not monsterinstincts then return end
	local log = tab_logs.monsterinstincts
	log:start()
	for id in monstrosity_speciesids:it() do
		for instinct_index = 1, 3 do -- loop 1 to 3 for 3 tiers
			-- +1 because the table starts with monster index 0
			log:add(res.items[(id * 3) + 0x7400 + instinct_index - 1][addon_lang], monsterinstincts[id + 1] >= instinct_index)
		end
	end
	log:save_counts()
end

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
		log:add(res.roe_objectives[id][addon_lang], util.has_bit(roe_data, id))
	end
	-- do only crafting shields: a tier is completed when any of its objectives is
	for guildmaster_request_tier, roelist in pairs(roe_shields) do
		local completion = false
		for _, id in pairs(roelist) do
			if util.has_bit(roe_data, id) then
				completion = true
			end
		end
		log:add(guildmaster_request_tier, completion)
	end
	log:save_counts()
end

log_mmmvouchers = function(bitfield)
	if not bitfield then return end
	local log = tab_logs.mmmvouchers
	log:start()
	for id in mmmvouchersids:it() do
		log:add(res.items[id][addon_lang], util.has_bit(bitfield, id - 28736))
	end
	log:save_counts()
end

log_mmmrunes = function(bitfield)
	if not bitfield then return end
	local log = tab_logs.mmmrunes
	log:start()
	for id in mmmrunesids:it() do
		log:add(res.items[id][addon_lang], util.has_bit(bitfield, id - 28800))
	end
	log:save_counts()
end

update_pupattachments = function(data)
	local total, complete = 0, 0
	local pup_bitfields = data:sub(0x018 + 1, 0x018 + 68) -- mapped to pupattachmentsids-8192
	menus_util.mark_talked('pupattachments')
	for id in pupattachmentsids:it() do
		total = total + 1
		if util.has_bit(pup_bitfields, id - 8192) then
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

log_pupattachments = function()
	local log = tab_logs.pupattachments
	log:start()
	for id in pupattachmentsids:it() do
		log:add(res.items[id][addon_lang], player_checklist.pup_attachments[tostring(id)] == true)
	end
end

log_celestite = function(bitfield)
	local log = tab_logs.celestite
	log:start()
	for id in celestiteids:it() do
		log:add(res.items[id][addon_lang], util.has_bit(bitfield, id - 29424))
	end
	log:save_counts()
end