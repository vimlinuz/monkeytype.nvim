vim.api.nvim_create_user_command("Monkeytype", function()
	require("monkeytype").open()
end, {})
