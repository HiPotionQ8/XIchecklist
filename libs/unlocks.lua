-- One group of saved unlocks, like outposts, fishes or titles: playertracker[key][tostring(id)] = true
-- Create with Unlocks.new(), then use unlocks:add(id) when a menu shows it and unlocks:has(id) when listing

local util = require('libs/util')

local Unlocks = {}
Unlocks.__index = Unlocks

-- tab: tab_logs key, its name starts the chat message
-- name_of: function(id) returning the unlock's name for chat
-- key, subkey: where it's saved, playertracker[key] or playertracker[key][subkey]
Unlocks.new = function(tab, name_of, key, subkey)
	local self = setmetatable({}, Unlocks)
	self.tab = tab
	self.name_of = name_of
	self.key = key
	self.subkey = subkey
	return self
end

-- the saved table, looked up every time because playertracker is a new table after login or //lua r
Unlocks.saved = function(self)
	local saved = playertracker[self.key]
	if self.subkey then
		saved = saved[self.subkey]
	end
	return saved
end

Unlocks.has = function(self, id)
	return self:saved()[tostring(id)] == true
end

-- save the unlock and log it in chat, returns true when it was new
Unlocks.add = function(self, id)
	if self:has(id) then
		return false
	end
	self:saved()[tostring(id)] = true
	util.addon_log(defaulttab_logs[self.tab].name .. ': ' .. self.name_of(id) .. ' added')
	return true
end

return Unlocks
