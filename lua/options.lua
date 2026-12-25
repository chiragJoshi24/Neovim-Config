require "nvchad.options"

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.guicursor = "a:block"

-- Without this the terminal's title stays the command, such as "nvim .".
vim.opt.title = true
vim.opt.titlestring = "%{fnamemodify(getcwd(), ':t')}"

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevelstart = 99
-- The default text shows an inner line of the fold. Empty shows its first line, such as the def.
vim.opt.foldtext = ""
