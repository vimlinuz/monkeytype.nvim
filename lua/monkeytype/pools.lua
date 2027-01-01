local M = { names = { "en1k", "en5k", "en10k", "es", "fr", "de" } }
local cache = {}
-- Neovim seeds rand() on startup. Avoid reseeding the shared Lua generator.
function M.random(limit)
	return vim.fn.rand() % limit + 1
end
-- Read data only. Avoid expand(), which interprets wildcards and backticks.
function M.load(path)
	assert(type(path) == "string" and path ~= "" and not path:find("%z"), "Expected word_list path")
	path = path:gsub("^~/", function()
		return vim.fn.expand("~") .. "/"
	end)
	local stat = vim.uv.fs_stat(path)
	assert(stat and stat.type == "file" and stat.size <= 1024 * 1024, "Expected a regular word list up to 1 MiB")
	local words, seen, chars = {}, {}, {}
	for i, line in ipairs(vim.fn.readfile(path)) do
		if line ~= "" and not seen[line] then
			local valid = #line <= 256 and not line:find("[%s%c]") and vim.fn.strchars(line) <= 64
			if valid then
				for _, c in ipairs(vim.fn.split(line, "\\zs")) do
					local n = vim.fn.char2nr(c)
					if
						vim.fn.nr2char(n) ~= c
						or not (n >= 33 and n <= 126 or n >= 192 and n <= 591 or n >= 880 and n <= 1327)
						or vim.fn.strdisplaywidth(c) ~= 1
					then
						valid = false
						break
					end
					if n > 127 then
						chars[c] = true
					end
				end
			end
			assert(valid, "Invalid word_list entry at line " .. i)
			seen[line] = true
			table.insert(words, line)
			assert(#words <= 10000, "Too many word_list entries")
		end
	end
	assert(#words > 0, "Empty word_list")
	return words, table.concat(vim.tbl_keys(chars))
end
function M.lines(key)
	local path = vim.api.nvim_get_runtime_file("data/monkeytype/" .. key .. ".txt", false)[1]
	return vim.fn.readfile(assert(path, "Missing practice data " .. key))
end
function M.get(name)
	name = name or "en1k"
	if cache[name] then
		return cache[name]
	end
	if vim.tbl_contains({ "fr", "de", "es" }, name) then
		cache[name] = M.lines(name)
		return cache[name]
	end
	local words = {}
	for _, key in ipairs(M.names) do
		vim.list_extend(words, M.lines(key))
		if key == name then
			cache[name] = words
			return words
		end
	end
	error("Unknown dictionary")
end
-- Walk at most one full cycle, even when the pool barely exceeds the window.
function M.pick(bank, previous, recent, misses)
	local blocked = {}
	for i = #previous, math.max(1, #previous - math.min(recent, #bank - 1) + 1), -1 do
		blocked[previous[i]] = true
	end
	-- One ticket per missed target, so repeated misses receive more weight.
	if misses and #misses > 0 and M.random(2) == 1 then
		local available = {}
		for _, word in ipairs(misses) do
			if not blocked[word] then
				table.insert(available, word)
			end
		end
		if #available > 0 then
			return available[M.random(#available)]
		end
	end
	local first = M.random(#bank)
	for offset = 0, #bank - 1 do
		local word = bank[(first + offset - 1) % #bank + 1]
		if not blocked[word] then
			return word
		end
	end
	return bank[first]
end
return M
