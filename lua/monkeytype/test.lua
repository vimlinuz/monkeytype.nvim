local M = {}
local pools = require("monkeytype.pools")
M.lengths = { "short", "medium", "long" }
M.languages = { "lua", "rust", "python", "nix" }
local function passage(length)
	local choices = pools.lines(length or "short")
	return choices[pools.random(#choices)]
end
function M.new(opt, misses)
	local t = { opt = vim.deepcopy(opt), words = {}, input = { {} }, index = 1, hits = 0, mistakes = 0, samples = {} }
	t.bases = {}
	t.misses = opt.adaptive and misses or nil
	t.learned = {}
	local function append()
		local bank = opt.dictionary == "local" and opt._words or pools.get(opt.dictionary)
		local word = pools.pick(bank, t.bases, opt.recent or 10, t.misses)
		if opt.numbers and pools.random(5) == 1 then
			word = tostring(pools.random(999))
		end
		table.insert(t.bases, word)
		if opt.punctuation and pools.random(4) == 1 then
			word = word .. ({ ",", ".", "!", "?" })[pools.random(4)]
		end
		table.insert(t.words, vim.fn.split(word, "\\zs"))
	end
	if opt.mode == "code" or opt.mode == "quote" or opt.mode == "custom" then
		local prompt = opt.text
		if opt.mode == "code" then
			local choices = require("monkeytype.code")[opt.language or "lua"]
			prompt = choices[pools.random(#choices)]
		elseif opt.mode == "quote" then
			prompt = passage(opt.quote_length)
		end
		for word in prompt:gmatch("%S+") do
			table.insert(t.words, vim.fn.split(word, "\\zs"))
		end
	elseif opt.mode ~= "zen" then
		for _ = 1, opt.mode == "words" and opt.words or 60 do
			append()
		end
	end
	t.append = append
	return t
end
local function mistake(t)
	t.mistakes = t.mistakes + 1
	local word = t.bases[t.index]
	if t.misses and word and not t.learned[t.index] and not word:match("^%d+$") then
		t.learned[t.index] = true
		table.insert(t.misses, word)
		if #t.misses > 100 then
			table.remove(t.misses, 1)
		end
	end
end
function M.key(t, c, now)
	if t.done then
		return
	end
	local a = t.input[t.index]
	if c == "delete_word" then
		if #a == 0 and t.index > 1 then
			table.remove(t.input)
			t.index = t.index - 1
			a = t.input[t.index]
		end
		if #a > 0 then
			local class = vim.fn.charclass(a[#a])
			repeat
				table.remove(a)
			until #a == 0 or vim.fn.charclass(a[#a]) ~= class
		end
		return
	end
	if c == "bs" then
		if #a > 0 then
			table.remove(a)
		elseif t.index > 1 then
			table.remove(t.input)
			t.index = t.index - 1
		end
		return
	end
	local target = t.words[t.index]
	if c == " " and #a == 0 then
		return
	end
	t.start = t.start or now
	t.hits = t.hits + 1
	if c == " " then
		if target and #a < #target then
			mistake(t)
		end
		if t.opt.mode == "time" and #t.words - t.index < 60 then
			t.append()
		end
		if target and t.index == #t.words then
			t.done = true
			return
		end
		t.index = t.index + 1
		t.input[t.index] = {}
	else
		table.insert(a, c)
		if target and target[#a] ~= c then
			mistake(t)
		end
		if target and t.index == #t.words and #a == #target and vim.deep_equal(a, target) then
			t.done = true
		end
	end
end
function M.stats(t, now)
	local dt = math.max(0.001, now - (t.start or now))
	local good, bad, extra, missing = 0, 0, 0, 0
	local duration = math.max(1, dt)
	for i, a in ipairs(t.input) do
		local w = t.words[i] or a
		if i < t.index and vim.deep_equal(a, w) then
			good = good + 1
		end
		for j, c in ipairs(a) do
			if not w[j] then
				extra = extra + 1
			elseif c == w[j] then
				good = good + 1
			else
				bad = bad + 1
			end
		end
		if i < t.index or t.done and t.opt.mode ~= "time" then
			missing = missing + math.max(0, #w - #a)
		end
	end
	local sum, sq, n = 0, 0, #t.samples
	for _, v in ipairs(t.samples) do
		sum = sum + v
		sq = sq + v * v
	end
	local consistency = sum > 0 and math.max(0, 1 - math.sqrt(math.max(0, n * sq / sum ^ 2 - 1))) or 0
	return {
		mode = t.opt.mode,
		date = os.date("%Y-%m-%d %H:%M"),
		seconds = dt,
		wpm = math.floor(good * 12 / duration),
		raw = math.floor(t.hits * 12 / duration),
		accuracy = t.hits == 0 and 100 or math.floor(100 * (t.hits - t.mistakes) / t.hits),
		consistency = math.floor(100 * consistency),
		errors = bad,
		extra = extra,
		missing = missing,
	}
end
return M
