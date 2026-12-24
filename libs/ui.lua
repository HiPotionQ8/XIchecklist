local texts = require('libs/texts')
-- UI CONSTANTS
UI_SCALE				= tonumber(addon_settings.ui_scale) or 1
FONT_SIZE				= function() return 12 * UI_SCALE end
local SUBTAB_FONT_SIZE	= function() return 0.8 * FONT_SIZE() end
local LINE_HEIGHT		= function() return 16 * UI_SCALE end
PADDING					= function() return 8 * UI_SCALE end
local SUBTAB_PADDING	= function() return 0.8 * PADDING() end
local CHAR_WIDTH		= function() return FONT_SIZE() / 2 end
local VISIBLE_ROWS		= 15
-- UI COLORS
local UI_BG					= {red = 12, green = 12,  blue = 32,  alpha = 210}
local UI_TABBG				= {red = 30, green = 60,  blue = 120,  alpha = 240}
local UI_TABBG_SELECTED		= {red = 70, green = 130, blue = 200, alpha = 220}
local UI_SUBTABBG			= {red = 75, green = 75,  blue = 100,  alpha = 200}
local UI_SUBTABBG_SELECTED	= {red = 70, green = 130, blue = 200, alpha = 220}
local UI_SUBTABBG_COMPLETED	= {red = 35, green = 110,  blue = 35,  alpha = 220}
-- UI WINDOW STATE
active_tab				= 1
local active_subtab		= 0
local scroll			= 0
local selected			= 1
local maintabs_height	= 0
local subtabs_height	= 0
subtabs_drawn 			= false
-- UI TYPES
---@alias TextPrimitive table text box, made with texts.new in libs/texts.lua

---@class Color background color of a text box
---@field red number
---@field green number
---@field blue number
---@field alpha number

---@class Subtab
---@field button TextPrimitive
---@field tab string tab_logs key

---@class Tab one entry of tabs
---@field name string
---@field items table the rows listed when the tab is open, an L{} list of Row
---@field button TextPrimitive
---@field tabs string[]? tab_logs keys, one subtab for each
---@field subtabs Subtab[]?

-- UI DATA
---@type Tab[]
tabs = {
	{
		name = 'Main',
		items = L{},
		button = {},
	},
	{
		name = 'Story',
		items = L{},
		button = {},
		tabs = {'sandoriamissions', 'bastokmissions', 'windurstmissions', 'zilartmissions', 'copmissions', 'assaults', 'ahturhganmissions', 'campaign', 'wotgmissions', 'acpmissions', 'mkdmissions', 'asamissions', 'soamissions', 'rovmissions', 'tvrmissions', 'sandoria', 'bastok', 'windurst', 'jeuno', 'ahturhgan', 'crystalwar', 'outlands', 'other', 'abysseaquests', 'adoulin', 'coalition'},
	},
	{
		name = 'Other Content',
		items = L{},
		button = {},
		tabs = {'wingskill', 'fishes', 'ergonlocus', 'jobpoints', 'masterlevels', 'combatskills', 'celestite', 'alter_ego_points'},
	},
	{
		name = 'Key Items',
		items = L{},
		button = {},
		tabs = {'Permanent_Key_Items', 'Magical_Maps', 'Mounts', 'Active_Effects', 'Abyssea', 'Voidwatch', 'Mog_Garden', 'Claim_Slips', 'atmacite'},
	},
	{
		name = 'Magic',
		items = L{},
		button = {},
		tabs = {'WhiteMagic', 'BlackMagic', 'SummonerPact', 'Ninjutsu', 'BardSong', 'BlueMagic', 'Geomancy', 'Trust', 'CorsairRoll', 'pupattachments'}
	},
	{
		name = 'Warps',
		items = L{},
		button = {},
		tabs = {'homepoints', 'survivalguides', 'waypoints', 'telepoints', 'cavernousmaws', 'lycopodium', 'eschanportals', 'outposts', 'protowaypoints', 'zones', 'abysseaconflux',
		'unknownwarps',
		},
	},
	{
		name = 'Monstrosity',
		items = L{},
		button = {},
		tabs = {'monsterlevels', 'monstervariants', 'racejobinstincts', 'monsterinstincts'},
	},
	{
		name = 'Titles',
		items = L{},
		button = {},
		tabs = {'titles', 'titles_by_content', 'titles_by_content_detailed'},
	},
	{
		name = 'RoE',
		items = L{},
		button = {},
		tabs = {'roe'},
	},
	{
		name = 'Battle Content',
		items = L{},
		button = {},
		tabs = {'mmm_mazecount', 'mmmvouchers','mmmrunes','meebleburrows','sheola','sheolb','sheolc','sheolgaol','vorseals', 'emporox'},
	},
	{
		name = 'Check-ins',
		items = L{},
		button = {},
		tabs = {'checkins', 'timeline'},
	},
}

