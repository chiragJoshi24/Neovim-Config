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

		St_file = { bold = true },
		St_cwd_icon = { bold = true },
	},
	hl_add = vim.tbl_extend("error", {
		-- The folders in the bottom bar, blue like the file tree's.
		St_file_folder = { fg = "blue", bg = "lightbg" },
		-- The slanted edges of the pink block around the project's name.
		St_project_start = { fg = "lightbg", bg = "red" },
		St_project_end = { fg = "red", bg = "lightbg" },
		-- The slanted edges of the green block around the line number.
		St_line_start = { fg = "lightbg", bg = "green" },
		St_line_end = { fg = "green" },
		-- The rounded ends in the tab bar: of the active tab and the theme button, and of the red button.
		TbRoundEdge = { fg = "one_bg3" },
		TbRoundEdgeRed = { fg = "red" },
	}, require "configs.python_colors"),
}

-- The project, the file's path in it and the line as one piece: "astroweb users/apis.py 120". NvChad
-- shows them as three, at both ends of the bar.
local function location()
	local utils = require "nvchad.stl.utils"
	local buf = utils.stbufnr()
	local edge = utils.separators.default.right
	-- A % in a name would be read as an instruction.
	local function escape(name)
		return (name:gsub("%%", "%%%%"))
	end
	local project = "%#St_project_start#" .. edge .. "%#St_cwd_icon# 󰉋 " .. escape(vim.fs.basename(vim.uv.cwd())) .. " "

	-- The file tree, terminals and the like have no path worth showing.
	if vim.bo[buf].buftype ~= "" then
		return project .. "%#St_cwd_sep#" .. edge
	end

	local path = vim.api.nvim_buf_get_name(buf)
	local in_project = vim.fs.relpath(vim.uv.cwd(), path)
	local name = path == "" and "untitled" or vim.fs.basename(path)
	local wide = vim.o.columns > 100
	local folder = ""
	if wide and path ~= "" then
		folder = in_project and vim.fs.dirname(in_project) or vim.fn.fnamemodify(path, ":~:h")
		folder = folder == "." and "" or folder .. "/"
	end

	return (wide and (in_project or path == "") and project .. "%#St_project_end#" .. edge or "")
		.. "%#St_file# " .. utils.file()[1] .. " %#St_file_folder#" .. escape(folder)
		.. "%#St_file#" .. escape(name) .. " %#St_line_start#" .. edge
		.. "%#St_pos_icon# %l %#St_line_end#" .. edge
end

M.ui = {
	statusline = {
		order = { "mode", "location", "git", "%=", "lsp_msg", "%=", "diagnostics", "lsp" },
		modules = { location = location },
	},
	tabufline = {
		-- Without the default "treeOffset", a gap that lines the buffer list up with a file tree on the
		-- left. The tree is on the right here.
		order = { "buffers", "tabs", "btns" },
		-- Two more than the default, for the rounded ends that init.lua adds.
		bufwidth = 23,
		modules = {
			-- NvChad's two buttons with rounded ends.
			btns = function()
				local utils = require "nvchad.tabufline.utils"
				return utils.txt("", "RoundEdge")
					.. utils.btn(vim.g.toggle_theme_icon, "ThemeToggleBtn", "Toggle_theme")
					.. utils.btn(" 󰅖 ", "CloseAllBufsBtn", "CloseAllBufs")
					.. utils.txt("", "RoundEdgeRed")
			end,
		},
	},
}

-- lua/autocmds.lua does this instead. NvChad's version runs before the terminal is in its new
-- window, which still shows the previous buffer, and fails if that is read-only like the file tree.
M.term = { startinsert = false }

return M
