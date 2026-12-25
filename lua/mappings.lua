require "nvchad.mappings"

local map = vim.keymap.set

-- jk leaves insert mode. Mapping "jk" itself would make nvim hold back every j to see if a k follows:
-- it shows up late, and completion doesn't open for words that start with j. So let the j through and
-- take it back when a k comes right after it.
local j_typed_at = 0
map("i", "j", function()
  j_typed_at = vim.uv.now()
  return "j"
end, { expr = true })
map("i", "k", function()
  local before_cursor = vim.api.nvim_get_current_line():sub(1, vim.fn.col "." - 1)
  if vim.uv.now() - j_typed_at > vim.o.timeoutlen or not vim.endswith(before_cursor, "j") then
    return "k"
  end
  -- <Esc> only drops the indent of an empty line if nothing was typed on it.
  return vim.api.nvim_get_current_line():match "^%s+j$" and '<Esc>"_0D' or "<BS><Esc>"
end, { expr = true })

map("n", ";", ":", { desc = "CMD enter command mode" })
-- Ghostty sends Alt+b for Cmd+b.
vim.keymap.del("n", "<C-n>")
map("n", "<A-b>", "<cmd>NvimTreeToggle<CR>", { desc = "nvimtree toggle window" })

-- Ghostty sends Alt+h for Cmd+j. NvChad's own mapping splits only the current window, so from the file
-- tree the terminal would be as narrow as the tree.
map({ "n", "t" }, "<A-h>", function()
  -- Closing a full-width split focuses the first window, not the one it was opened from.
  if vim.bo.filetype == "NvTerm_bosp" then
    vim.cmd.wincmd "p"
  end
  require("nvchad.term").toggle { pos = "bo sp", id = "htoggleTerm" }
end, { desc = "terminal toggle along the bottom" })

map("n", "<leader>fr", "<cmd>Telescope resume initial_mode=normal<CR>", { desc = "telescope resume last search" })

-- Live grep with the options and keys of VScope. They stay as set until nvim is closed.
local grep = { include = "", exclude = "", regex = false, case = false, word = false }

local function grep_title()
  local parts = { "Live Grep" }
  for _, option in ipairs { "regex", "case", "word" } do
    if grep[option] then
      table.insert(parts, "[" .. option .. "]")
    end
  end
  for _, filter in ipairs { "include", "exclude" } do
    if grep[filter] ~= "" then
      table.insert(parts, filter .. ": " .. grep[filter])
    end
  end
  return table.concat(parts, "  ")
end

-- rg doesn't take what people type here as it is: "src" would only match a file with that name. As in
-- VS Code, a plain path means that file or folder anywhere, and "./" in front ties it to the project's
-- own folder.
local function add_globs(command, filter, negate)
  -- Commas inside {a,b} belong to the glob.
  local text = filter:gsub("%b{}", function(braces) return (braces:gsub(",", "\0")) end)
  for path in vim.gsplit(text, ",") do
    path = vim.trim(path):gsub("%z", ","):gsub("/+$", "")
    local from_root = vim.startswith(path, "./")
    path = path:gsub("^%./", "")
    if path ~= "" and path ~= "." then
      local glob = negate .. (from_root and "/" or "**/") .. path
      if path:find "[*?%[{]" then
        table.insert(command, "--glob=" .. negate .. (from_root and "/" or "") .. path)
      else
        vim.list_extend(command, { "--glob=" .. glob, "--glob=" .. glob .. "/**" })
      end
    end
  end
end

map("n", "<leader>fw", function()
  require("telescope.builtin").live_grep {
    prompt_title = grep_title(),
    finder = require("telescope.finders").new_job(function(text)
      if text == "" then
        return nil
      end
      local command = vim.list_extend({}, require("telescope.config").values.vimgrep_arguments)
      table.insert(command, grep.case and "--case-sensitive" or "--ignore-case")
      if not grep.regex then
        table.insert(command, "--fixed-strings")
      end
      if grep.word then
        table.insert(command, "--word-regexp")
      end
      add_globs(command, grep.include, "")
      -- After the includes, because the last glob that matches a file decides.
      add_globs(command, grep.exclude, "!")
      return vim.list_extend(command, { "--", text })
    end, require("telescope.make_entry").gen_from_vimgrep {}, nil, vim.uv.cwd()),
    attach_mappings = function(_, map_key)
      local function key(lhs, change)
        map_key({ "i", "n" }, lhs, function(prompt_bufnr)
          change()
          local picker = require("telescope.actions.state").get_current_picker(prompt_bufnr)
          -- <leader>fr builds the window again from this one.
          picker.prompt_title = grep_title()
          picker.layout.prompt.border:change_title(picker.prompt_title)
          picker:refresh()
        end, { nowait = true })
      end
      for lhs, option in pairs { ["<C-r>"] = "regex", ["<C-c>"] = "case", ["<C-w>"] = "word" } do
        key(lhs, function() grep[option] = not grep[option] end)
      end
      for lhs, filter in pairs { ["<C-i>"] = "include", ["<C-e>"] = "exclude" } do
        key(lhs, function()
          grep[filter] = vim.fn.input {
            prompt = "Files to " .. filter .. " (comma-separated): ",
            default = grep[filter],
            cancelreturn = grep[filter],
          }
        end)
      end
      return true
    end,
  }
end, { desc = "telescope live grep" })

-- In a side-by-side diff, vim's own ]c and [c already do this.
map("n", "]c", function()
  if vim.wo.diff then
    vim.cmd.normal({ "]c", bang = true })
  else
    require("gitsigns").nav_hunk("next")
  end
end, { desc = "git next change" })
map("n", "[c", function()
  if vim.wo.diff then
    vim.cmd.normal({ "[c", bang = true })
  else
    require("gitsigns").nav_hunk("prev")
  end
end, { desc = "git previous change" })
