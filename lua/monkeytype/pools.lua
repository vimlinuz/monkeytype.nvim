local M = { names = { "en1k", "en5k", "en10k" } }
local cache = {}
function M.get(name)
	name = name or "en1k"
	if cache[name] then
		return cache[name]
	end
	local words = {}
	for _, key in ipairs(M.names) do
		local path = vim.api.nvim_get_runtime_file("data/" .. key .. ".txt", false)[1]
		vim.list_extend(words, vim.fn.readfile(assert(path, "Missing dictionary " .. key)))
		if key == name then
			cache[name] = words
			return words
		end
	end
	error("Unknown dictionary")
end
return M
