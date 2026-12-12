-- from TJ DeVries Advent of Neovim - Everything You Need to Start Writing Lua

-- source a file
vim.keymap.set("n", "<space><space>x", "<cmd>source %<CR>")

-- run a line
vim.keymap.set("n", "<space>x", ":.lua<CR>")

-- run a selection
vim.keymap.set("v", "<space>x", ":lua<CR>")

-- highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight on yank",
	group = vim.api.nvim_create_augroup("test-group", { clear = true }), -- needs a better name
	callback = function()
		vim.hl.on_yank({ higroup = "Visual" })
	end,
})
