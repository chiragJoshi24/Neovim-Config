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

-- Ghostty sends Alt+h for Cmd+j. NvChad's own mapping splits only the current window, so from the file
-- tree the terminal would be as narrow as the tree.
map({ "n", "t" }, "<A-h>", function()
  -- Closing a full-width split focuses the first window, not the one it was opened from.
  if vim.bo.filetype == "NvTerm_bosp" then
    vim.cmd.wincmd "p"
  end
  require("nvchad.term").toggle { pos = "bo sp", id = "htoggleTerm" }
end, { desc = "terminal toggle along the bottom" })

map("n", "<leader>fr", "<cmd>Telescope resume initial_mode=normal<CR>", { desc = "telescope resume last search" })
