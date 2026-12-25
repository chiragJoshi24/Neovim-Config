-- Options: https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua

---@type ChadrcConfig
local M = {}

M.base46 = {
	theme = "carbonfox",
	-- Ghostty's window is translucent, so any background painted here shows up as a solid patch.
	transparency = true,

	-- What still needs a background (selected rows, statusline segments) and the dim text use
	-- Catppuccin Mocha's shades, Ghostty's theme, because carbonfox's neutral greys clash with it.
	changed_themes = {
		carbonfox = {
			base_30 = {
				black = "#1e1e2e",
				darker_black = "#181825",
				black2 = "#28283a",
				one_bg = "#313244",
				one_bg2 = "#3b3c50",
				one_bg3 = "#45475a",
				grey = "#585b70",
				grey_fg = "#6c7086",
				grey_fg2 = "#7f849c",
				light_grey = "#7f849c",
				line = "#313244",
				statusline_bg = "#28283a",
				lightbg = "#313244",
			},
			base_16 = {
				base00 = "#1e1e2e",
				base01 = "#28283a",
				base02 = "#313244",
				base03 = "#45475a",
			},
		},
	},

	-- File icons use the colors of the VS Code "Icons" icon theme.
	hl_override = {
		DevIconpy = { fg = "#387eb8" },
		DevIconjs = { fg = "#ffca28" },
		DevIconts = { fg = "#0288d1" },
		DevIconhtml = { fg = "#e44d26" },
		DevIconcss = { fg = "#42a5f5" },
		DevIconlua = { fg = "#42a5f5" },
		DevIcontoml = { fg = "#42a5f5" },
		DevIconMd = { fg = "#42a5f5" },
		DevIconDockerfile = { fg = "#0087c9" },

		-- transparency also removes the highlight of the selected row.
		NvimTreeCursorLine = { bg = "one_bg" },

		-- The lines between windows. By default they nearly vanish into the background, and the file
		-- tree's is a different shade from the rest.
		WinSeparator = { fg = "grey" },
		NvimTreeWinSeparator = { fg = "grey" },

		-- VS Code's selection color. The theme's own is barely lighter than the background.
		Visual = { bg = "#264f78" },
		TelescopeSelection = { bg = "#264f78" },

		-- transparency leaves the active buffer with nothing but a slightly brighter name.
		TbBufOn = { fg = "white", bg = "one_bg3", bold = true },
		TbBufOnClose = { bg = "one_bg3" },
		TbBufOnModified = { bg = "one_bg3" },
	},
	hl_add = require "configs.python_colors",
}

M.ui = {
	tabufline = {
		-- Without the default "treeOffset", a gap that lines the buffer list up with a file tree on the
		-- left. The tree is on the right here.
		order = { "buffers", "tabs", "btns" },
	},
}

-- lua/autocmds.lua does this instead. NvChad's version runs before the terminal is in its new
-- window, which still shows the previous buffer, and fails if that is read-only like the file tree.
M.term = { startinsert = false }

return M