-- UI BUTTON HELPERS
---a clickable text box (tab, subtab or Show Completed) with the given background color
---@param color Color
---@return TextPrimitive
local new_button = function(color)
	return texts.new('', {
		pos = {x = 0, y = 0},
		text = {font = 'Arial', size = FONT_SIZE(), red = 255, green = 255, blue = 255},
		bg = {red = color.red, green = color.green, blue = color.blue, alpha = color.alpha},
		padding = PADDING(),
		flags = {draggable = false},
	})
end

---set the background color and alpha of a text box
---@param button TextPrimitive
---@param color Color
local set_bg = function(button, color)
	button:bg_color(color.red, color.green, color.blue)
	button:bg_alpha(color.alpha)
end

---keep the Show Completed button in the bottom right corner of the menu
local place_showcompleted = function()
	local menu_width, menu_height = ui.menu:extents()
	local button_width, button_height = ui.showcompleted:extents()
	ui.showcompleted:pos(addon_settings.pos.x + menu_width - button_width, addon_settings.pos.y + menu_height - button_height)
end

-- UI TEXT OBJECT
ui = {}
ui.menu = texts.new('', {
	pos = { x = addon_settings.pos.x, y = addon_settings.pos.y },
	text = {
		font = 'Arial',
		size = FONT_SIZE(),
		red = 255, green = 255, blue = 255,
	},
	bg = {
		red = UI_BG.red, green = UI_BG.green, blue = UI_BG.blue,
		alpha = UI_BG.alpha,
	},
	padding = PADDING(),
})

ui.showcompleted = new_button(UI_SUBTABBG)
ui.showcompleted:text('Show Completed')
ui.showcompleted:register_event('left_click', function()
	addon_settings.showcompleted = not addon_settings.showcompleted
	addon_log('showcompleted: '..tostring(addon_settings.showcompleted))
	addon_settings:save()
	xichecklist_updatemenulogs()
	set_bg(ui.showcompleted, addon_settings.showcompleted and UI_SUBTABBG_SELECTED or UI_SUBTABBG)
end)
ui.showcompleted:hide()

---make the subtab buttons of one tab, a click lists only that subtab
---@param activetab integer index of the tab in tabs
---@param subtabslist string[] tab_logs keys, one subtab for each
local initiate_subtabs = function(activetab, subtabslist)
	tabs[activetab].subtabs = {}
	for i, tab in ipairs(subtabslist) do
		local subtab = {}
		tabs[activetab].subtabs[i] = subtab
		subtab.button = new_button(UI_SUBTABBG)
		subtab.button:text(defaulttab_logs[tab].name)
		subtab.tab = tab
		subtab.button:register_event('left_click', function()
			active_subtab = i
			build_tab_items()
			selected = 1
			scroll = 0
			draw()
		end)
	end
end

---make the tab buttons and their subtabs, a click opens the tab with all its subtabs listed
local initiate_tabs = function()
	for i, tab in ipairs(tabs) do
		tab.button = new_button(UI_TABBG)
		tab.button:text(tab.name)
		tab.button:register_event('left_click', function()
			active_tab = i
			active_subtab = 0
			build_tab_items()
			selected = 1
			scroll = 0
			subtabs_drawn = false
			draw()
		end)
		if tab.tabs then
			initiate_subtabs(i, tab.tabs)
		end
	end
end

---place and color the tab buttons in a row above the menu, their total width becomes ui.width
local draw_tabs = function()
	local total_xextent = 0
	local xextent, yextent = 0, 0
	for i, tab in ipairs(tabs) do
		tab.button:pos(ui.menu:pos_x()+total_xextent, ui.menu:pos_y())
		tab.button:visible(ui.menu:visible())
		tab.button:size(FONT_SIZE())
		tab.button:pad(PADDING())
		set_bg(tab.button, active_tab == i and UI_TABBG_SELECTED or UI_TABBG)
		xextent, yextent = tab.button:extents()
		total_xextent = total_xextent + xextent
	end
	ui.width = total_xextent
	maintabs_height = yextent
