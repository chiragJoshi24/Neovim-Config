require "nvchad.mappings"

local map = vim.keymap.set

map("i", "jk", "<Esc>")

map("n", ";", ":", { desc = "CMD enter command mode" })
