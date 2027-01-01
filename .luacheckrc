std = "luajit"
read_globals = { "vim" }
globals = { "vim.bo", "vim.wo" }
files["tests/run.lua"] = {
	read_globals = { "vim.o.cmdheight", "vim.o.laststatus" },
	globals = { "vim.o.columns", "vim.o.lines", "vim.uv.new_timer" },
}