end

---hide the subtab buttons of every tab and the Show Completed button
local hide_subtabs = function()
	for _, tab in ipairs(tabs) do
		if tab.subtabs then
			for _, subtab in pairs(tab.subtabs) do
				subtab.button:hide()
			end
		end
	end
	ui.showcompleted:hide()
	subtabs_height = 0
end

---place, label and color the subtab buttons of the active tab, only while subtabs_drawn is false
local draw_subtabs = function()
	if subtabs_drawn then return end
	local total_xextent, total_yextent = 0, maintabs_height + PADDING()
	local xextent, yextent = 0, 0
	local lines = 0
	hide_subtabs()
	if tabs[active_tab].subtabs then
		lines = 1
		for i, subtab in pairs(tabs[active_tab].subtabs) do
			subtab.button:pos(ui.menu:pos_x()+total_xextent, ui.menu:pos_y()+total_yextent)
			local log = tab_logs[subtab.tab]
			subtab.button:text(tostring(log))
			subtab.button:visible(ui.menu:visible())
			subtab.button:size(SUBTAB_FONT_SIZE())
			subtab.button:pad(SUBTAB_PADDING())
			xextent, yextent = subtab.button:extents()
			total_xextent = total_xextent + xextent + 7
			if active_subtab == i then
				set_bg(subtab.button, UI_SUBTABBG_SELECTED)
			elseif log.total > 0 and log.completed >= log.total then
				set_bg(subtab.button, UI_SUBTABBG_COMPLETED)
			else
				set_bg(subtab.button, UI_SUBTABBG)
			end
			if total_xextent > ui.width then
				total_xextent = xextent + 7
				lines = lines + 1
				total_yextent = total_yextent + yextent + 3
				subtab.button:pos(ui.menu:pos_x(), ui.menu:pos_y()+total_yextent)
			end
		end
	end
	subtabs_height = (lines > 0 ) and total_yextent or 0
	place_showcompleted()
	ui.showcompleted:visible(ui.menu:visible())
end

---the text of a row with its colors: green when completed, yellow when not, the note in white brackets
---@param item Row
---@return string
local format_item = function(item)
	local text = item.text
	local menucolor = item.completed and '(0,255,0)' or '(255,255,0)'
	if item.note ~= nil then
		local note = '\\cs(255,255,255)[' .. item.note .. ']\\cr\\cs'..menucolor
		if item.note_first then
			text = note..' '..text
		else
			text = text..' '..note
		end
	end
	text = '\\cs'..menucolor..text..'\\cr'
	
	return text
end

---add a help line in red to a tab, unless it is done
---@param tabindex integer index of the tab in tabs
---@param text string
---@param condition boolean true when the help line is done
local append_addonhelp = function(tabindex, text, condition)
	if not condition then
		tabs[tabindex].items:append(list_item('\\cs(235,0,0)'..text..'\\cr'))
	end
end

---add a line to the Main tab
---@param text string a tab_logs key (its saved count and help lines are added), or a format string
---@param ... number values for the format string, the line is green when the first is >= the second
append_maintab = function(text, ...)
	if type(tab_logs[text]) == 'table' then
		local completed, total = player_checklist[text..'_completed'], player_checklist[text..'_total']
		local menulinecolor = (completed >= total) and '(0,255,0)' or '(255,255,0)'
		tabs[1].items:append(list_item('\\cs'..menulinecolor..'-'..defaulttab_logs[text].name .. ' %d/%d':format(completed, total)..'\\cr'))
		for _, help in ipairs(addonhelptext[text] or {}) do
			append_addonhelp(1, help.text, help:is_done())
		end
	else
		local args = {...}
		local menulinecolor = (args[2] and args[1] >= args[2]) and '(0,255,0)' or '(255,255,0)'
		tabs[1].items:append(list_item('\\cs'..menulinecolor..'-'..text:format(...)..'\\cr'))
	end
end

---add a ==== header ==== line to a tab, and "You must zone to update." under it when the total is 0
---@param tabindex integer index of the tab in tabs
---@param text string format string
---@param ... number completed and total for the format string, the header is green when completed >= total
append_header = function(tabindex, text, ...)
	local args = {...}
	local menulinecolor = (args[1] and args[1] >= (args[2] or 0)) and '(0,255,0)' or '(255,255,255)'
	text = '==== '..text..' ===='
	tabs[tabindex].items:append(list_item('\\cs'..menulinecolor..text:format(...)..'\\cr'))
	if args[2] == 0 then
		tabs[tabindex].items:append(list_item('\\cs(235,0,0)You must zone to update.\\cr'))
	end
