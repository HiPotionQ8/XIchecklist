local roe_util = {}
local roe_exclusions = require('../maps/roe_objectives_extra')
--local roe_data = ''

local excluded_categories = S{
	75,			-- Content (Ambuscade)
	81,			-- Daily Objectives
	119, 120, 121, 122, 123, 124, -- Unity (Shared A-F)
	125, 126, 127, 128, 129, 130, 131, 132, 133, 136, 137, -- Unity leaders
	153, 154, 155, 156, 157, 158, 159, 160, -- Crafting: Escutcheon (will be counted in a seperate loop)
	--162, 163, 164, 165, 166, -- 15th Vana'versary I-V (cant exclude category, first objectives of each category (non repeatable) counts
	168,		-- A.M.A.N. Trove
	169,		-- Monthly Objectives
	170,		-- 17th Vana'versary
	172,		-- RoE Quests 4
}

local roeids = L{}
for _, cat in pairs(res.roe_categories) do
	if cat.objectives and not excluded_categories:contains(cat.id) then
		for _, id in ipairs(cat.objectives) do
			if not roe_exclusions.excluded:contains(id) then
				roeids:append(id)
			end
		end
	end
end
roeids:sort()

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
	for guildmaster_request_tier, roelist in pairs(roe_exclusions.shields) do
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