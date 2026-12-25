require("nvchad.configs.lspconfig").defaults()

-- nvim offers this for its own completion, but nvim-cmp ignores it. pyright then leaves out what it
-- needs to look up an item's documentation, so the popup stays empty.
vim.lsp.config("*", {
  capabilities = { textDocument = { completion = { completionList = { applyKindSupport = false } } } },
})

local function project_venv(root_dir)
  local python = root_dir
    and vim.fs.find({ ".venv/bin/python", "venv/bin/python" }, { path = root_dir, upward = true })[1]
  return python and vim.fs.dirname(vim.fs.dirname(python))
end

-- Three servers share the work, because pyright runs everything on one thread and starts over after
-- each edit. In a 14,000 line file, colors and diagnostics then held up completion, hover and gd for
-- about 4 seconds. Pylance does that work on other threads, here it goes to other processes:
--   pyright       everything you wait for: completion, hover, gd, references, rename
--   basedpyright  semantic tokens only, which pyright leaves to Pylance. The Python colors need them.
--                 It isn't used for the rest because it takes seconds to list the names in scope.
--   ty            auto-imports and diagnostics
local analysis = {
  typeCheckingMode = "off",
  autoImportCompletions = false,
  -- Django builds things like Model.objects at runtime, so without stubs every queryset and model
  -- instance is untyped and gets no completion. Pylance bundles such stubs, pyright doesn't. The
  -- README has the install command.
  stubPath = vim.fn.stdpath("data") .. "/python-stubs",
}

local function use_project_venv(_, config)
  local venv = project_venv(config.root_dir)
  -- Without a project venv, pythonPath stays unset and the server uses the python on PATH, which is
  -- the right one when a venv was activated before starting nvim.
  config.settings.python.pythonPath = venv and venv .. "/bin/python"
end

-- Both only check a file when asked to, so not registering the request keeps them from doing it.
local without_diagnostics = {
  ["client/registerCapability"] = function(err, params, ctx)
    params.registrations = vim.tbl_filter(function(registration)
      return registration.method ~= "textDocument/diagnostic"
    end, params.registrations)
    return vim.lsp.handlers["client/registerCapability"](err, params, ctx)
  end,
}

vim.lsp.config("pyright", {
  settings = { python = { analysis = analysis } },
  before_init = use_project_venv,
  handlers = without_diagnostics,
})

vim.lsp.config("basedpyright", {
  settings = { python = {}, basedpyright = { analysis = analysis } },
  before_init = use_project_venv,
  handlers = without_diagnostics,
  -- Also replaces NvChad's default on_init, which turns semantic tokens off.
  on_init = function(client)
    local caps = client.server_capabilities
    client.server_capabilities = {
      positionEncoding = caps.positionEncoding,
      textDocumentSync = caps.textDocumentSync,
      semanticTokensProvider = caps.semanticTokensProvider,
    }
  end,
})

-- pyright only offers auto-imports from files it has already loaded, so most of the venv is missing.
-- ty indexes all of it. pyright stays in charge of other completions because it infers the return
-- types of unannotated functions, which ty reports as Unknown. The completion side of this split is
-- the nvim-cmp entry_filter in plugins/init.lua.
vim.lsp.config("ty", {
  settings = {
    ty = {
      configuration = {
        -- ty only offers an import action on an undefined name that it reported itself.
        rules = { all = "ignore", ["unresolved-reference"] = "warn", ["unresolved-import"] = "warn" },
      },
    },
  },
  before_init = function(_, config)
    local venv = project_venv(config.root_dir)
    if venv then
      config.settings.ty.configuration.environment = { python = venv }
    end
  end,
  on_init = function(client)
    local caps = client.server_capabilities
    client.server_capabilities = {
      positionEncoding = caps.positionEncoding,
      textDocumentSync = caps.textDocumentSync,
      completionProvider = caps.completionProvider,
      codeActionProvider = caps.codeActionProvider,
      diagnosticProvider = caps.diagnosticProvider,
    }
  end,
})

vim.diagnostic.config({
  signs = false,
  underline = false,
  virtual_text = false,
  update_in_insert = false,
})

-- pyright returns every overload and conditional definition of a symbol, and nvim opens the
-- quickfix pane whenever there is more than one result. Always jump to a single one instead:
-- real source if there is any, otherwise a stub. Among several, take the last, because the
-- implementation follows its @overload signatures and a later def replaces an earlier one.
--
-- On the definition itself there is nowhere to jump, so list the callsites, as VS Code does.
local function goto_python_definition()
  local win = vim.api.nvim_get_current_win()
  local from = vim.fn.getpos(".")
  from[1] = vim.api.nvim_get_current_buf()
  local tagname = vim.fn.expand("<cword>")

  local function jump(title, item)
    -- on_list replaces nvim's own jump, which is what normally makes <C-t> go back.
    vim.fn.settagstack(win, { items = { { tagname = tagname, from = from } } }, "t")
    vim.fn.setqflist({}, " ", { title = title, items = { item } })
    vim.cmd.cfirst()
    vim.cmd("normal! zz")
  end

  local function show_callsites(list)
    if #list.items == 1 then
      jump(list.title, list.items[1])
      return
    end
    vim.fn.setqflist({}, " ", { title = list.title, items = list.items })
    require("telescope.builtin").quickfix({
      prompt_title = "Callsites",
      -- There is nothing to type here, so one Enter is enough to open a callsite.
      initial_mode = "normal",
      push_tagstack_on_edit = true,
      attach_mappings = function()
        require("telescope.actions").select_default:enhance({
          post = function()
            vim.cmd("normal! zz")
          end,
        })
        return true
      end,
    })
  end

  vim.lsp.buf.definition({
    on_list = function(list)
      local target = list.items[#list.items]
      for _, item in ipairs(list.items) do
        local on_definition = item.lnum == from[2]
          and item.col <= from[3]
          and from[3] < item.end_col
          and vim.fn.bufnr(item.filename) == from[1]
        if on_definition then
          vim.lsp.buf.references({ includeDeclaration = false }, { on_list = show_callsites })
          return
        end

        if not vim.endswith(item.filename, ".pyi") then
          target = item
        end
      end
      jump(list.title, target)
    end,
  })
end

-- Has to be registered after defaults(), whose own LspAttach autocmd maps gd first.
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    -- With transparency on, a popup without a border can't be told apart from the code behind it.
    vim.keymap.set("n", "K", function()
      vim.lsp.buf.hover({ border = "rounded" })
    end, { buffer = args.buf, desc = "LSP Hover" })
    vim.keymap.set({ "i", "s" }, "<C-s>", function()
      vim.lsp.buf.signature_help({ border = "rounded" })
    end, { buffer = args.buf, desc = "LSP Signature help" })

    -- Not only for pyright: NvChad maps its own gd again for every server that attaches.
    if vim.bo[args.buf].filetype == "python" then
      vim.keymap.set("n", "gd", goto_python_definition, { buffer = args.buf, desc = "LSP Go to definition" })
    end
  end,
})

-- Has to stay last. NvChad loads this file once a buffer is already open, and enable() starts
-- the servers for that buffer immediately. Any vim.lsp.config() after it would miss the first
-- file, which then runs without its venv.
vim.lsp.enable({ "html", "cssls", "pyright", "basedpyright", "ty" })