end

---add one category to a tab: its header, its help lines and its rows
---@param tabindex integer index of the tab in tabs
---@param tab string tab_logs key
local append_category = function(tabindex, tab)
	local log = tab_logs[tab]
	append_header(tabindex, log.name..' (%d/%d)', log.completed, log.total)
	for _, help in ipairs(addonhelptext[tab] or {}) do
		append_addonhelp(tabindex, help.text, help:is_done())
	end
	tabs[tabindex].items:extend(log.items)
end

---rebuild the rows of the active tab from tab_logs, so the open tab follows every update
---the Main tab has no subtabs, update_maintab() builds it
build_tab_items = function()
	local tab = tabs[active_tab]
	if not tab.tabs then return end
	tab.items = L{}
	if active_subtab > 0 then
		append_category(active_tab, tab.tabs[active_subtab])
	else
		for _, key in ipairs(tab.tabs) do
			append_category(active_tab, key)
		end
	end
	-- the counts on the subtab buttons may have changed
	subtabs_drawn = false
end

-- UI HELPERS
---keep the selected row inside the visible rows, and the scroll inside the list
---@param count integer number of rows in the list
local clamp_scroll = function(count)
	if selected < scroll + 1 then
		scroll = selected - 1
	elseif selected > scroll + VISIBLE_ROWS then
		scroll = selected - VISIBLE_ROWS
	end
	scroll = math.max(0, math.min(scroll, count - VISIBLE_ROWS))
end

---the rows of the active tab, without the completed ones when Show Completed is off
---@return table rows an L{} list of Row
local visible_items = function()
	local items = tabs[active_tab].items
	if not addon_settings.showcompleted then
		items = items:filter(function(item)
			return not item.completed
		end)
	end
	return items
end

---build the menu text from the visible rows of the active tab, and place the Show Completed button
draw = function()
	local text = ''
	if ui.width then
		text = text .. '\n'.. '─':rep((PADDING()/CHAR_WIDTH())+(ui.width/(2*CHAR_WIDTH()))) .. '\n'
	else
		text = text .. '\n────────────────────────────────────────────────────────────────\n'
	end
	if subtabs_height > 0 then
		text = text .. ('\n'):rep(subtabs_height / LINE_HEIGHT() - 1)
	end
	-- List
	local items = visible_items()
	local count = items:length()
	if count == 0 then
		items = {list_item('\\cs(128,128,128)Change zones to update Quests / Campaigns / Warps / Monstrosity \\cr \n \\cs(128,128,128)Check the README or "//xic help" to register NPC-related data \\cr')}
		count = 1
	end
	clamp_scroll(count)
	for i = 1, VISIBLE_ROWS do
		local idx = i + scroll
		if items[idx] then
			text = text .. (idx == selected and '\\cs(255,0,0)> ' or '  ') .. format_item(items[idx]) .. '\\cr\n'
		end
	end
	ui.menu:text(text)
	ui.menu:pos(addon_settings.pos.x, addon_settings.pos.y)
	place_showcompleted()
end

initiate_tabs()

-------------------------------------------------
windower.register_event('prerender', function()
	draw_tabs()
	draw_subtabs()
	draw()
	if not subtabs_drawn then
		coroutine.sleep(0.1)
		subtabs_drawn = true
	end
end)

ui.menu:register_event('drag', function()
	subtabs_drawn = false
	draw_tabs()
	draw_subtabs()
end)

windower.register_event('mouse', function(type, x, y, delta, blocked)
	if not ui.menu:visible() then return end
	local px, py = ui.menu:pos()
	-- save new UI pos if changed
	if (px ~= addon_settings.pos.x) or (py ~= addon_settings.pos.y) then
		addon_settings.pos.x = px
		addon_settings.pos.y = py
		addon_settings:save()
	end
	-- mouse scroll up down
	if delta and delta ~= 0 then
		if ui.menu:hover(x, y) then
			local count = math.max(1, visible_items():length())
			if delta > 0 then
				selected = math.max(1, selected - 1)
				clamp_scroll(count)
			else
				selected = math.min(count, selected - delta)
				clamp_scroll(count)
			end
			draw()
			return true
		end
	end
end)