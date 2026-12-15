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
    local complete,total = 0, 0
	local output_list = {}
	local ids = L(maps_story[quest_type]:keyset()):sort()
	for id in ids:it() do
		local mutualcompleted = false
		local completion = false
		if maps_story[quest_type][id] then
			total = total + 1
            if util.has_bit(packetslog.quests.completed[quest_type], id) then
                complete = complete + 1
				completion = true
			else
				if (quests_mutual_exclusive[quest_type] and quests_mutual_exclusive[quest_type][id]) then -- check if mutual quests involved
					--total = total - quests_mutual_exclusive[quest_type]:length() + 1 -- avoid multiple counts
					for alternative in pairs(quests_mutual_exclusive[quest_type]) do
						if util.has_bit(packetslog.quests.completed[quest_type], alternative) then
							total = total - 1 --reduce total if alternative mutually exclusive quest is completed
							mutualcompleted = true
						end
					end
				end
            end
			if (not mutualcompleted) then
				table.insert(output_list, util.list_item(nil, maps_story[quest_type][id].name, completion, maps_story[quest_type][id].extra))
			end
        end
	end
	playertracker[quest_type..'_completed'] = complete
	playertracker[quest_type..'_total'] = total
	tab_logs[quest_type] = {
		name = tab_logs[quest_type].name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_missions = function(mission_type, current_mission_id)
	if (not maps_story[mission_type]) then return false end
	if current_mission_id > 999 then
		current_mission_id = 0
	end
	if current_mission_id < 0 then
		current_mission_id = current_mission_id + 2147483648
	end
	local complete,total = 0, 0
	local output_list = {}
	local keys = L(maps_story[mission_type]:keyset()):sort()
	for key in keys:it() do
		total = total + 1
		local completion = false
		if (current_mission_id > maps_story[mission_type][key].id) then
			completion = true
			complete = complete + 1
		end
		table.insert(output_list, util.list_item(nil, maps_story[mission_type][key].name, completion))
	end
	playertracker[mission_type..'_completed'] = complete
	playertracker[mission_type..'_total'] = total
	tab_logs[mission_type] = {
		name = tab_logs[mission_type].name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_warps = function(warptype)
	if not packetslog.warps_data then return end
	local subdata = packetslog.warps_data:sub(unpack(warps_bytes[warptype]))
	local total, complete = 0, 0
	local output_list = {}
	-- check for obtained warp
	for index, name in pairs(maps_warps[warptype]) do
		total = total + 1
		local completion = false
		if util.has_bit(subdata, index) then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(warptype, name, completion))
	end
	playertracker[warptype..'_completed'] = complete
	playertracker[warptype..'_total'] = total
	tab_logs[warptype] = {
		name = tab_logs[warptype].name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_visitedzones = function(data)
	local subdata = data:sub(5, 52)
	local total, complete = 0, 0
	local zones_exclusion = S{0, 131} -- unknown and jail
	local output_list = {}
	for _, zone in pairs(res.zones) do
		total = total + 1
		local completion = false
		local name = zone.en
		if zones_exclusion:contains(zone.id) then
			total = total - 1
		end
		if util.has_bit(subdata, zone.id) and not zones_exclusion:contains(zone.id) then
			complete = complete + 1
			completion = true
		end
		if not zones_exclusion:contains(zone.id) then
			if zone.id == 227 or zone.id == 228 then
				name = zone.en .. ' (Pirates)'
			end
			table.insert(output_list, util.list_item(nil, name, completion))
		end
	end
	playertracker.zones_completed = complete
	playertracker.zones_total = total
	tab_logs.zones = {
		name = tab_logs.zones.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_unknownwarps = function(warptype) -- copy of log_warps, but avoiding counting this category in total checklist progress, until we figure out what they mean
	if not packetslog.warps_data then return end
	local subdata = packetslog.warps_data:sub(unpack(warps_bytes[warptype]))
	local total, complete = 0, 0
	local output_list = {}
	-- check for obtained warp
	for index, name in pairs(maps_warps[warptype]) do
		total = total + 1
		local completion = false
		if util.has_bit(subdata, index) then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(warptype, name, completion))
	end
	playertracker.unknownwarps_unlocked = complete
	playertracker.unknownwarps_unlockable = total
	tab_logs[warptype] = {
		name = tab_logs[warptype].name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_racejobinstincts = function(racejobinstincts)
	if not racejobinstincts then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in racejobinstinctsids:it() do
		total = total + 1
		local completion = false
		if util.has_bit(racejobinstincts, id - 30474) then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.items[id][addon_lang], completion))
	end
	playertracker.racejobinstincts_completed = complete
	playertracker.racejobinstincts_total = total
	tab_logs.racejobinstincts = {
		name = tab_logs.racejobinstincts.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_monsterlevels = function()
	local monsterlevels = nil
	if not packetslog.monstrosity_levels[1] or not packetslog.monstrosity_levels[2] then 
		return
	else 
		monsterlevels = util.bytes_to_table(packetslog.monstrosity_levels[1] .. packetslog.monstrosity_levels[2])
	end
	if not monsterlevels then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in monstrosity_speciesids:it() do
		total = total + 1
		local completion = false
		complete = complete + math.floor(monsterlevels[id] / 99)
		completion = monsterlevels[id] == 99
		table.insert(output_list, util.list_item(nil, 'Lv. ' .. monsterlevels[id] .. ' ' .. res.monstrosity[id][addon_lang], completion)) -- add monster
	end
	playertracker.monsterlevels_completed = complete
	playertracker.monsterlevels_total = total
	tab_logs.monsterlevels = {
		name = tab_logs.monsterlevels.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_variants = function(variants_bitfield)
	if not variants_bitfield then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in monstrosity_variantsids:it() do
		total = total + 1
		local completion = false
		if util.has_bit(variants_bitfield, (id - 256)) then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.monstrosity[id][addon_lang], completion))
	end
	playertracker.monstervariants_completed = complete
	playertracker.monstervariants_total = total
	tab_logs.monstervariants = {
		name = tab_logs.monstervariants.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_monsterinstincts = function(monsterinstincts)
	if not monsterinstincts then return end
	local output_list = {}
	--local instincts_unlocks = util.twobits_to_table(monsterinstincts)
	local total, complete = 0, 0
	for id in monstrosity_speciesids:it() do
		total = total + 3
		for instinct_index = 1, 3 do -- loop 1 to 3 for 3 tiers
			local completion = false
			if (monsterinstincts[id + 1] >= instinct_index) then -- +1 because the table starts with monster index 0
				complete = complete + 1
				completion = true
			end
			table.insert(output_list, util.list_item(nil, res.items[(id * 3) + 0x7400 + instinct_index - 1][addon_lang], completion))
		end
	end
	playertracker.monsterinstincts_completed = complete
	playertracker.monsterinstincts_total = total
	tab_logs.monsterinstincts = {
		name = tab_logs.monsterinstincts.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_roe = function(roe_data)
	local output_list = {}
	local total, complete = 0, 0
	local roe_shields = {
		["Guild Master's Request 1"] = {2168, 2172, 2176, 2180, 2184, 2188, 2192, 2196},
		["Guild Master's Request 2"] = {2169, 2173, 2177, 2181, 2185, 2189, 2193, 2197},
		["Guild Master's Request 3"] = {2170, 2174, 2178, 2182, 2186, 2190, 2194, 2198},
		["Guild Master's Request 4"] = {2171, 2175, 2179, 2183, 2187, 2191, 2195, 2199},
	}
	for id in roeids:it() do
		total = total + 1
		local completion = false
		if util.has_bit(roe_data, id) then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.roe_objectives[id][addon_lang], completion))
	end
	-- do only crafting shields
	for guildmaster_request_tier, roelist in pairs(roe_shields) do
		total = total + 1
		local tiercomplete = 0
		local completion = false
		for _, id in pairs(roelist) do
			if util.has_bit(roe_data, id) then
				tiercomplete = 1
				completion = true
			end
		end
		complete = complete + tiercomplete
		table.insert(output_list, util.list_item(nil, guildmaster_request_tier, completion))
	end
	playertracker.roe_completed = complete
	playertracker.roe_total = total
	tab_logs.roe = {
		name = tab_logs.roe.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_mmmvouchers = function(bitfield)
	if not bitfield then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in mmmvouchersids:it() do
		total = total + 1
		local completion = false
		if util.has_bit(bitfield, id - 28736) then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.items[id][addon_lang], completion))
	end
	playertracker.mmmvouchers_completed = complete
	playertracker.mmmvouchers_total = total
	tab_logs.mmmvouchers = {
		name = tab_logs.mmmvouchers.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

log_mmmrunes = function(bitfield)
	if not bitfield then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in mmmrunesids:it() do
		total = total + 1
		local completion = false
		if util.has_bit(bitfield, id - 28800)  then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.items[id][addon_lang], completion))
	end
	playertracker.mmmrunes_completed = complete
	playertracker.mmmrunes_total = total
	tab_logs.mmmrunes = {
		name = tab_logs.mmmrunes.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

update_pupattachments = function(data)
	local total, complete = 0, 0
	local pup_bitfields = data:sub(0x018 + 1, 0x018 + 68) -- mapped to pupattachmentsids-8192
	menus_util.mark_talked('pupattachments')
	for id in pupattachmentsids:it() do
		total = total + 1
		if util.has_bit(pup_bitfields, id - 8192) then
			complete = complete + 1
			playertracker.pup_attachments[tostring(id)] = true
		end
	end
	playertracker.pupattachments_total = total
	if complete > playertracker.pupattachments_completed then -- to avoid spam save()
		playertracker.pupattachments_completed = complete
		playertracker:save()
	end
end

log_pupattachments = function()
	local output_list = {}
	local total, obtained = 0, 0
	for id in pupattachmentsids:it() do
		local completion = false
		total = total + 1
		if playertracker.pup_attachments[tostring(id)] == true then
			obtained = obtained + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.items[id][addon_lang], completion))
	end
	tab_logs.pupattachments = {
		name = tab_logs.pupattachments.name,
		completed = obtained,
		total = total,
		items = output_list
	}
end

log_celestite = function(bitfield)
	local output_list = {}
	local total, complete = 0, 0
	for id in celestiteids:it() do
		total = total + 1
		local completion = false
		if util.has_bit(bitfield, id - 29424)  then
			complete = complete + 1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.items[id][addon_lang], completion))
	end
	playertracker.celestite_completed = complete
	playertracker.celestite_total = total
	tab_logs.celestite = {
		name = tab_logs.celestite.name,
		completed = complete,
		total = total,
		items = output_list
	}
end