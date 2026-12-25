local timeline = require('libs/timeline')

---One checklist category (a subtab): its name, counts and rows.
---Create with TabLog.new(), then on every update:
---  log:start(), log:add(...) for each row, log:save_counts() if the counts belong in the player's xml,
---  log:announce_changes() if rows that became completed, or stopped being completed, get a chat line and a timeline entry
---@class TabLog
---@field key string
---@field name string
---@field completed integer count of completed rows, or of levels / points
---@field total integer
---@field items table an L{} list of Row
---@field previous_items table the rows before start(), nil after announce_changes()
---@field header table the section add_header() opened: its Row, text and counts
local TabLog = {}
TabLog.__index = TabLog

---tostring(log) gives 'Name (completed/total)'
---@param self TabLog
---@return string
TabLog.__tostring = function(self)
	return self.name .. (' (%d/%d)'):format(self.completed, self.total)
end

---make the TabLog of one category
---@param key string tab_logs key, save_counts() saves under it
---@param name string shown on the subtab and in the header of the list
---@param total integer shown until the first update
---@return TabLog
TabLog.new = function(key, name, total)
	local self = setmetatable({}, TabLog)
	self.key = key
	self.name = name
	self.completed = 0
	self.total = total or 0
	self.items = L{}
	return self
end

---empty the rows and counts before rebuilding the list, the old rows are kept for announce_changes()
---@param self TabLog
TabLog.start = function(self)
	self.previous_items = self.items
	self.completed = 0
	self.total = 0
	self.items = L{}
	self.header = nil
end

---add a row and count it: total + 1, and completed + 1 when completed
---@param self TabLog
---@param text string the line shown in the menu
---@param completed boolean true when the item is done
---@param note string? shown in [ ] after the text
---@param note_first boolean? true to show the note before the text instead
TabLog.add = function(self, text, completed, note, note_first)
	self.total = self.total + 1
	if completed then
		self.completed = self.completed + 1
	end
	self:add_row(text, completed, note, note_first)
end

---add a row without counting it (lists that count levels or points instead of rows)
---rows after add_header() are counted in that header
---@param self TabLog
---@param text string the line shown in the menu
---@param completed boolean? true when the item is done
---@param note string? shown in [ ] after the text
---@param note_first boolean? true to show the note before the text instead
TabLog.add_row = function(self, text, completed, note, note_first)
	self.items:append(list_item(text, completed, note, note_first))
	local header = self.header
	if header then
		header.total = header.total + 1
		if completed then
			header.completed = header.completed + 1
		end
		header.item.text = ('==== %s (%d/%d) ===='):format(header.text, header.completed, header.total)
		header.item.completed = header.completed == header.total
	end
end

---add a section header row, it shows (completed/total) of the rows after it and is completed when they all are
---the header itself is not counted in the category
---@param self TabLog
---@param text string the section name
TabLog.add_header = function(self, text)
	local item = list_item('==== ' .. text .. ' ====', false)
	item.header = true
	self.items:append(item)
	self.header = {item = item, text = text, completed = 0, total = 0}
end

---add a row for a level or points list: completed + points, total + max, and the row is completed when points == max
---@param self TabLog
---@param text string the line shown in the menu
---@param points integer the level or points reached
---@param max integer the highest level or points of this row
TabLog.add_points = function(self, text, points, max)
	self:add_row(text, points == max)
	self.completed = self.completed + points
	self.total = self.total + max
end

---copy the counts to player_checklist as <key>_completed and <key>_total
---@param self TabLog
TabLog.save_counts = function(self)
	player_checklist[self.key..'_completed'] = self.completed
	player_checklist[self.key..'_total'] = self.total
end

---chat line and timeline entry for every row that is completed now and was not when the list was last built,
---and for every row that was completed and is not anymore
---nothing on the first build after (re)load or login, there are no old rows to compare with
---@param self TabLog
TabLog.announce_changes = function(self)
	local previous_items = self.previous_items
	if not previous_items or #previous_items == 0 then
		self.previous_items = nil
		return
	end
	-- rows are matched by text, counted because two rows can have the same text
	local was_completed = {}
	for _, item in ipairs(previous_items) do
		if item.completed and not item.header then
			was_completed[item.text] = (was_completed[item.text] or 0) + 1
		end
	end
	for _, item in ipairs(self.items) do
		if item.completed and not item.header then
			if (was_completed[item.text] or 0) > 0 then
				was_completed[item.text] = was_completed[item.text] - 1
			else
				timeline.new_item(self.name, item.text, 'completed')
			end
		end
	end
	-- what is left in was_completed has no completed row now
	for _, item in ipairs(previous_items) do
		if item.completed and not item.header and was_completed[item.text] > 0 then
			was_completed[item.text] = was_completed[item.text] - 1
			timeline.new_item(self.name, item.text, 'removed')
		end
	end
	self.previous_items = nil
end

return TabLog
