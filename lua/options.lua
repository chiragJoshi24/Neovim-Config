require "nvchad.options"

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.guicursor = "a:block"

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevelstart = 99
-- The default text shows an inner line of the fold. Empty shows its first line, such as the def.
vim.opt.foldtext = ""
