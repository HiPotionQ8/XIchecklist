---The NPC menu the player is in, from the outgoing menu choice (0x05B)
---every field is nil until the player picks a menu option, and again after reset()
---@class MenuState
---@field npcindex integer index of the NPC in the zone, 'Target Index' in the packet
---@field zoneid integer the zone the choice was made in
---@field ['Option Index'] integer the option the player picked
---@field ['Secondary Option Index'] integer byte 12 of the packet
---@field _unknown1 integer the packet field of that name, some menus are told apart by it
local MenuState = {}
MenuState.__index = MenuState

---make an empty MenuState
---@return MenuState
MenuState.new = function()
	return setmetatable({}, MenuState)
end

---forget the menu: when the game closes it (0x052), on logout and on (re)load
---@param self MenuState
MenuState.reset = function(self)
	for key in pairs(self) do
		self[key] = nil
	end
end

---remember the menu choice the player just sent
---@param self MenuState
---@param parseddata table the 0x05B packet from packets.parse('outgoing', data)
---@param data string the whole packet, 'Secondary Option Index' is read from it
MenuState.set_from = function(self, parseddata, data)
	self:reset()
	self.npcindex = parseddata['Target Index']
	self.zoneid = parseddata.Zone
	self['Option Index'] = parseddata['Option Index']
	self['Secondary Option Index'] = string.byte(data, 12)
	self._unknown1 = parseddata._unknown1
end

---true when a menu choice is remembered and it was made in the current zone
---@param self MenuState
---@return boolean
MenuState.in_zone = function(self)
	return self.npcindex ~= nil and self.zoneid == windower.ffxi.get_info().zone
end

return MenuState
