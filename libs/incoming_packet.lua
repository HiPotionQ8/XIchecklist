-- One incoming packet id: the function that handles it and what it keeps between packets
-- Create with IncomingPacket.new({handle = function(self, data) ... end}), the 'incoming chunk' event calls packet:receive(data)
-- Packets the game only sends on zone-in are kept with self:remember(key, data) and sent again on load with IncomingPacket.replay()

local util = require('libs/util')

local IncomingPacket = {}
IncomingPacket.__index = IncomingPacket

-- seconds from the first changed packet to the file write, so packets that arrive together are written once
local SAVE_DELAY = 10

-- true when a remembered packet is different from the saved one, the only reason to write the file
IncomingPacket.changed = false

-- def.handle: function(self, data) doing the work for one packet
-- def.last_incoming: true when the last packet Windower kept may be read on addon load
-- self.state: data kept between packets, like the parts of a packet that comes in several pieces
IncomingPacket.new = function(def)
	local self = setmetatable({}, IncomingPacket)
	self.handle = def.handle
	self.last_incoming = def.last_incoming
	self.state = {}
	return self
end

IncomingPacket.receive = function(self, data)
	self:handle(data)
end

-- forget what earlier packets left, on logout and on (re)load
IncomingPacket.reset = function(self)
	self.state = {}
end

-- keep the whole packet as hex text in player_checklist.packets, to send it again on the next load
-- key: unique name for the packet and its type or order, lowercase like the XML tags
IncomingPacket.remember = function(self, key, data)
	if not player then return end
	-- bytes 3-4 count up on every packet, zero them so only a real change counts
	local hex = (data:sub(1, 2) .. '\0\0' .. data:sub(5)):hex(' ')
	if player_checklist.packets[key] ~= hex then
		player_checklist.packets[key] = hex
		if not IncomingPacket.changed then
			IncomingPacket.changed = true
			coroutine.schedule(IncomingPacket.save_changed, SAVE_DELAY)
		end
	end
end

-- write the file, only when a remembered packet changed
IncomingPacket.save_changed = function()
	if IncomingPacket.changed and player then
		IncomingPacket.changed = false
		player_checklist:save()
	end
end

-- a packet that fails is skipped, with a chat line only in debug
local receive_safely = function(packets_by_id, name, read_data)
	local ok, err = pcall(function()
		local data = read_data()
		local id = data:byte(1) + (data:byte(2) % 2) * 256
		local packet = packets_by_id[id]
		if not packet then
			error(('no handler for packet 0x%03X'):format(id))
		end
		packet:receive(data)
	end)
	if not ok and addon_settings.debug then
		util.addon_log(name .. ' skipped: ' .. tostring(err))
	end
end

-- send every saved packet through its handler again, so nothing waits for a zone change
IncomingPacket.replay = function(packets_by_id)
	local keys = {}
	for key in pairs(player_checklist.packets) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		receive_safely(packets_by_id, 'Saved packet ' .. key, function()
			return player_checklist.packets[key]:parse_hex()
		end)
	end
end

-- read the last packet Windower kept, for the packets that allow it. Only right on addon load,
-- after a login it could still be the previous character's packet
IncomingPacket.load_last = function(packets_by_id)
	for id, packet in pairs(packets_by_id) do
		if packet.last_incoming then
			local data = windower.packets.last_incoming(id)
			if data then
				receive_safely(packets_by_id, ('Last packet 0x%03X'):format(id), function()
					return data
				end)
			end
		end
	end
end

return IncomingPacket
