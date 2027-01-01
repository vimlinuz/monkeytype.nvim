local M = {}
local bank = vim.split(
	"amber bridge candle dusk echo forest garden hill island jade kite linen moon north ocean pine quiet rain stone trail under valley wind year zero across blue carry drift early find gentle home into jump keep light move near open paper river soft turn until view warm your above between cloud draw every field green hold just know long make night over path rise small tree voice water again bright clear deep even from grow here last more once place read slow through where like the and a to of in we can at on this with as is it out new",
	" "
)
local quotes = {
	"The kettle clicks. Outside the window, rain writes its own small alphabet.",
	"At low tide we found a second path home, paved with shells and lit by the moon.",
	"Leave a little room in the margin for the idea that arrives tomorrow.",
}
function M.new(opt)
	local t = { opt = vim.deepcopy(opt), words = {}, input = { {} }, index = 1, hits = 0, mistakes = 0, samples = {} }
	local function append()
		local word = bank[math.random(#bank)]
		if opt.numbers and math.random(5) == 1 then
			word = tostring(math.random(999))
		end
		if opt.punctuation and math.random(4) == 1 then
			word = word .. ({ ",", ".", "!", "?" })[math.random(4)]
		end
		table.insert(t.words, vim.fn.split(word, "\\zs"))
	end
	if opt.mode == "quote" or opt.mode == "custom" then
		for word in (opt.mode == "quote" and quotes[math.random(#quotes)] or opt.text):gmatch("%S+") do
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
function M.key(t, c, now)
	if t.done then
		return
	end
	local a = t.input[t.index]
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
			t.mistakes = t.mistakes + 1
		end
		if t.opt.mode == "time" then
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
			t.mistakes = t.mistakes + 1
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
		accuracy = math.floor(100 * (1 - t.mistakes / math.max(1, t.hits))),
		consistency = math.floor(100 * consistency),
		errors = bad,
		extra = extra,
		missing = missing,
	}
end
return M
