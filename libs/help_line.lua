---One addon help line ("You must talk to ..."), with the NPC key that marks it done,
---or with a condition function for a line that is done by something else than talking to an NPC
---addonhelptext entries become HelpLine objects with HelpLine.convert_all()
---@class HelpLine
---@field category string
---@field text string
---@field key string
---@field condition function
local HelpLine = {}
HelpLine.__index = HelpLine

---make a HelpLine
---@param category string addonhelptext key, the tab the line belongs to
---@param text string the line shown in the menu
---@param key string player_checklist.talk_to_npc key that marks the line done
---@param condition function used instead of key, returns true while the line is done
---@return HelpLine
HelpLine.new = function(category, text, key, condition)
	local self = setmetatable({}, HelpLine)
	self.category = category
	self.text = text
	self.key = key
	self.condition = condition
	return self
end

---os.time() of the last talk (0 when talked before timestamps existed), nil when never talked
---a line with a condition counts as talked just now while its condition is true, and as never talked otherwise
---@param self HelpLine
---@return integer? time
HelpLine.last_talked = function(self)
	if self.condition then
		return self.condition() == true and os.time() or nil
	end
	if player_checklist.talk_to_npc[self.key] ~= true then
		return nil
	end
	return player_checklist.talk_to_npc_time[self.key] or 0
end

---seconds since the last talk, math.huge when never talked
---@param self HelpLine
---@param now integer? os.time() to compare with, read again when left out
---@return number seconds
HelpLine.age = function(self, now)
	local last = self:last_talked()
	return last and ((now or os.time()) - last) or math.huge
end

---true when the line is talked to; with checkins_days > 0 the talk must also be less than that many days old
---@param self HelpLine
---@param now integer? os.time() to compare with, read again when left out
---@return boolean is_done
HelpLine.is_done = function(self, now)
	if self:last_talked() == nil then
		return false
	end
	local max_age = (tonumber(addon_settings.checkins_days) or 0) * 86400
	return max_age == 0 or self:age(now) < max_age
end

---turn every {text, key, condition} in addonhelptext into a HelpLine (in place), returns them all in one list
---@param helptext table addonhelptext: for each category a list of {text, key, condition}
---@return HelpLine[] all
HelpLine.convert_all = function(helptext)
	local all = {}
	for category, helps in pairs(helptext) do
		for i, help in ipairs(helps) do
			helps[i] = HelpLine.new(category, help[1], help[2], help[3])
			table.insert(all, helps[i])
		end
	end
	return all
end

return HelpLine
