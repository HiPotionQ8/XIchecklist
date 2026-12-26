---One incoming packet id: the function that handles it and what it keeps between packets
---Create with IncomingPacket.new({handle = function(self, data) ... end}), the 'incoming chunk' event calls packet:receive(data)
---Packets the game only sends on zone-in are kept with self:remember(key, data) and sent again on load with IncomingPacket.replay()
---@class IncomingPacket
---@field handle fun(self: IncomingPacket, data: string) does the work for one packet
---@field last_incoming boolean true when the last packet Windower kept may be read on addon load
---@field state table data kept between packets, like the parts of a packet that comes in several pieces
local IncomingPacket = {}
IncomingPacket.__index = IncomingPacket

---seconds from the first changed packet to the file write, so packets that arrive together are written once
local SAVE_DELAY = 10

---true when a remembered packet is different from the saved one, the only reason to write the file
IncomingPacket.changed = false

---make the IncomingPacket of one packet id
---@param def {handle: function, last_incoming: boolean} the handle function, and last_incoming = true for a packet that allows it
---@return IncomingPacket
IncomingPacket.new = function(def)
	local self = setmetatable({}, IncomingPacket)
	self.handle = def.handle
	self.last_incoming = def.last_incoming
	self.state = {}
	return self
end

---give one packet to its handle function
---@param self IncomingPacket
---@param data string the whole packet
IncomingPacket.receive = function(self, data)
	self:handle(data)
end

---forget what earlier packets left, on logout and on (re)load
---@param self IncomingPacket
IncomingPacket.reset = function(self)
	self.state = {}
end

---keep the whole packet as hex text in player_checklist.packets, to send it again on the next load
---@param self IncomingPacket
---@param key string unique name for the packet and its type or order, lowercase like the XML tags
---@param data string the whole packet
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

---save player_checklist to the character's xml, only when a remembered packet changed
---runs SAVE_DELAY seconds after the first change, and on unload
IncomingPacket.save_changed = function()
	if IncomingPacket.changed and player then
		IncomingPacket.changed = false
		player_checklist:save()
	end
end

---read one packet with read_data() and give it to the IncomingPacket of its id
---a packet that fails is skipped, with a chat line only in debug
---@param packets_by_id table<integer, IncomingPacket> the IncomingPacket of every packet id
---@param name string what the chat line calls the packet
---@param read_data fun(): string returns the whole packet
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
		addon_log(name .. ' skipped: ' .. tostring(err))
	end
end

---send every saved packet through its handler again, in key order, so nothing waits for a zone change
---@param packets_by_id table<integer, IncomingPacket> the IncomingPacket of every packet id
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

---read the last packet Windower kept, for the packets that allow it. Only right on addon load,
---after a login it could still be the previous character's packet
---@param packets_by_id table<integer, IncomingPacket> the IncomingPacket of every packet id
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
