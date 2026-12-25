vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
vim.g.mapleader = " "

local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

local lazy_config = require "configs.lazy"

require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },

  { import = "plugins" },
}, lazy_config)

dofile(vim.g.base46_cache .. "defaults")
dofile(vim.g.base46_cache .. "statusline")

require "options"
require "autocmds"

-- Rounds the ends of the active tab. NvChad has no option for its shape, so this wraps the function
-- that draws one. It has to happen before the tab bar is first drawn, which keeps its own reference.
local tabs = require "nvchad.tabufline.utils"
local draw_tab = tabs.style_buf
tabs.style_buf = function(buf, index, width)
  local tab = draw_tab(buf, index, width - 2)
  if buf == vim.api.nvim_get_current_buf() then
    return tabs.txt("", "RoundEdge") .. tab .. tabs.txt("", "RoundEdge")
  end
  return tabs.txt(" ", "BufOff") .. tab .. tabs.txt(" ", "BufOff")
end

vim.schedule(function()
  require "mappings"
end)
