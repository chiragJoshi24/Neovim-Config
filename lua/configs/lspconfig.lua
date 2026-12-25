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
--   ty            auto-imports, diagnostics, and the colors until basedpyright's are ready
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

-- basedpyright can only color a whole file at once, which takes 3 to 5 seconds for the first large one.
-- ty needs about 0.1 seconds and picks the same color for most names, so its colors are shown until
-- basedpyright's arrive. They are requested once instead of through nvim's own semantic tokens, which
-- would ask ty again after every edit and can't be turned off for one server in one buffer.
local ty_legend
local ty_colors = vim.api.nvim_create_namespace("ty_colors")

local function color_with_ty(client, bufnr)
  local replaced = false
  -- Only basedpyright's tokens trigger this event, because ty doesn't go through nvim's.
  vim.api.nvim_create_autocmd("LspTokenUpdate", {
    buffer = bufnr,
    once = true,
    callback = function()
      replaced = true
      -- The event fires in the middle of a redraw.
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(bufnr) then
          vim.api.nvim_buf_clear_namespace(bufnr, ty_colors, 0, -1)
        end
      end)
    end,
  })

  local version = vim.lsp.util.buf_versions[bufnr]
  local params = { textDocument = vim.lsp.util.make_text_document_params(bufnr) }
  client:request("textDocument/semanticTokens/full", params, function(_, result)
    -- After an edit the positions no longer line up.
    if not result or replaced or vim.lsp.util.buf_versions[bufnr] ~= version then
      return
    end

    local colors = require "configs.python_colors"
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local data = result.data
    local row, col = 0, 0
    -- Five numbers per token, with positions relative to the previous token.
    for i = 1, #data, 5 do
      col = data[i] == 0 and col + data[i + 1] or data[i + 1]
      row = row + data[i]
      local type = ty_legend.tokenTypes[data[i + 3] + 1]
      -- ty also reports strings and numbers, which tree-sitter already colors in more detail.
      if colors["@lsp.type." .. type .. ".python"] then
        local group = "@lsp.type." .. type .. ".python"
        for bit_index, modifier in ipairs(ty_legend.tokenModifiers) do
          local typemod = "@lsp.typemod." .. type .. "." .. modifier .. ".python"
          if colors[typemod] and bit.band(data[i + 4], bit.lshift(1, bit_index - 1)) ~= 0 then
            group = typemod
          end
        end
        local encoding = client.offset_encoding
        vim.api.nvim_buf_set_extmark(bufnr, ty_colors, row, vim.str_byteindex(lines[row + 1], encoding, col), {
          end_col = vim.str_byteindex(lines[row + 1], encoding, col + data[i + 2]),
          hl_group = group,
          priority = vim.hl.priorities.semantic_tokens - 1,
        })
      end
    end
  end, bufnr)
end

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
  on_attach = color_with_ty,
  on_init = function(client)
    local caps = client.server_capabilities
    ty_legend = caps.semanticTokensProvider.legend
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

-- Where the Django setting under the cursor is assigned, or nothing if it isn't on "settings.NAME".
-- Django loads the settings module by name at runtime, and django-split-settings then joins more
-- files into it, so to a language server settings.NAME could be anything. This looks for the
-- assignments in all files of the settings package instead, whichever environment they are for.
local function django_setting_definitions(name)
  local column = vim.api.nvim_win_get_cursor(0)[2]
  local before_name = vim.api.nvim_get_current_line():sub(1, column):match("^(.-)[%w_]*$")
  local root = vim.fs.root(0, "manage.py")
  if not root or not name:match("^%u[%u%d_]*$") or not before_name:match("%f[%w_]settings%.$") then
    return {}
  end

  local module = vim.env.DJANGO_SETTINGS_MODULE
    or vim.fn.readblob(root .. "/manage.py"):match("DJANGO_SETTINGS_MODULE['\"]%s*,%s*['\"]([%w_.]+)")
  if not module then
    return {}
  end
  local path = vim.fs.joinpath(root, (module:gsub("%.", "/")))
  local files = vim.fn.isdirectory(path) == 1 and vim.fn.globpath(path, "**/*.py", true, true) or { path .. ".py" }

  local assignments = vim.treesitter.query.parse("python", [[
    (assignment left: [(identifier) @name (pattern_list (identifier) @name)])
    (augmented_assignment left: (identifier) @name)
  ]])
  local items = {}
  for _, file in ipairs(files) do
    local source = vim.fn.filereadable(file) == 1 and vim.fn.readblob(file) or ""
    if source:find(name, 1, true) then
      local tree = vim.treesitter.get_string_parser(source, "python"):parse()[1]
      for _, node in assignments:iter_captures(tree:root(), source) do
        if vim.treesitter.get_node_text(node, source) == name then
          local row, col = node:start()
          local text = vim.split(source, "\n")[row + 1]
          table.insert(items, { filename = file, lnum = row + 1, col = col + 1, text = vim.trim(text) })
        end
      end
    end
  end
  return items
end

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

  local function jump_or_pick(prompt_title, list)
    if #list.items == 1 then
      jump(list.title, list.items[1])
      return
    end
    vim.fn.setqflist({}, " ", { title = list.title, items = list.items })
    require("telescope.builtin").quickfix({
      prompt_title = prompt_title,
      -- There is nothing to type here, so one Enter is enough to open an entry.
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

  local setting_definitions = django_setting_definitions(tagname)
  if #setting_definitions > 0 then
    jump_or_pick("Setting definitions", { title = tagname, items = setting_definitions })
    return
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
          vim.lsp.buf.references({ includeDeclaration = false }, {
            on_list = function(callsites)
              jump_or_pick("Callsites", callsites)
            end,
          })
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
