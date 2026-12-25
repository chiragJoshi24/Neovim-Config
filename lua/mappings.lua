require "nvchad.mappings"

local map = vim.keymap.set

-- jk leaves insert mode. Mapping "jk" itself would make nvim hold back every j to see if a k follows:
-- it shows up late, and completion doesn't open for words that start with j. So let the j through and
-- take it back when a k comes right after it.
local j_typed_at = 0
map("i", "j", function()
  j_typed_at = vim.uv.now()
  return "j"
end, { expr = true })
map("i", "k", function()
  local before_cursor = vim.api.nvim_get_current_line():sub(1, vim.fn.col "." - 1)
  if vim.uv.now() - j_typed_at > vim.o.timeoutlen or not vim.endswith(before_cursor, "j") then
    return "k"
  end
  -- <Esc> only drops the indent of an empty line if nothing was typed on it.
  return vim.api.nvim_get_current_line():match "^%s+j$" and '<Esc>"_0D' or "<BS><Esc>"
end, { expr = true })

map("n", ";", ":", { desc = "CMD enter command mode" })
-- Ghostty sends Alt+b for Cmd+b.
vim.keymap.del("n", "<C-n>")
map("n", "<A-b>", "<cmd>NvimTreeToggle<CR>", { desc = "nvimtree toggle window" })
map("n", "<leader>fr", "<cmd>Telescope resume initial_mode=normal<CR>", { desc = "telescope resume last search" })
