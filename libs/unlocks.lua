-- One group of saved unlocks, like outposts, fishes or titles: player_checklist[key][tostring(id)] = true
-- Create with Unlocks.new(), then use unlocks:add(id) when a menu shows it, unlocks:remove(id) when a menu shows it's gone,
-- and unlocks:has(id) when listing

local timeline = require('libs/timeline')

local Unlocks = {}
Unlocks.__index = Unlocks

-- tab: tab_logs key, its name starts the chat message
-- name_of: function(id) returning the unlock's name for chat
-- key, subkey: where it's saved, player_checklist[key] or player_checklist[key][subkey]
Unlocks.new = function(tab, name_of, key, subkey)
	local self = setmetatable({}, Unlocks)
	self.tab = tab
	self.name_of = name_of
	self.key = key
	self.subkey = subkey
	return self
end

-- the saved table, looked up every time because player_checklist is a new table after login or //lua r
Unlocks.saved = function(self)
	local saved = player_checklist[self.key]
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
	timeline.new_item(defaulttab_logs[self.tab].name, self.name_of(id), 'added')
	return true
end

-- un-save the unlock and log it in chat, returns true when it was saved
Unlocks.remove = function(self, id)
	if not self:has(id) then
		return false
	end
	-- false and not nil: the config lib keeps a key it has saved, a nil would be true again on the next load
	self:saved()[tostring(id)] = false
	timeline.new_item(defaulttab_logs[self.tab].name, self.name_of(id), 'removed')
	return true
end

return Unlocks
