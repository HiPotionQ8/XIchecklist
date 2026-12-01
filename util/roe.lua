local roe_util = {}
local roe_shields = {
	["Guild Master's Request 1"] = {2168, 2172, 2176, 2180, 2184, 2188, 2192, 2196},
	["Guild Master's Request 2"] = {2169, 2173, 2177, 2181, 2185, 2189, 2193, 2197},
	["Guild Master's Request 3"] = {2170, 2174, 2178, 2182, 2186, 2190, 2194, 2198},
	["Guild Master's Request 4"] = {2171, 2175, 2179, 2183, 2187, 2191, 2195, 2199},
}

roe_util.log_roe = function(roe_data)
	local output_list = {}
	local total, complete = 0,0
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
		total = total+1
		local tiercomplete = 0
		local completion = false
		for id in pairs(roelist) do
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

return roe_util