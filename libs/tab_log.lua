-- One checklist category (a subtab): its name, counts and rows.
-- Create with TabLog.new(), then on every update:
--   log:start(), log:add(...) for each row, log:save_counts() if the counts belong in the player's xml,
--   log:announce_changes() if rows that became completed, or stopped being completed, get a chat line and a timeline entry

local util = require('libs/util')
local timeline = require('libs/timeline')

local TabLog = {}
TabLog.__index = TabLog

-- tostring(log) gives 'Name (completed/total)'
TabLog.__tostring = function(self)
	return self.name .. ' (%d/%d)':format(self.completed, self.total)
end

TabLog.new = function(key, name, total)
	local self = setmetatable({}, TabLog)
	self.key = key
	self.name = name
	self.completed = 0
	self.total = total or 0
	self.items = {}
	return self
end

-- empty the rows and counts before rebuilding the list, the old rows are kept for announce_changes()
TabLog.start = function(self)
	self.previous_items = self.items
	self.completed = 0
	self.total = 0
	self.items = {}
	self.header = nil
end

-- add a row and count it: total + 1, and completed + 1 when completed
TabLog.add = function(self, text, completed, obtainmethod, obtainmethod_first)
	self.total = self.total + 1
	if completed then
		self.completed = self.completed + 1
	end
	self:add_row(text, completed, obtainmethod, obtainmethod_first)
end

-- add a row without counting it (lists that count levels or points instead of rows)
-- rows after add_header() are counted in that header
TabLog.add_row = function(self, text, completed, obtainmethod, obtainmethod_first)
	table.insert(self.items, util.list_item(text, completed, obtainmethod, obtainmethod_first))
	local header = self.header
	if header then
		header.total = header.total + 1
		if completed then
			header.completed = header.completed + 1
		end
		header.item.text = '==== %s (%d/%d) ====':format(header.text, header.completed, header.total)
		header.item.completed = header.completed == header.total
	end
end

-- add a section header row, it shows (completed/total) of the rows after it and is completed when they all are
-- the header itself is not counted in the category
TabLog.add_header = function(self, text)
	local item = util.list_item('==== ' .. text .. ' ====', false)
	item.header = true
	table.insert(self.items, item)
	self.header = {item = item, text = text, completed = 0, total = 0}
end

-- add a row for a level or points list: completed + points, total + max, and the row is completed when points == max
TabLog.add_points = function(self, text, points, max)
	self:add_row(text, points == max)
	self.completed = self.completed + points
	self.total = self.total + max
end

-- copy the counts to player_checklist as <key>_completed and <key>_total
TabLog.save_counts = function(self)
	player_checklist[self.key..'_completed'] = self.completed
	player_checklist[self.key..'_total'] = self.total
end

-- chat line and timeline entry for every row that is completed now and was not when the list was last built,
-- and for every row that was completed and is not anymore
-- nothing on the first build after (re)load or login, there are no old rows to compare with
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
