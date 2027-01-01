local M = { names = { "en1k", "en5k", "en10k", "es", "fr", "de" } }
local cache = {}
function M.lines(key)
	local path = vim.api.nvim_get_runtime_file("data/" .. key .. ".txt", false)[1]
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
function M.pick(bank, previous, recent)
	local blocked = {}
	for i = #previous, math.max(1, #previous - math.min(recent, #bank - 1) + 1), -1 do
		blocked[previous[i]] = true
	end
	local first = math.random(#bank)
	for offset = 0, #bank - 1 do
		local word = bank[(first + offset - 1) % #bank + 1]
		if not blocked[word] then
			return word
		end
	end
	return bank[first]
end
return M
