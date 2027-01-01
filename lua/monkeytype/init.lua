local api = vim.api
local engine = require("monkeytype.test")
local pools = require("monkeytype.pools")
local charts = require("monkeytype.charts")
local M = {}
local defaults = {
	adaptive = false,
	language = "lua",
	quote_length = "short",
	recent = 10,
	dictionary = "en1k",
	mode = "time",
	time = 30,
	words = 25,
	text = "Bring your own words",
	theme = "night",
	history = true,
	smooth = true,
	fullscreen = true,
	graphs = { live = true, results = true, wpm = true, accuracy = true },
}
local config = vim.deepcopy(defaults)
local modes = { "time", "words", "code", "quote", "custom", "zen" }
local themes = {
	night = { "#151b26", "#738398", "#e2edf4", "#69dfc5", "#ff8596", "#613544", "#ffc878" },
	paper = { "#faf5e9", "#807869", "#302e29", "#00796b", "#bf2843", "#ffd1cf", "#9d5800" },
}
local current
local function now()
	return vim.uv.hrtime() / 1e9
end
local path = vim.fn.stdpath("data") .. "/monkeytype.jsonl"
local function history()
	local rows = {}
	if vim.fn.filereadable(path) == 1 then
		for _, line in ipairs(vim.fn.readfile(path, "", -8)) do
			local ok, r = pcall(vim.json.decode, line)
			if ok and type(r) == "table" and r.wpm and r.date and r.accuracy and r.mode then
				table.insert(rows, 1, r)
			end
		end
	end
	return rows
end
function M.setup(opts)
	local candidate = vim.tbl_deep_extend("force", defaults, opts or {})
	assert(type(candidate.fullscreen) == "boolean", "Expected boolean fullscreen")
	assert(type(candidate.adaptive) == "boolean", "Expected boolean adaptive")
	assert(vim.tbl_contains(engine.languages, candidate.language), "Unknown code language")
	assert(vim.tbl_contains(engine.lengths, candidate.quote_length), "Unknown quote length")
	assert(
		type(candidate.recent) == "number"
			and candidate.recent % 1 == 0
			and candidate.recent >= 0
			and candidate.recent <= 100,
		"Expected recent from 0 to 100"
	)
	candidate._words, candidate._chars = nil, nil
	if candidate.word_list ~= nil then
		candidate._words, candidate._chars = pools.load(candidate.word_list)
	end
	assert(
		vim.tbl_contains(pools.names, candidate.dictionary) or (candidate.dictionary == "local" and candidate._words),
		"Unknown dictionary or missing word_list"
	)
	assert(type(candidate.graphs) == "table", "Expected a graphs table")
	for key in pairs(defaults.graphs) do
		assert(type(candidate.graphs[key]) == "boolean", "Expected boolean graphs." .. key)
	end
	assert(
		vim.tbl_contains(modes, candidate.mode)
			and candidate.text:find("%S")
			and (themes[candidate.theme] or type(candidate.theme) == "table"),
		"Invalid Monkeytype settings"
	)
	for _, key in ipairs({ "words", "time" }) do
		assert(candidate[key] >= 1 and candidate[key] <= 10000 and candidate[key] % 1 == 0)
	end
	if type(candidate.theme) == "table" then
		for i = 1, 7 do
			assert(
				type(candidate.theme[i]) == "string" and candidate.theme[i]:match("^#%x%x%x%x%x%x$"),
				"Expected seven #RRGGBB colors"
			)
		end
	end
	config = vim.deepcopy(candidate)
end
local function layout(fullscreen)
	if fullscreen then
		return {
			relative = "editor",
			style = "minimal",
			border = "none",
			row = 0,
			col = 0,
			width = vim.o.columns,
			height = math.max(1, vim.o.lines - vim.o.cmdheight),
		}
	end
	local w = math.max(1, math.min(88, vim.o.columns - 4))
	local h = math.max(1, math.min(21, vim.o.lines - 4))
	return {
		relative = "editor",
		style = "minimal",
		border = "rounded",
		width = w,
		height = h,
		row = math.max(0, math.floor((vim.o.lines - h) / 2) - 1),
		col = math.floor((vim.o.columns - w) / 2),
	}
