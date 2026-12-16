-- my vim preferences
vim.opt.number = true
vim.opt.relativenumber = true

-- update time - set specifically for git gutter
vim.opt.updatetime = 100

-- open files with all folds expanded (treesitter folding is set in treesitter.lua)
vim.opt.foldlevelstart = 99

-- yank, delete, and put use the system clipboard by default
vim.opt.clipboard = "unnamedplus"
