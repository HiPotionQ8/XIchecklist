---New items: the one place that announces them in chat and keeps the timeline
---the timeline is saved in data/<character>_timeline.txt, one line per entry, oldest first:
---  a<os.time()> Tab name: item             something added, completed or raised
---  r<os.time()> Tab name: item removed     something removed or lowered, listed in red
local timeline = {}

local path -- the character's timeline file, nil when not logged in
---every entry of the timeline, oldest first: {time = os.time(), line = 'Tab name: item', removed = true or false}
---@type table[]
local entries = {}
---file lines that are not written yet
---@type string[]
local unsaved = {}
local rows_changed = true -- true when the Timeline tab has to be rebuilt

---read the timeline file of a character, on (re)load and login
---@param character_name string the file is data/<character_name>_timeline.txt
timeline.load = function(character_name)
	path = windower.addon_path .. 'data/' .. character_name .. '_timeline.txt'
	entries, unsaved, rows_changed = {}, {}, true
	local file = io.open(path, 'r')
	if not file then
		return
	end
	for text in file:lines() do
		local kind, time, line = text:match('^([ar])(%d+) (.-)\r?$')
		if kind then
			entries[#entries + 1] = {time = tonumber(time), line = line, removed = kind == 'r'}
		end
	end
	file:close()
end

---write the entries that are not in the file yet, at its end
timeline.save = function()
	if not path or #unsaved == 0 then
		return
	end
	local file = io.open(path, 'a')
	if file then
		for _, text in ipairs(unsaved) do
			file:write(text)
		end
		file:close()
		unsaved = {}
	end
end

---write what is left and forget the character, on logout and unload
timeline.close = function()
	timeline.save()
	path = nil
	entries, unsaved, rows_changed = {}, {}, true
end

---forget every entry and empty the file
timeline.clear = function()
	entries, unsaved, rows_changed = {}, {}, true
	if path then
		local file = io.open(path, 'w')
		if file then
			file:close()
		end
	end
end

---keep a line with the current time, timeline.save() writes it to the file
---nothing is kept when no character is loaded
---@param line string the entry text, 'Tab name: item'
---@param removed boolean? true for a line about something lost, it is listed in red
timeline.add = function(line, removed)
	if not path then
		return
	end
	local now = os.time()
	entries[#entries + 1] = {time = now, line = line, removed = removed == true}
	unsaved[#unsaved + 1] = (removed and 'r' or 'a') .. now .. ' ' .. line .. '\n'
	rows_changed = true
end

---keep a line only when the timeline is on (enable_timeline)
---@param line string the entry text, 'Tab name: item'
---@param removed boolean? true for a line about something lost, it is listed in red
timeline.note = function(line, removed)
	if addon_settings.enable_timeline then
		timeline.add(line, removed)
	end
end

---a row became completed, an unlock was added, or one of them was removed: chat line and timeline entry, each with its own setting
---@param tab_name string name of the category, the line starts with it
---@param text string the row or the unlock
---@param verb 'completed'|'added'|'removed' what happened, the chat line ends with it
timeline.new_item = function(tab_name, text, verb)
	local line = tab_name .. ': ' .. text
	if addon_settings.announce_new_items then
		addon_log(line .. ' ' .. verb)
	end
	if verb == 'removed' then
		timeline.note(line .. ' removed', true)
	else
		timeline.note(line)
	end
end

---a level or count changed: chat line and timeline entry, each with its own setting
---@param tab_name string name of the category, the line starts with it
---@param text string? what changed, nil when the tab name says it all
---@param old (string|number)? the value before, nil for something seen for the first time
---@param new string|number the value now
---@param save boolean? false keeps the line out of the timeline
timeline.changed = function(tab_name, text, old, new, save)
	local line = tab_name .. ': ' .. (text and (text .. ' ') or '')
	if old == nil then
		line = line .. 'added ' .. new
	else
		line = line .. old .. ' -> ' .. new
	end
	if addon_settings.announce_new_items then
		addon_log(line)
	end
	if save ~= false then
		-- a number that went down is listed in red
		timeline.note(line, type(old) == 'number' and type(new) == 'number' and new < old)
	end
end

---true when a value went past a multiple of step or reached max, step 0 = only at max
---@param old number the value before
---@param new number the value now
---@param step number true at every multiple of it, 0 = only at max
---@param max number the highest value
---@return boolean
timeline.passed_step = function(old, new, step, max)
	if new >= max and old < max then
		return true
	end
	return step > 0 and math.floor(new / step) > math.floor(old / step)
end

---rebuild the Timeline tab when an entry was added or removed, newest first
timeline.log = function()
	if not rows_changed then
		return
	end
	rows_changed = false
	local log = tab_logs.timeline
	log:start()
	-- rows are not marked completed, so they stay visible when completed items are hidden
	for i = #entries, 1, -1 do
		local entry = entries[i]
		local date = '\\cs(255,255,255)' .. os.date('%Y-%m-%d %H:%M', entry.time) .. '\\cr '
		if entry.removed then
			log:add_row(date .. '\\cs(235,0,0)' .. entry.line)
		else
			log:add_row(date .. '\\cs(0,255,0)' .. entry.line)
		end
	end
	log.completed = #entries
	log.total = #entries
end

return timeline
