local pools = require("monkeytype.pools")
local e = require("monkeytype.test")
local plugin = require("monkeytype")
local function keys(str)
	vim.api.nvim_feedkeys(vim.keycode(str), "xt", false)
end
local function screen()
	return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), " ")
end
for name, count in pairs({ en1k = 1000, en5k = 5000, en10k = 10000, es = 77, fr = 77, de = 79 }) do
	local bank = pools.get(name)
	assert(#bank == count)
	local seen = {}
	for _, w in ipairs(bank) do
		assert(not seen[w] and not w:find("%s"))
		seen[w] = true
	end
end
local unique = {}
for i, length in ipairs(e.lengths) do
	for _, line in ipairs(pools.lines(length)) do
		local n = #vim.split(line, " ")
		assert(not unique[line] and n >= ({ 8, 21, 51 })[i] and n <= ({ 20, 50, 100 })[i] and line:match("^[ -~]+$"))
		unique[line] = true
	end
end
assert(vim.tbl_count(unique) == 303)
for n = 1, 15 do
	local bank = vim.fn.range(1, n)
	local a = {}
	for i = 1, 100 do
		local w = pools.pick(bank, a, 10, { 1, 1 })
		for j = math.max(1, i - math.min(n - 1, 10)), i - 1 do
			assert(a[j] ~= w)
		end
		a[i] = w
	end
end
local timed = e.new({ mode = "time" })
for _ = 1, 100 do
	e.key(timed, "x", 1)
	e.key(timed, " ", 1)
end
assert(#timed.words == 160 and #timed.bases == 160)
e.key(timed, "bs", 2)
e.key(timed, " ", 2)
assert(#timed.words == 160 and #timed.bases == 160)
local misses = {}
for i = 1, 110 do
	local t = e.new({ mode = "words", words = 1, adaptive = true }, misses)
	e.key(t, "!", 1)
	e.key(t, "bs", 1)
	e.key(t, "!", 1)
	assert(#misses == math.min(i, 100) and misses[#misses] == t.bases[1])
	assert(not e.stats(t, 2).misses)
end
local function frequency(enabled)
	local n = 0
	for _, w in ipairs(e.new({ mode = "words", words = 1000, recent = 0, adaptive = enabled }, { "the" }).bases) do
		if w == "the" then
			n = n + 1
		end
	end
	return n
end
assert(frequency(true) > 350 and frequency(false) < 20)
for _, opts in ipairs({
	{ adaptive = 1 },
	{ recent = -1 },
	{ dictionary = "local" },
	{ dictionary = "bad" },
	{ quote_length = "bad" },
	{ language = "bad" },
}) do
	assert(not pcall(plugin.setup, opts))
end
local path = vim.fn.tempname()
local opts = { mode = "words", words = 1, dictionary = "local", word_list = path, history = false }
assert(not pcall(plugin.setup, opts))
for _, bad in ipairs({ {}, { "a b" }, { "a\tb" }, { "\255" }, { string.rep("a", 65) } }) do
	vim.fn.writefile(bad, path)
	assert(not pcall(plugin.setup, opts))
end
vim.fn.writefile({ "λé", "λé", "" }, path)
plugin.setup(opts)
vim.fn.delete(path)
plugin.open()
keys("λé")
assert(screen():find("FINISH") and screen():find("100%% ACC"))
keys("<CR>")
assert(screen():find("λé"))
keys("<F3><F7>")
assert(screen():find("en1k") and screen():find("adaptive on"))
keys("<Right><Up>")
assert(screen():find("rust"))
keys("<Right><Up>")
assert(screen():find("medium"))
keys("<Esc>")
for _, dict in ipairs({ "es", "fr", "de" }) do
	plugin.setup({ mode = "words", words = 1, dictionary = dict, history = false })
	plugin.open()
	for _, word in ipairs(pools.get(dict)) do
		for _, c in ipairs(vim.fn.split(word, "\\zs")) do
			assert(vim.fn.maparg(c, "n") ~= "", c)
		end
	end
	keys("<Esc>")
end
-- Exercise punctuation literally, including angle brackets, pipes and backslashes.
local code = require("monkeytype.code")
for _, language in ipairs(e.languages) do
	local examples = code[language]
	for _, example in ipairs(examples) do
		code[language] = { example }
		plugin.setup({ mode = "code", language = language, history = false })
		plugin.open()
		vim.api.nvim_feedkeys(example, "xt", true)
		assert(screen():find("FINISH") and screen():find("100%% ACC"), example)
		keys("<Esc>")
	end
	code[language] = examples
end
