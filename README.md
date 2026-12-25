# Neovim Config

My Neovim setup, built on [NvChad](https://nvchad.com/) v2.5 and managed with [lazy.nvim](https://github.com/folke/lazy.nvim). It is mostly set up for Python, with HTML, CSS and Lua support.

## What's different from stock NvChad

- **Theme:** `carbonfox`, with a transparent background so the terminal's own shows through. Python uses VS Code's Dark Modern colors instead, as Pylance shows them.
- **Line numbers:** relative, with the absolute number on the current line
- **Cursor:** a block in every mode, insert included
- **File tree:** uses VS Code's file icon colors, opens on the right (full screen for `nvim .`), and follows the working directory
- **Search:** Telescope sorts with the native `fzf` extension and truncates long paths
- **Git:** inline blame on the current line after 300 ms
- **Python:** set up to be close to VS Code's Pylance, using the project's virtual environment (see below)
- **Diagnostics:** signs, underlines and virtual text are all off. Press `<leader>ds` to list them.

## Requirements

- Neovim 0.12 or later
- `git`, `make`, `curl`, `tar` and a C compiler
- [`tree-sitter` CLI](https://github.com/tree-sitter/tree-sitter/blob/master/crates/cli/README.md) 0.26.1 or later, to build the parsers
- [ripgrep](https://github.com/BurntSushi/ripgrep), for live grep
- Node.js and npm, for the HTML and CSS language servers
- A [Nerd Font](https://www.nerdfonts.com/) set in your terminal, for icons

## Install

Back up any existing config first:

```sh
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.local/share/nvim ~/.local/share/nvim.bak
```

Then clone and start Neovim. Plugins install on first launch.

```sh
git clone https://github.com/chiragJoshi24/Neovim-Config.git ~/.config/nvim
nvim
```

Once that finishes, install the parsers, language servers and formatter from inside Neovim:

```vim
:TSInstallAll
:MasonInstall pyright basedpyright ty html-lsp css-lsp lua-language-server stylua
```

For Django projects, also install the type stubs. Without them there is no completion on models and querysets:

```sh
python3 -m pip install --no-deps --target ~/.local/share/nvim/python-stubs django-stubs djangorestframework-stubs
perl -pi -e 's/^(class Model\(.*)/$1\n    objects: ClassVar[Manager[Self]]/' ~/.local/share/nvim/python-stubs/django-stubs/db/models/base.pyi
```

The second command makes models with their own manager (`objects = SomeManager()`) keep their type, as Pylance's stubs do. Otherwise `gd` and completion don't work on what their queries return. Run both again when updating the stubs.

## Keymaps

The leader key is `Space`. `jk`, `;`, `Cmd+B`, `Cmd+J`, the live grep options, `<leader>fr`, `<leader>gd`, `<leader>gq`, `]c` and `[c` are mine; the rest are the NvChad defaults I'd point a new user to. `<leader>ch` opens the full cheatsheet.

| Key | Mode | Action |
| --- | --- | --- |
| `jk` | Insert | Leave insert mode |
| `;` | Normal | Open the command line |
| `Cmd+B` / `<leader>e` | Normal | Toggle / focus the file tree. `Cmd+B` needs `keybind = cmd+b=text:\x1bb` in Ghostty; elsewhere it is `<A-b>` |
| `<leader>ff` | Normal | Find files |
| `<leader>fw` | Normal | Live grep |
| `Ctrl+R` / `Ctrl+C` / `Ctrl+W` | In live grep | Regex / match case / whole word |
| `Ctrl+I` / `Ctrl+E` | In live grep | Files to include / exclude, comma-separated: `src, *.py`. `./src` is only the one in the project's own folder |
| `<leader>fr` | Normal | Resume the last search |
| `<leader>fb` | Normal | Find open buffers |
| `<Tab>` / `<S-Tab>` | Normal | Next / previous buffer |
| `<leader>x` | Normal | Close buffer |
| `<leader>gt` | Normal | Git status |
| `<leader>gd` / `<leader>gq` | Normal | Open / close the Git view: conflicts, changes and staged files on the right, the diff inline. `s` stages or unstages, `g?` lists its keys |
| `]c` / `[c` | Normal | Next / previous uncommitted change |
| `]x` / `[x` | Normal, in the Git view | Next / previous conflict, across all files |
| `<leader>co` / `<leader>ct` / `<leader>cb` | Normal, in the Git view | Accept the current / incoming / both sides of the conflict under the cursor |
| `<leader>cO` / `<leader>cT` / `<leader>cB` | Normal, in the Git view | The same for every conflict in the file |
| `gd` | Normal | Go to definition; in Python, list the callsites when already on it |
| `<leader>ra` | Normal | Rename symbol |
| `K` | Normal | Show documentation |
| `grr` | Normal | List references |
| `gra` | Normal, Visual | Code actions, such as adding an import |
| `<leader>ds` | Normal | List diagnostics |
| `<leader>fm` | Normal, Visual | Format |
| `za` | Normal | Open / close the fold under the cursor (`zM` / `zR` for all). Files open unfolded |
| `<leader>/` | Normal, Visual | Toggle comment |
| `<A-h>` (`Cmd+J`) | Normal, Terminal | Toggle terminal along the bottom |
| `<A-i>` | Normal, Terminal | Toggle floating terminal |
| `<leader>th` | Normal | Pick a theme |

In Telescope, the first `Enter` ends typing, so `j` and `k` move through the results, and the second opens one.

Formatting is manual; there is no format on save.

## Python

Three language servers split the work, so that slow jobs never hold up the ones you wait for:

- **pyright** does completion, go to definition, hover, rename and references.
- **basedpyright**, a pyright fork, only does the type-based colors. In very long files, new names can take a few seconds to get theirs.
- **ty** does diagnostics (undefined names, failed imports and syntax errors) and auto-imports from the whole virtual environment. Accept one in the completion menu to add the import, or press `gra` on an undefined name. It also colors a file as it opens, until basedpyright's colors are ready.

`gd` on a Django setting (`settings.NAME`) goes to where your project assigns it, or lists the places when there are several, such as one per environment. It searches the package that `DJANGO_SETTINGS_MODULE` names, in the environment or in `manage.py`, so it also works with django-split-settings. These names are colored as constants.

`gd` also follows an import path in a string, such as `'users.backends.EmailAuthentication'` in `AUTHENTICATION_BACKENDS` or `'users.urls'` in `include()`. On the last part it goes to the class or function, on an earlier part to that module. Django's names for models work too: `'users.User'`, `'auth.Group'` from an installed package (found through `INSTALLED_APPS` and the `label` in the package's `apps.py`), and `'User'` inside the same app. A file path, such as `'components/common.py'`, opens that file if it exists next to the current one or in the project root.

As in VS Code, a name in color is one `gd` can follow, and a plain white one isn't. Keyword arguments are the exception: they are always colored.

All three look for `.venv` or `venv` in the project root, then in each parent folder. If there is none, they use the `python` on your `PATH`. After creating a new one, restart Neovim.

In Python files, `gd` goes to the real source when it is available and to the type stub when it isn't. It never asks you to choose between definitions. On the definition itself, it lists the callsites in Telescope, or jumps straight there if there is only one.

## Layout

```
init.lua                  Bootstraps lazy.nvim and loads everything else
lazy-lock.json            Pinned plugin versions
lua/
├── chadrc.lua            Theme and NvChad UI options
├── options.lua           Editor options
├── mappings.lua          Custom keymaps
├── autocmds.lua          Autocommands (NvChad defaults)
├── plugins/init.lua      Plugins and overrides
└── configs/
    ├── python_colors.lua VS Code colors for Python
    ├── lazy.lua          lazy.nvim settings
    ├── lspconfig.lua     Language servers, diagnostics, Python gd
    └── conform.lua       Formatters
queries/python/           Python colors that follow VS Code's grammar, and folds
```

## Updating

After changing colors outside Neovim, rebuild the theme cache with `:lua require("base46").load_all_highlights()`.

`:Lazy sync` updates plugins and rewrites `lazy-lock.json`. `:Lazy restore` goes back to the pinned versions.
