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
      }
    end,
  },
}
