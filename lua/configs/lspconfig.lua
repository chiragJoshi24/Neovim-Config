require("nvchad.configs.lspconfig").defaults()

local servers = { "html", "cssls", "pyright" }
vim.lsp.enable(servers)

-- read :h vim.lsp.config for changing options of lsp servers

-- Point pyright to your conda environment
local conda_prefix = os.getenv("CONDA_PREFIX") or (os.getenv("HOME") .. "/miniconda3/envs/your_env_name")

vim.lsp.config("pyright", {
  settings = {
    python = {
      pythonPath = conda_prefix .. "/bin/python",
    },
    pyright = {
      disableOrganizeImports = false,
    },
    basePython = {},
  },
})
vim.diagnostic.config({
  signs = false,
  underline = false,
  virtual_text = false,
  update_in_insert = false,
})

-- Switch conda env inside nvim: :CondaEnv env_name
vim.api.nvim_create_user_command("CondaEnv", function(opts)
  local env_name = opts.args
  local home = os.getenv("HOME")
  local python_path = home .. "/miniconda3/envs/" .. env_name .. "/bin/python"

  if vim.fn.executable(python_path) == 0 then
    vim.notify("Python not found: " .. python_path, vim.log.levels.ERROR)
    return
  end

  vim.lsp.config("pyright", {
    settings = {
      python = {
        pythonPath = python_path,
      },
    },
  })

  -- Restart all pyright clients
  for _, client in pairs(vim.lsp.get_clients({ name = "pyright" })) do
    client:stop()
  end
  vim.defer_fn(function() vim.cmd("edit") end, 500)
  vim.notify("Switched to conda env: " .. env_name)
end, { nargs = 1 })
