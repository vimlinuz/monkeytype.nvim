local M = {}
local blocks = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }

-- Replace the open half-second bucket so the right edge follows each key.
function M.record(series, stats)
	local slot = math.floor(stats.seconds * 2) + 1
	for i = #series + 1, slot - 1 do
		series[i] = series[i - 1] or stats
	end
	series[slot] = stats
end

function M.summary(stats)
	return stats.wpm .. " WPM    " .. stats.accuracy .. "% ACC"
end

function M.draw(series, width, top, height, line, graphs, finished)
	local last = series[#series]
	local pair = graphs.wpm and graphs.accuracy
	local span = pair and math.floor((width - 6) / 2) or width - 2
	local count = finished and #series > 1 and span or math.min(span, #series)
	local peak = 1
	for _, point in ipairs(series) do
		peak = math.max(peak, point.wpm)
	end
	local function chart(key, title, color, max, left)
		local scale = "0–" .. max
		line(top, {
			{ title, color },
			{ string.rep(" ", math.max(1, span - #title - vim.fn.strdisplaywidth(scale))) .. scale, "Muted" },
		}, left)
		for row = 1, height do
			local cells = {}
			for x = 1, count do
				local index = count == 1 and 1 or 1 + math.floor((x - 1) * (#series - 1) / (count - 1))
				local units = math.ceil(series[index][key] * height * 8 / max) - (height - row) * 8
				cells[x] = units > 0 and blocks[math.min(8, units)] or row == height and "·" or " "
			end
			line(
				top + row,
				{ { table.concat(cells), color }, { row == height and string.rep("·", span - count) or "", "Muted" } },
				left
			)
		end
	end
	if graphs.wpm then
		chart("wpm", last.wpm .. " WPM", "Accent", peak, 1)
	end
	if graphs.accuracy then
		chart("accuracy", last.accuracy .. "% ACC", "Accuracy", 100, pair and span + 5 or 1)
	end
end
return M
