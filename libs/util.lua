---print a line in the chat log with the [Checklist] prefix
---@param str string the line to print
addon_log = function(str)
	windower.add_to_chat(161, '[Checklist] ' .. str)
end

---check one bit of packet data
---@param data string raw bytes
---@param position integer bit number, 0 is the lowest bit of the first byte
---@return boolean is_set true when the bit is 1
has_bit = function(data, position)
	return data:unpack('q', math.floor(position / 8) + 1, position % 8 + 1)
end

---cut data into values of 2 bits each, 4 for every byte, lowest bits first
---@param data string raw bytes
---@return integer[] values each from 0 to 3
twobits_to_table = function(data)
	return {data:unpack(('b2'):rep(#data * 4))}
end

---cut data into values of 4 bits each, 2 for every byte, lowest bits first
---@param data string raw bytes
---@return integer[] values each from 0 to 15
fourbits_to_table = function(data)
	return {data:unpack(('b4'):rep(#data * 2))}
end

---replace every space with an underscore, to turn a name into a key
---@param str string the name
---@return string key
cleanspaces = function(str)
	return (str:gsub(" ", "_"))
end

---remove the \cs(r,g,b) and \cr color codes
---@param text string text with color codes
---@return string text
strip_cs = function(text)
	return (text:gsub('\\cs%(%d+,%d+,%d+%)', ''):gsub('\\cr', ''))
end

---one line of a checklist
---@class Row
---@field text string
---@field completed boolean
---@field note string
---@field note_first boolean
---@field header boolean set by TabLog.add_header on header rows

---make a Row
---@param text string the line shown in the menu
---@param completed boolean? true when the item is done, anything else is not done
---@param note string? shown in [ ] after the text
---@param note_first boolean? true to show the note before the text instead
---@return Row
list_item = function(text, completed, note, note_first)
	return {
		text = text,
		completed = completed == true,
		note = note,
		note_first = note_first,
	}
end

---add up every saved <key>_completed and <key>_total, without the MMM maze count
---@return integer completed
---@return integer total
totalpoints = function()
	local completed, total = 0, 0
	for key, value in pairs(player_checklist) do
		if (key:sub(-10) == "_completed" and type(value) == "number") then
			completed = completed + value
		elseif (key:sub(-6) == "_total" and type(value) == "number") then
			total = total + value
		end
	end
	completed = completed - player_checklist.mmm_mazecount_completed
	total = total - player_checklist.mmm_mazecount_total
	return completed, total
end

---join the rows into one text, one line for each row, without color codes
---@param items table an L{} list of Row
---@param showcompleted boolean false to leave out the completed rows
---@return string text
items_to_text = function(items, showcompleted)
	local result = ''
	for _, item in ipairs(items) do
		if showcompleted or not item.completed then
			result = result .. strip_cs(item.text) .. '\n'
		end
	end
	return result
end

---print the rows that are not completed in the chat log
---@param tbl table an L{} list of Row, the items of a TabLog
log_tablog = function(tbl)
	for _, item in ipairs(tbl) do
		if not item.completed then
			windower.add_to_chat(160, strip_cs(item.text))
		end
	end
end
