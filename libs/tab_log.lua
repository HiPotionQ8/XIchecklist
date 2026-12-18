-- One checklist category (a subtab): its name, counts and rows.
-- Create with TabLog.new(), then on every update:
--   log:start(), log:add(...) for each row, log:save_counts() if the counts belong in the player's xml

local util = require('libs/util')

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

-- empty the rows and counts before rebuilding the list
TabLog.start = function(self)
	self.completed = 0
	self.total = 0
	self.items = {}
	self.header = nil
end

-- add a row and count it: total + 1, and completed + 1 when completed
TabLog.add = function(self, text, completed, obtainmethod, item_category)
	self.total = self.total + 1
	if completed then
		self.completed = self.completed + 1
	end
	self:add_row(text, completed, obtainmethod, item_category)
end

-- add a row without counting it (lists that count levels or points instead of rows)
-- rows after add_header() are counted in that header
TabLog.add_row = function(self, text, completed, obtainmethod, item_category)
	table.insert(self.items, util.list_item(item_category, text, completed, obtainmethod))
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
	local item = util.list_item(nil, '==== ' .. text .. ' ====', false)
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

return TabLog
