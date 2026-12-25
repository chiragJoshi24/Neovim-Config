return {
  {
    "stevearc/conform.nvim",
    opts = require "configs.conform",
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  {
    "nvim-tree/nvim-tree.lua",
    -- NvChad only loads it on its keymaps, too late to take over "nvim ." from nvim's own plain
    -- directory listing.
    lazy = false,
    opts = {
      view = {
        side = "right",
        width = 45,
      },
      sync_root_with_cwd = true,
      respect_buf_cwd = true,
      -- The VS Code icon theme has no folder arrows.
      renderer = { icons = { show = { folder_arrow = false } } },
    },
  },

  {
  	"nvim-treesitter/nvim-treesitter",
  	opts = {
  		ensure_installed = {
  			"vim", "lua", "vimdoc", "html", "css", "python", "json"
  		},
  	},
  },

  {
    "nvim-telescope/telescope-fzf-native.nvim",
    build = "make",
    lazy = false,
    config = function()
      require("telescope").load_extension("fzf")
    end,
    dependencies = { "nvim-telescope/telescope.nvim" },
  },

  {
    "nvim-telescope/telescope.nvim",
    opts = {
      defaults = {
        path_display = { "truncate" },
        mappings = {
          -- As in VScope, my VS Code picker: the first Enter ends typing, so j and k move through the
          -- results, and the second opens one.
          i = { ["<CR>"] = function() vim.cmd.stopinsert() end },
        },
      },
      extensions = {
        fzf = {
          fuzzy = true,
          override_generic_sorter = true,
          override_file_sorter = true,
          case_mode = "smart_case",
        },
      },
    },
  },
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      current_line_blame = true,
      current_line_blame_opts = {
        delay = 300,
      },
    },
  },

  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory" },
    keys = {
      {
        "<leader>gd",
        function()
          -- DiffviewOpen opens another view in another tab page every time. Go to the list of files in
          -- the one that is already open instead.
          local view = require("diffview.lib").views[1]
          if view then
            vim.api.nvim_set_current_tabpage(view.tabpage)
            view.panel:focus()
          else
            vim.cmd.DiffviewOpen()
          end
        end,
        desc = "git changes and conflicts",
      },
      { "<leader>gq", "<cmd>DiffviewClose<CR>", desc = "git close the changes view" },
    },
    config = function()
      -- VS Code's diff colors, already mixed with the background. The theme's own can barely be seen.
      vim.api.nvim_set_hl(0, "GitSignsAddLn", { bg = "#373d36" })
      vim.api.nvim_set_hl(0, "GitSignsChangeLn", { bg = "#373d36" })
      vim.api.nvim_set_hl(0, "GitSignsDeleteVirtLn", { bg = "#4b1825" })

      local function show_inline_diffs(show)
        local gitsigns = require "gitsigns"
        gitsigns.toggle_linehl(show)
        gitsigns.toggle_deleted(show)
      end

      -- By default cb and cB accept the version from before both changes.
      local actions = require "diffview.actions"
      local both = { "n", "<leader>cb", actions.conflict_choose "all", { desc = "conflict accept both" } }
      local both_in_file =
        { "n", "<leader>cB", actions.conflict_choose_all "all", { desc = "conflict accept both in the whole file" } }

      -- ]x and [x across all files, in the order of the list. Diffview's own stay in one file.
      local function jump_to_conflict(step)
        local marker = "^<<<<<<< "
        return function()
          local view = require("diffview.lib").get_current_view()

          local function search(flags, from_line)
            local win = view.cur_layout:get_main_win().id
            vim.api.nvim_set_current_win(win)
            if from_line then
              vim.api.nvim_win_set_cursor(win, { from_line, 0 })
            end
            local found = vim.fn.search(marker, flags) > 0
            if found then
              vim.cmd "normal! zz"
            end
            return found
          end
          local function search_from_edge()
            if step > 0 then
              search("cW", 1)
            else
              search("bcW", vim.api.nvim_buf_line_count(view.cur_layout:get_main_win().file.bufnr))
            end
          end

          if search(step > 0 and "W" or "bW") then
            return
          end

          local files = vim.tbl_filter(function(file)
            return file.kind == "conflicting"
          end, view.panel:ordered_file_list())
          -- From a file that isn't in conflict, start at the first or last one that is.
          local current = step > 0 and 0 or #files + 1
          for i, file in ipairs(files) do
            if file == view.cur_entry then
              current = i
            end
          end
          for i = 1, #files do
            local file = files[(current + step * i - 1) % #files + 1]
            -- A resolved file stays in the list until it is staged, so look at the text itself.
            local buf = vim.fn.bufadd(file.absolute_path)
            local lines = vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_get_lines(buf, 0, -1, false)
              or vim.fn.filereadable(file.absolute_path) == 1 and vim.fn.readfile(file.absolute_path)
              or {}
            if vim.iter(lines):any(function(line) return vim.startswith(line, "<<<<<<< ") end) then
              if file == view.cur_entry then
                search_from_edge()
              else
                -- Diffview moves the cursor itself right after this event, so wait for that.
                view.emitter:once("file_open_post", vim.schedule_wrap(search_from_edge))
                view:set_file(file, true, true)
              end
              return
            end
          end
          vim.notify "No conflicts left"
        end
      end
      local next_conflict = { "n", "]x", jump_to_conflict(1), { desc = "conflict next, in any file" } }
      local prev_conflict = { "n", "[x", jump_to_conflict(-1), { desc = "conflict previous, in any file" } }

      -- Staging a file marks its conflicts as resolved, even with the markers still in it. This reads the
      -- file and not the buffer, because git stages what was saved.
      local function warn_about_conflicts(stage, whole_view)
        return function()
          local view = require("diffview.lib").get_current_view()
          local item = view.panel:get_item_at_cursor()
          local unresolved = {}
          for _, file in ipairs(vim.list_extend(vim.list_slice(view.files.conflicting), view.files.working)) do
            local selected = item
              and item.kind == file.kind
              and (file.path == item.path or vim.startswith(file.path, item.path .. "/"))
            if (whole_view or selected) and vim.fn.filereadable(file.absolute_path) == 1 then
              if ("\n" .. vim.fn.readblob(file.absolute_path)):find("\n<<<<<<< ", 1, true) then
                table.insert(unresolved, file.path)
              end
            end
          end
          local question = "Still has conflicts (or isn't saved):\n" .. table.concat(unresolved, "\n") .. "\nStage anyway?"
          if #unresolved == 0 or vim.fn.confirm(question, "&No\n&Yes", 1, "Warning") == 2 then
            stage()
          end
        end
      end
      local stage = warn_about_conflicts(actions.toggle_stage_entry)
      local stage_all = warn_about_conflicts(actions.stage_all, true)

      require("diffview").setup {
        file_panel = { win_config = { position = "right", width = 45 } },
        view = { merge_tool = { layout = "diff1_plain" } },
        keymaps = {
          view = { both, both_in_file, next_conflict, prev_conflict },
          file_panel = {
            both_in_file,
            next_conflict,
            prev_conflict,
            { "n", "s", stage, { desc = "Stage / unstage the selected entry" } },
            { "n", "-", stage, { desc = "Stage / unstage the selected entry" } },
            { "n", "S", stage_all, { desc = "Stage all entries" } },
          },
        },
        hooks = {
          view_opened = function() show_inline_diffs(true) end,
          view_closed = function() show_inline_diffs(false) end,
          -- With only one window there is nothing for vim itself to compare, and ]c would look for its
          -- changes instead of gitsigns'.
          diff_buf_win_enter = function(_, win) vim.wo[win].diff = false end,
        },
      }
      -- One window for ordinary changes as well, with gitsigns showing the old lines in it. setup()
      -- only accepts side-by-side layouts here, although the single window works.
      require("diffview.config").get_config().view.default.layout = "diff1_plain"
    end,
  },

  {
    "folke/which-key.nvim",
    opts = {
      win = {
        border = "rounded",
      },
    },
  },

  {
    "hrsh7th/nvim-cmp",
    opts = function(_, opts)
      -- nvim-cmp still draws its documentation popup with this function, which nvim 0.14 removes. This
      -- is the replacement nvim's deprecation notes give. It can go once nvim-cmp stops calling it.
      vim.lsp.util.stylize_markdown = function(bufnr, contents)
        vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, contents)
        vim.treesitter.start(bufnr, "markdown")
      end

      for _, source in ipairs(opts.sources) do
        if source.name == "nvim_lsp" then
          -- ty is only there for auto-imports (see configs/lspconfig.lua). Those are its items
          -- that carry an import edit; the rest would duplicate pyright's.
          source.entry_filter = function(entry)
            return entry.source.source.client.name ~= "ty" or entry.completion_item.additionalTextEdits ~= nil
          end
        end
      end
    end,
  },

  {
    "HiPhish/rainbow-delimiters.nvim",
    event = "User FilePost",
    init = function()
      vim.g.rainbow_delimiters = {
        whitelist = { "python" },
        highlight = { "PythonBracket1", "PythonBracket2", "PythonBracket3" },
        -- To show a diff inline, gitsigns keeps the whole old file in a hidden buffer and sets it up
        -- again after edits. Coloring its brackets each time froze typing for up to a second.
        condition = function(bufnr) return vim.bo[bufnr].buftype == "" end,
      }
    end,
  },
}