end
local function draw(s)
	local t, o = s.test, s.opt
	local graphs = o.graphs
	local enabled = graphs.wpm or graphs.accuracy
	local width, height = api.nvim_win_get_width(s.win), api.nvim_win_get_height(s.win)
	local inset = math.max(0, math.floor((width - 100) / 2))
	width = math.min(width, 100)
	local lines, marks = {}, {}
	local mid = math.floor(height / 2) + 1
	if width < 36 or height < 11 then
		api.nvim_buf_clear_namespace(s.buf, s.ns, 0, -1)
		api.nvim_buf_set_lines(s.buf, 0, -1, false, { "Resize to 40 × 15 or Esc" })
		return
	end
	for i = 1, height do
		lines[i] = ""
	end
	local used = {}
	local function line(y, parts, left)
		if not lines[y] or (used[y] and not left) then
			return
		end
		used[y] = true
		local size = 0
		for _, p in ipairs(parts) do
			size = size + vim.fn.strdisplaywidth(p[1])
		end
		local start = inset + (left or math.max(0, math.floor((width - size) / 2)))
		local str = lines[y] .. string.rep(" ", math.max(0, start - vim.fn.strdisplaywidth(lines[y])))
		for _, p in ipairs(parts) do
			table.insert(marks, { y - 1, #str, #str + #p[1], p[2] })
			str = str .. p[1]
		end
		lines[y] = str
	end
	local function label(y, str, color)
		line(y, { { str, color or "Muted" } })
	end
	local cy, cx = height, 0
	if s.history then
		label(math.max(2, mid - 5), "RECENT RUNS", "Accent")
		if #s.history == 0 then
			label(mid, "No saved runs")
		end
		for i, r in ipairs(s.history) do
			label(mid - 4 + i, string.format("%s    %-7s   %s wpm    %s%%", r.date, r.mode, r.wpm, r.accuracy), "Text")
		end
		label(height - 1, "F4  return")
	elseif s.result then
		local r = s.result
		local show = enabled and graphs.results
		local top = show and math.max(1, mid - 7) or mid - 3
		label(top, "FINISH   /   " .. r.mode .. "   /   " .. string.format("%.1fs", r.seconds), "Accent")
		label(top + 1, r.raw .. " raw WPM    " .. r.consistency .. "% consistency", "Text")
		local h = show and math.min(5, height - top - 7) or 0
		if show then
			charts.draw(s.series, width, top + 3, h, line, graphs, true)
			if not (graphs.wpm and graphs.accuracy) then
				label(top + 2, graphs.wpm and r.accuracy .. "% ACC" or r.wpm .. " WPM", "Text")
			end
			label(top + 4 + h, string.format("0 → %.1f s   ·   0.5 s samples", r.seconds))
		else
			label(top + 3, charts.summary(r), "Accent")
		end
		label(
			top + 5 + h,
			r.errors .. " wrong    " .. r.extra .. " extra    " .. r.missing .. " missing",
			r.errors + r.extra + r.missing > 0 and "Wrong" or "Text"
		)
		label(
			height,
			s.failed and "History write failed"
				or (width < 50 or not o.history) and "Enter retry   Tab new   Esc close"
				or "Enter retry    Tab new    F4 history    Esc close"
		)
	else
		if not t.start then
			local bar = {}
			for _, m in ipairs(modes) do
				table.insert(bar, { (o.mode == m and "•" or " ") .. m .. " ", o.mode == m and "Accent" or "Muted" })
			end
			if width < 42 then
				label(math.max(1, mid - 7), "← " .. o.mode .. " →", "Accent")
			else
				line(math.max(1, mid - 7), bar)
			end
			local timed = o.mode == "time"
			if timed or o.mode == "words" then
				label(
					math.max(3, mid - 4),
					"F3  " .. o.dictionary .. (o.adaptive and "   F7 adaptive on" or "   F7 adaptive off"),
					"Accent"
				)
				line(math.max(2, mid - 5), {
					{ tostring(o[o.mode]) .. (timed and "s" or o.words == 1 and " word" or " words"), "Text" },
					{ "  punctuation", o.punctuation and "Accent" or "Muted" },
					{ "  123", o.numbers and "Accent" or "Muted" },
				})
			elseif o.mode == "code" then
				label(math.max(2, mid - 5), "↑ ↓ language   " .. o.language, "Text")
			elseif o.mode == "quote" then
				label(math.max(2, mid - 5), "↑ ↓ length   " .. o.quote_length, "Text")
			elseif o.mode == "custom" and not t.start then
				label(math.max(2, mid - 5), "F2  edit text")
			end
		end
		local timed = o.mode == "time"
		local elapsed = t.start and now() - t.start or 0
		local progress = timed and math.ceil(math.max(0, o.time - elapsed)) .. "s"
			or o.mode == "zen" and math.floor(elapsed) .. "s"
			or t.index .. " / " .. #t.words
		local expanded = t.start and not (enabled and graphs.live)
		if t.start then
			local status = mid - 3
			if expanded then
				status = mid - (height >= 15 and 5 or 3)
				label(status - 1, charts.summary(s.series[#s.series]), "Accent")
			else
				local h = math.min(3, mid - 5)
				charts.draw(s.series, width, status - h - 1, h, line, graphs)
			end
			label(status, progress .. "   ·   " .. string.format("%.1f s elapsed", elapsed), "Text")
		else
			if mid > 6 or (not timed and o.mode ~= "words") then
				label(mid - 3, progress, "Accent")
			end
		end
		local rows = { {} }
		local col, bytes = 0, 0
		local limit = math.max(2, width - 6)
		local function newline()
			table.insert(rows, {})
			col, bytes = 0, 0
		end
		local function push(c, color)
			local n = vim.fn.strdisplaywidth(c)
			if col + n > limit then
				newline()
			end
			table.insert(rows[#rows], { c, color })
			col = col + n
			bytes = bytes + #c
		end
		local zen = o.mode == "zen"
		local caret
		for i = math.max(1, t.index - 80), math.min(zen and t.index or #t.words, t.index + 60) do
			local a, w = t.input[i] or {}, t.words[i] or {}
			local n = math.max(#a, #w)
			if col > 0 and col + n + 1 > limit then
				newline()
			elseif col > 0 and not (i == t.index + 1 and #t.input[t.index] >= #(t.words[t.index] or {})) then
				push(" ", "Muted")
			end
			for j = 1, n + 1 do
				local c = a[j] or w[j] or " "
				local active = i == t.index and j == #a + 1
				if active then
					if col + vim.fn.strdisplaywidth(c) > limit then
						newline()
					end
					caret = { #rows, bytes }
				end
				if j <= n or active then
					push(
						c,
						active and "Caret"
							or a[j] and ((zen or a[j] == w[j]) and "Text" or w[j] and "Wrong" or "Extra")
							or i < t.index and "Missing"
							or "Muted"
					)
				end
			end
		end
		local radius = expanded and 2 or 1
		for d = -radius, radius do
			local y = mid + d * (height >= 15 and 2 or 1)
			if rows[caret[1] + d] then
				line(y, rows[caret[1] + d], 3)
			end
		end
		cy, cx = mid, inset + 3 + caret[2]
		label(
			math.min(mid + 5, height - 1),
			zen and t.start and "Enter finish"
				or width < 56 and (t.start and "Backspace undo   Enter submit" or "← → mode   ↑ ↓ preset   F2 edit")
				or t.start and "Backspace correct    Enter submit word"
				or "← → mode   ↑ ↓ preset   F2 edit   F5 marks   F6 digits"
		)
		label(
			math.min(mid + 7, height),
			width < 40 and "Tab restart   Esc close"
				or (t.start or not o.history) and "Tab restart    Esc close"
				or "Tab restart    F4 history    Esc close"
		)
	end
	api.nvim_buf_set_lines(s.buf, 0, -1, false, lines)
	api.nvim_buf_clear_namespace(s.buf, s.ns, 0, -1)
	for _, m in ipairs(marks) do
		api.nvim_buf_set_extmark(s.buf, s.ns, m[1], m[2], { end_col = m[3], hl_group = "Stride" .. m[4] })
	end
	api.nvim_win_set_cursor(s.win, { cy, cx })
	if api.nvim_get_current_win() == s.win then
		vim.fn.winrestview({ topline = 1, leftcol = 0 })
	end
	if o.smooth and t.start and not s.result and width >= 36 then
		local prior = s.previous
		s.previous = cx
		if prior and math.abs(prior - cx) == 1 then
			local mark
			for _, m in ipairs(marks) do
				if m[1] == cy - 1 and m[2] == prior and (m[4] == "Text" or m[4] == "Muted") then
					mark = m
					break
				end
			end
			if mark then
				local generation = s.frame
				local id
				local function fade(step)
					if current ~= s or generation ~= s.frame or not api.nvim_buf_is_valid(s.buf) then
						return
					end
					if step > 3 then
						api.nvim_buf_del_extmark(s.buf, s.ns, id)
						return
					end
					id = api.nvim_buf_set_extmark(s.buf, s.ns, cy - 1, prior, {
						id = id,
						end_col = mark[3],
						hl_group = "StrideFade" .. step,
						priority = 200,
						hl_mode = "combine",
					})
					s.fade:start(
						18,
						0,
						vim.schedule_wrap(function()
							fade(step + 1)
						end)
					)
				end
				fade(1)
			end
		end
	else
		s.previous = nil
	end
end
function M.open()
	if current then
		return
	end
	local s = {
		buf = api.nvim_create_buf(false, true),
		ns = api.nvim_create_namespace("monkeytype"),
		opt = vim.deepcopy(config),
	}
	local o = s.opt
	s.win = api.nvim_open_win(s.buf, true, layout(o.fullscreen))
	current = s
	vim.bo[s.buf].bufhidden = "wipe"
	vim.bo[s.buf].undolevels = -1
	vim.bo[s.buf].modifiable = false
	vim.wo[s.win].wrap = false
	vim.wo[s.win].scrolloff = 0
	local p = themes[o.theme] or o.theme
	for i, name in ipairs({ "Base", "Muted", "Text", "Accent", "Wrong", "Extra", "Missing", "Caret" }) do
		api.nvim_set_hl(s.ns, "Stride" .. name, {
			fg = i == 8 and p[1] or i == 6 and p[5] or p[i],
			bg = i == 8 and p[4] or i == 6 and p[6] or p[1],
			underline = i == 7,
			bold = i == 4,
		})
	end
	api.nvim_win_set_hl_ns(s.win, s.ns)
	api.nvim_set_hl(s.ns, "NormalFloat", { bg = p[1], fg = p[3] })
	api.nvim_set_hl(s.ns, "StrideAccuracy", { fg = p[7], bg = p[1] })
	for step = 1, 3 do
		local bg = "#"
		for i = 2, 6, 2 do
			local base, accent = tonumber(p[1]:sub(i, i + 1), 16), tonumber(p[4]:sub(i, i + 1), 16)
			bg = bg .. string.format("%02x", math.floor(base + (accent - base) * (4 - step) / 9))
		end
		api.nvim_set_hl(s.ns, "StrideFade" .. step, { bg = bg })
	end
	s.fade = vim.uv.new_timer()
	s.frame = 0
	local function render()
		s.frame = s.frame + 1
		s.fade:stop()
		vim.bo[s.buf].modifiable = true
		draw(s)
		vim.bo[s.buf].modifiable = false
	end
	local practice = {}
	local function reset(retry)
		local old = s.test
		practice[o.dictionary] = practice[o.dictionary] or {}
		s.test = engine.new(o, practice[o.dictionary])
		if retry then
			s.test.words = old.words
			s.test.bases = old.bases
		end
		s.result, s.history, s.failed = nil, nil, nil
		s.last = 0
		s.series = {}
		s.previous = nil
		render()
	end
	local function close()
		if current ~= s then
			return
		end
		current = nil
		s.timer:stop()
		s.timer:close()
		s.fade:close()
		if api.nvim_win_is_valid(s.win) and api.nvim_win_get_buf(s.win) == s.buf then
			api.nvim_win_close(s.win, true)
		end
	end
	local function tick(c)
		if
			current ~= s
			or not api.nvim_win_is_valid(s.win)
			or api.nvim_win_get_buf(s.win) ~= s.buf
			or s.history
			or s.result
		then
			return
		end
		local t = s.test
		local clock = now()
		if t.start and o.mode == "time" and clock - t.start >= o.time then
			clock = t.start + o.time
			t.done = true
		elseif c == "enter" and o.mode == "zen" then
			t.done = t.start ~= nil
		elseif c then
			engine.key(t, c == "enter" and " " or c, clock)
		end
		if not t.start and not c then
			return
		end
		local elapsed = clock - (t.start or clock)
		if not c and not t.done and math.floor(elapsed * 2) + 1 == #s.series then
			return
		end
		while #t.samples + 1 <= elapsed do
			table.insert(t.samples, (t.hits - s.last) * 12)
			s.last = t.hits
		end
		if t.start then
			charts.record(s.series, engine.stats(t, clock))
		end
		if t.done then
			if elapsed > #t.samples and (#t.samples == 0 or t.hits > s.last) then
				table.insert(t.samples, (t.hits - s.last) * 12 / math.max(0.1, math.max(1, elapsed) - #t.samples))
			end
			s.result = engine.stats(t, clock)
			charts.record(s.series, s.result)
			if o.history then
				s.failed = not pcall(function()
					vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
					assert(vim.fn.writefile({ vim.json.encode(s.result) }, path, "a") == 0)
				end)
			end
		end
		render()
	end
	local function map(lhs, fn)
		vim.keymap.set("n", lhs, fn, { buffer = s.buf, nowait = true, silent = true })
	end
	local function char(c)
		map(c == "<" and "<lt>" or c == " " and "<Space>" or c, function()
			tick(c)
		end)
	end
	for i = 32, 126 do
		char(string.char(i))
	end
	-- Queued keys can match a longer global mapping even with nowait (e.g. ]<Space> or Ctrl-W followed by a letter).
	for _, mapping in ipairs(api.nvim_get_keymap("n")) do
		local raw = mapping.lhsrawalt or mapping.lhsraw or vim.keycode(mapping.lhs)
		if raw and #raw > 1 and raw:match("^[ -~\023]+$") then
			local lhs = raw:gsub("<", "<lt>"):gsub(" ", "<Space>"):gsub("\023", "<C-w>")
			map(lhs, function()
				for i = 1, #raw do
					local key = raw:sub(i, i)
					tick(key == "\023" and "delete_word" or key)
				end
			end)
		end
	end
	local function unicode()
		local seen = {}
		local alphabet = "áéíóúüñàâçèêëîïôùûÿœäößÄÖÜ" .. o.text .. (o._chars or "")
		for _, c in ipairs(vim.fn.split(alphabet, "\\zs")) do
			if #c > 1 and not seen[c] then
				seen[c] = true
				char(c)
			end
		end
	end
	unicode()
	map("<Esc>", close)
	map("<Tab>", function()
		reset(false)
	end)
	map("<C-w>", function()
		tick("delete_word")
	end)
	map("<BS>", function()
		tick("bs")
	end)
	map("<CR>", function()
		if s.result and not s.history then
			reset(true)
		else
			tick("enter")
		end
	end)
	map("<F4>", function()
		if not o.history or s.test.start and not s.result then
			return
		end
		if s.history then
			s.history = nil
		else
			s.history = history()
		end
		render()
	end)
	local function option(key, fn)
		map(key, function()
			if s.history or s.test.start and not s.result then
				return
			end
			fn()
			reset(false)
		end)
	end
	local function cycle(list, value, delta)
		for i, v in ipairs(list) do
			if v == value then
				return list[(i - 1 + delta) % #list + 1]
			end
		end
		return list[1]
	end
	for _, d in ipairs({ -1, 1 }) do
		option(d == 1 and "<Right>" or "<Left>", function()
			o.mode = cycle(modes, o.mode, d)
		end)
		option(d == 1 and "<Up>" or "<Down>", function()
			if o.mode == "time" or o.mode == "words" then
				o[o.mode] = cycle(o.mode == "time" and { 15, 30, 60, 120 } or { 10, 25, 50, 100 }, o[o.mode], d)
			elseif o.mode == "code" then
				o.language = cycle(engine.languages, o.language, d)
			elseif o.mode == "quote" then
				o.quote_length = cycle(engine.lengths, o.quote_length, d)
			end
		end)
	end
	option("<F7>", function()
		if o.mode == "time" or o.mode == "words" then
			o.adaptive = not o.adaptive
		end
	end)
	option("<F3>", function()
		if o.mode == "words" or o.mode == "time" then
			local names = vim.deepcopy(pools.names)
			if o._words then
				table.insert(names, "local")
			end
			o.dictionary = cycle(names, o.dictionary, 1)
		end
	end)
	option("<F5>", function()
		o.punctuation = not o.punctuation
	end)
	option("<F6>", function()
		o.numbers = not o.numbers
	end)
	option("<F2>", function()
		local text = o.mode == "custom"
		if not text and o.mode ~= "time" and o.mode ~= "words" then
			return
		end
		local before = vim.fn.histnr("input")
		local ok, value = pcall(vim.fn.input, text and "Text: " or o.mode .. " (1–10000): ")
		if text and ok and vim.fn.histnr("input") > before and vim.fn.histget("input", -1) == value then
			vim.fn.histdel("input", -1)
		end
		if not ok then
			return
		end
		if text and value:find("%S") then
			o.text = value
			unicode()
		elseif not text and value:match("^%d+$") and tonumber(value) > 0 and tonumber(value) <= 10000 then
			o[o.mode] = tonumber(value)
		end
	end)
	for _, key in ipairs({ "<C-v>", "<C-a>", "<C-x>", "<C-o>", "<C-r>", "<C-g>", "<C-z>", "<C-d>", "<C-u>" }) do
		map(key, function() end)
	end
	map("<C-c>", close)
	s.timer = vim.uv.new_timer()
	s.timer:start(
		100,
		100,
		vim.schedule_wrap(function()
			tick()
		end)
	)
	api.nvim_create_autocmd({ "BufLeave", "BufWipeout" }, {
		buffer = s.buf,
		once = true,
		callback = function()
			vim.schedule(close)
		end,
	})
	api.nvim_create_autocmd("VimResized", {
		buffer = s.buf,
		callback = function()
			if current == s and api.nvim_win_is_valid(s.win) then
				s.previous = nil
				api.nvim_win_set_config(s.win, layout(o.fullscreen))
				render()
			end
		end,
	})
	reset(false)
end
return M
