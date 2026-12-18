-- One addon help line ("You must talk to ..."), with the NPC key that marks it done
-- addonhelptext entries become HelpLine objects with HelpLine.convert_all()

local HelpLine = {}
HelpLine.__index = HelpLine

HelpLine.new = function(category, text, key)
	local self = setmetatable({}, HelpLine)
	self.category = category
	self.text = text
	self.key = key
	return self
end

-- os.time() of the last talk (0 when talked before timestamps existed), nil when never talked
HelpLine.last_talked = function(self)
	if player_checklist.talk_to_npc[self.key] ~= true then
		return nil
	end
	return player_checklist.talk_to_npc_time[self.key] or 0
end

-- seconds since the last talk, math.huge when never talked
HelpLine.age = function(self, now)
	local last = self:last_talked()
	return last and ((now or os.time()) - last) or math.huge
end

-- talked to, and with checkins_days > 0 not longer ago than that
HelpLine.is_done = function(self, now)
	if self:last_talked() == nil then
		return false
	end
	local max_age = (tonumber(addon_settings.checkins_days) or 0) * 86400
	return max_age == 0 or self:age(now) < max_age
end

-- turn every {text, key} in addonhelptext into a HelpLine (in place), returns them all in one list
HelpLine.convert_all = function(helptext)
	local all = {}
	for category, helps in pairs(helptext) do
		for i, help in ipairs(helps) do
			helps[i] = HelpLine.new(category, help[1], help[2])
			table.insert(all, helps[i])
		end
	end
	return all
end

return HelpLine
