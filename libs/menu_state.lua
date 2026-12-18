-- The NPC menu the player is in, from the outgoing menu choice (0x05B)
-- fields: npcindex, zoneid, ['Option Index'], ['Secondary Option Index'], _unknown1

local MenuState = {}
MenuState.__index = MenuState

MenuState.new = function()
	return setmetatable({}, MenuState)
end

-- forget the menu (0x052 and on load)
MenuState.reset = function(self)
	for key in pairs(self) do
		self[key] = nil
	end
end

-- remember the menu choice the player just sent
MenuState.set_from = function(self, parseddata, data)
	self:reset()
	self.npcindex = parseddata['Target Index']
	self.zoneid = parseddata.Zone
	self['Option Index'] = parseddata['Option Index']
	self['Secondary Option Index'] = string.byte(data, 12)
	self._unknown1 = parseddata._unknown1
end

-- true when the remembered NPC is in the current zone
MenuState.in_zone = function(self)
	return self.npcindex ~= nil and self.zoneid == windower.ffxi.get_info().zone
end

return MenuState
