local mons_util = {}
monstrosity_speciesids = L(res.monstrosity:filter(function(monster)
		return monster.id == monster.species and not monster.unlearnable
	end):keyset()):sort()
monstrosity_variantsids = L(res.monstrosity:filter(function(monster)
		return monster.id ~= monster.species and not monster.unlearnable
	end):keyset()):sort()
racejobinstinctsids = L(res.items:filter(function(item)
		return item.type==30 and item.id >=30474
	end):keyset()):sort()

mons_util.monster_levelspacket = {
	[1] = nil,
	[2] = nil,
}

mons_util.log_racejobinstincts = function(racejobinstincts)
	if racejobinstincts==nil then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in racejobinstinctsids:it() do
		total = total+1
		local completion = false
		if util.has_bit(racejobinstincts, id-30474) then
			complete = complete+1
			completion = true
		end
		table.insert(output_list, util.list_item(nil, res.items[id][addon_lang], completion))
	end
	playertracker.racejobinstinct_completed = complete
	playertracker.racejobinstinct_total = total
	tab_logs.racejobinstincts = {
		name = tab_logs.racejobinstincts.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

mons_util.log_monsterlevels = function()
	local monsterlevels = nil
	if (mons_util.monster_levelspacket[1] == nil or mons_util.monster_levelspacket[2] == nil) then 
		return
	else 
		monsterlevels = util.bytes_to_table(mons_util.monster_levelspacket[1] .. mons_util.monster_levelspacket[2])
	end
	if monsterlevels==nil then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in monstrosity_speciesids:it() do
		total = total+1
		local completion = false
		complete = complete + math.floor(monsterlevels[id]/99)
		if (monsterlevels[id] == 99) then completion = true end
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

mons_util.log_variants = function(variants_bitfield)
	if variants_bitfield==nil then return end
	local output_list = {}
	local total, complete = 0, 0
	for id in monstrosity_variantsids:it() do
		total = total+1
		local completion = false
		if util.has_bit(variants_bitfield, (id-256)) then
			complete = complete+1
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

mons_util.log_monsterinstincts = function(monsterinstincts)
	if monsterinstincts==nil then return end
	local output_list = {}
	--local instincts_unlocks = util.twobits_to_table(monsterinstincts)
	local total, complete = 0, 0
	for id in monstrosity_speciesids:it() do
		total = total+3
		for instinct_index=1, 3 do -- loop 1 to 3 for 3 tiers
			local completion = false
			if (monsterinstincts[id+1] >= instinct_index) then -- +1 because the table starts with monster index 0
				complete = complete+1
				completion = true
			end
			table.insert(output_list, util.list_item(nil, res.items[(id*3)+0x7400+instinct_index-1][addon_lang], completion))
		end
	end
	playertracker.monsterinsincts_completed = complete
	playertracker.monsterinsincts_total = total
	tab_logs.monsterinstincts = {
		name = tab_logs.monsterinstincts.name,
		completed = complete,
		total = total,
		items = output_list
	}
end

return mons_util