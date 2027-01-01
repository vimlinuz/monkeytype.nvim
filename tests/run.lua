local e = require("monkeytype.test")
local t = e.new({ mode = "custom", text = "cat dog z" })
for _, c in ipairs({ "c", "x", " ", "d", "o", "g", "x", " ", "z" }) do
	e.key(t, c, 1)
end
local r = e.stats(t, 13)
assert(r.errors == 1 and r.extra == 1 and r.missing == 1 and r.raw == 9 and r.wpm == 5 and r.accuracy == 66)
local ratio = e.new({ mode = "custom", text = "abcde" })
for _, c in ipairs({ "x", "x", "x", "x", "e" }) do
	e.key(ratio, c, 1)
end
assert(e.stats(ratio, 2).accuracy == 20)
local short = e.new({ mode = "custom", text = "a b" })
for _, c in ipairs({ "x", " ", "z", " " }) do
	e.key(short, c, 1)
end
assert(e.stats(short, 1).wpm == 0 and e.stats(short, 1).raw == 48)
local edit = e.new({ mode = "custom", text = "café dog end" })
e.key(edit, "delete_word", 0)
assert(not edit.start and edit.hits == 0)
for _, c in ipairs({ "c", "a", "f", "é", " ", "d", "x", " " }) do
	e.key(edit, c, 1)
end
e.key(edit, "delete_word", 2)
local corrected = e.stats(edit, 3)
assert(edit.index == 2 and corrected.missing == 0 and corrected.errors == 0 and corrected.wpm == 30)
assert(edit.start == 1 and edit.hits == 8 and edit.mistakes == 2 and corrected.accuracy == 75)
e.key(edit, "delete_word", 3)
assert(edit.index == 1 and #edit.input[1] == 0)
e.key(edit, "a", 4)
e.key(edit, "!", 4)
e.key(edit, "delete_word", 4)
assert(table.concat(edit.input[1]) == "a")
local original_ctrl_w = vim.fn.maparg("<C-w>", "n")
local home = vim.api.nvim_get_current_buf()
local function keys(str)
	vim.api.nvim_feedkeys(vim.keycode(str), "xt", false)
end
local function has(text)
	return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), " "):find(text, 1, true) ~= nil
end
local plugin = require("monkeytype")
vim.cmd.Monkeytype()
local initial = vim.api.nvim_win_get_config(0)
assert(initial.width == vim.o.columns and initial.height == vim.o.lines - vim.o.cmdheight and initial.border == "none")
keys("<Esc>")
local intercepted = false
vim.keymap.set("n", "<C-w>a", function()
	intercepted = true
end)
plugin.setup({ mode = "custom", text = "a b", history = false })
vim.cmd.Monkeytype()
keys("z<C-w>a b")
assert(not intercepted and has("FINISH"))
keys("<CR>")
keys("<C-w>x y<C-w><C-w>a b")
assert(has("FINISH"))
keys("<C-w>")
assert(has("FINISH"))
keys("<CR>")
keys("x <BS><BS>a b")
assert(has("FINISH"))
keys("<CR>")
assert(has("a b"))
keys("<Right>hello world<CR>")
assert(has("FINISH   /   zen"))
keys("<Tab><Right><Up><F5><F6>")
assert(has("60s"))
vim.o.columns = 58
vim.api.nvim_exec_autocmds("VimResized", {})
assert(vim.api.nvim_win_get_width(0) == 58)
keys("<Esc>")
assert(home == vim.api.nvim_get_current_buf())
keys("<C-w>a")
assert(intercepted)
vim.keymap.del("n", "<C-w>a")
assert(vim.fn.maparg("<C-w>", "n") == original_ctrl_w)
plugin.setup({ time = 1, theme = "paper", history = false })
plugin.open()
keys("<C-w>")
vim.wait(1050)
assert(not has("FINISH"))
keys("x<C-w>")
assert(vim.wait(1800, function()
	return has("FINISH")
end))
keys("<Esc>")

local api = vim.api
local function resize(w, h)
	vim.o.columns, vim.o.lines = w, h
	api.nvim_exec_autocmds("VimResized", {})
end
local function fits()
	for _, line in ipairs(api.nvim_buf_get_lines(0, 0, -1, false)) do
		assert(vim.fn.strdisplaywidth(line) <= api.nvim_win_get_width(0), line)
	end
end
local timers = {}
local new_timer = vim.uv.new_timer
vim.uv.new_timer = function(...)
	local handle = new_timer(...)
	table.insert(timers, handle)
	return handle
