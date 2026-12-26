local timeline = require('libs/timeline')

---One group of saved unlocks, like outposts, fishes or titles: player_checklist[key][tostring(id)] = true
---Create with Unlocks.new(), then use unlocks:add(id) when a menu shows it, unlocks:remove(id) when a menu shows it is gone,
---and unlocks:has(id) when listing
---@class Unlocks
---@field tab string
---@field name_of fun(id: integer): string
---@field key string
---@field subkey string?
local Unlocks = {}
Unlocks.__index = Unlocks

---make the Unlocks of one group
---@param tab string tab_logs key, its name starts the chat line
---@param name_of fun(id: integer): string returns the name of an unlock for the chat line
---@param key string where the group is saved, player_checklist[key]
---@param subkey string? for a group saved one level deeper, player_checklist[key][subkey]
---@return Unlocks
Unlocks.new = function(tab, name_of, key, subkey)
	local self = setmetatable({}, Unlocks)
	self.tab = tab
	self.name_of = name_of
	self.key = key
	self.subkey = subkey
	return self
end

---the saved table, looked up every time because player_checklist is a new table after login or //lua r
---@param self Unlocks
---@return table<string, boolean> saved tostring(id) = true for every unlock
Unlocks.saved = function(self)
	local saved = player_checklist[self.key]
	if self.subkey then
		saved = saved[self.subkey]
	end
	return saved
end

---true when the unlock is saved
---@param self Unlocks
---@param id integer
---@return boolean
Unlocks.has = function(self, id)
	return self:saved()[tostring(id)] == true
end

---save the unlock and announce it: chat line and timeline entry, each with its own setting
---@param self Unlocks
---@param id integer
---@return boolean is_new false when it was saved already, nothing is announced then
Unlocks.add = function(self, id)
	if self:has(id) then
		return false
	end
	self:saved()[tostring(id)] = true
	timeline.new_item(defaulttab_logs[self.tab].name, self.name_of(id), 'added')
	return true
end

---un-save the unlock and announce it the same way, returns true when it was saved
---@param self Unlocks
---@param id integer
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
