-- This file needs to have same structure as nvconfig.lua
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :(

---@type ChadrcConfig
local M = {}

M.base46 = {
	theme = "aylin",

	hl_override = {
		Normal = { bg = "#0a0e14" },
		NormalFloat = { bg = "#0a0e14" },
		NvimTreeNormal = { bg = "#0b111b" },
		NvimTreeNormalNC = { bg = "#0b111b" },
		NvimTreeWinSeparator = { fg = "#0b111b", bg = "#0b111b" },
		NvimTreeCursorLine = { bg = "#151d2b" },
		TelescopeNormal = { bg = "#111827" },
		TelescopeBorder = { fg = "#61afef", bg = "#111827" },

		TelescopePromptNormal = { bg = "#1a2332" },
		TelescopePromptBorder = { fg = "#61afef", bg = "#1a2332" },
		TelescopePromptPrefix = { fg = "#7dcfff", bg = "#1a2332" },
		TelescopePromptTitle = { fg = "#0a0e14", bg = "#7dcfff", bold = true },

		TelescopeResultsNormal = { bg = "#111827", fg = "#c8d3e0" },
		TelescopeResultsBorder = { fg = "#61afef", bg = "#111827" },
		TelescopeResultsTitle = { fg = "#0a0e14", bg = "#98c379", bold = true },

		TelescopePreviewNormal = { bg = "#0b1220" },
		TelescopePreviewBorder = { fg = "#61afef", bg = "#0b1220" },
		TelescopePreviewTitle = { fg = "#0a0e14", bg = "#e5c07b", bold = true },

		TelescopeSelection = {
		bg = "#22304a",
		fg = "#ffffff",
		bold = true,
		},
		TelescopeMatching = {
		fg = "#ff9e64",
		bold = true,
		},

		-- WhichKey (help pane)
		WhichKey = { fg = "#7dcfff" },
		WhichKeyGroup = { fg = "#98c379" },
		WhichKeyDesc = { fg = "#c8d3e0" },
		WhichKeyValue = { fg = "#8b949e" },
	},

	hl_add = {
		WhichKeyNormal = { bg = "#141b28" },
		WhichKeyBorder = { fg = "#3d5a80", bg = "#141b28" },
	},
}

return M
