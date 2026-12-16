-- yank file and buffer info into the system clipboard
local function yank(get_value)
	return function()
		local value = get_value()
		vim.fn.setreg("+", value)
		vim.notify("yanked: " .. value)
	end
end

vim.keymap.set("n", "<space>yfn", yank(function()
	return vim.fn.expand("%:t")
end), { desc = "Yank filename" })

vim.keymap.set("n", "<space>yrp", yank(function()
	return vim.fn.expand("%:.")
end), { desc = "Yank relative file path" })

vim.keymap.set("n", "<space>yfp", yank(function()
	return vim.fn.expand("%:p")
end), { desc = "Yank full file path" })

vim.keymap.set("n", "<space>ybi", yank(function()
	return tostring(vim.api.nvim_get_current_buf())
end), { desc = "Yank buffer ID" })

vim.keymap.set("n", "<space>ybn", yank(function()
	return vim.fn.bufname()
end), { desc = "Yank buffer name" })