end
plugin.setup({ mode = "custom", fullscreen = false, text = string.rep("a", 35) .. " end", history = false })
plugin.open()
vim.uv.new_timer = new_timer
resize(40, 15)
fits()
keys(string.rep("a", 31))
assert(has("WPM") and has("100% ACC"))
fits()
assert(api.nvim_win_get_cursor(0)[2] == 4)
keys("<BS><BS>")
assert(api.nvim_win_get_cursor(0)[2] == 32)
resize(30, 12)
assert(has("Resize"))
resize(40, 15)
keys("aaaaaa en")
assert(timers[1]:is_active())
keys("d")
assert(has("FINISH") and has("100% ACC"))
fits()
keys("<CR>aa<Esc>")
vim.wait(120)
assert(#timers == 2 and timers[1]:is_closing() and timers[2]:is_closing())
assert(home == api.nvim_get_current_buf())
assert(vim.fn.maparg("<C-w>", "n") == original_ctrl_w)
plugin.setup({ mode = "zen", smooth = false, history = false })
plugin.open()
keys("fast typing<BS>g")
for _, mark in ipairs(api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
	assert(not (mark[4].hl_group or ""):find("Fade"))
end
vim.cmd.close()
vim.wait(120)
assert(home == api.nvim_get_current_buf())
assert(vim.fn.maparg("<C-w>", "n") == original_ctrl_w)
local series = {}
local charts = require("monkeytype.charts")
for i = 1, 120 do
	charts.record(series, { seconds = i / 10, wpm = i, accuracy = 100 - i % 10 })
end
assert(#series == 25)
local rows = {}
charts.draw(series, 36, 1, 1, function(_, parts)
	table.insert(rows, parts[1][1])
end, { wpm = true, accuracy = true })
assert(rows[1] == "120 WPM" and rows[3] == "100% ACC")
assert(vim.fn.strchars(rows[2]) == 15 and rows[2]:sub(-3) == "█")

assert(not pcall(plugin.setup, { graphs = { live = "false" } }))
local function verify(screen, wpm, accuracy)
	fits()
	local speed, acc = false, false
	for _, line in ipairs(api.nvim_buf_get_lines(0, 0, -1, false)) do
		if line:find("0–", 1, true) then
			speed = speed or line:find(" WPM", 1, true) ~= nil
			acc = acc or line:find("% ACC", 1, true) ~= nil
			if wpm ~= accuracy then
				assert(vim.fn.strdisplaywidth(line) == api.nvim_win_get_width(0) - 1)
			end
		end
	end
	assert(speed == (screen and wpm) and acc == (screen and accuracy))
end
for _, size in ipairs({ { 40, 15 }, { 96, 30 } }) do
	resize(unpack(size))
	for mask = 0, 15 do
		local graphs = {}
		for i, key in ipairs({ "live", "results", "wpm", "accuracy" }) do
			if bit.band(mask, 2 ^ (i - 1)) ~= 0 then
				graphs[key] = false
			end
		end
		local wpm, accuracy = graphs.wpm ~= false, graphs.accuracy ~= false
		plugin.setup({ mode = "zen", history = false, graphs = graphs })
		plugin.open()
		keys("test")
		verify(graphs.live ~= false, wpm, accuracy)
		keys("<CR>")
		verify(graphs.results ~= false, wpm, accuracy)
		assert(has("48 WPM") and has("100% ACC") and has("FINISH"))
		keys("<Esc>")
	end
end
assert(not pcall(plugin.setup, { fullscreen = "yes" }))
local layout = vim.fn.winlayout()
local status, cmd = vim.o.laststatus, vim.o.cmdheight
for _, full in ipairs({ true, false }) do
	resize(160, 44)
	plugin.setup({ mode = "custom", text = "cat dog", history = false, fullscreen = full })
	plugin.open()
	local cfg = api.nvim_win_get_config(0)
	assert(cfg.width == (full and 160 or 88) and cfg.height == (full and 44 - cmd or 21))
	if full then
		assert(cfg.row == 0 and cfg.col == 0 and cfg.border == "none" and api.nvim_win_get_cursor(0)[2] == 33)
	else
		assert(cfg.border == "rounded" or type(cfg.border) == "table" and #cfg.border == 8)
	end
	keys("bad <C-w>cat ")
	resize(48, 18)
	assert(api.nvim_win_get_width(0) == (full and 48 or 44))
	fits()
	keys("dog")
	assert(has("FINISH"))
	keys("<Esc>")
	assert(vim.deep_equal(layout, vim.fn.winlayout()) and status == vim.o.laststatus and cmd == vim.o.cmdheight)
end
dofile("tests/practice.lua")
print("Tests passed")
