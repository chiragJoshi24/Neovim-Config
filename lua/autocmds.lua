require "nvchad.autocmds"

-- Used by queries/python/highlights.scm. Tree-sitter can only color whole nodes, but VS Code also
-- colors parts of them, such as the f of an f-string or the TODO in a comment. Without a match the
-- range is empty, so nothing gets colored.
vim.treesitter.query.add_directive("match-range!", function(match, _, bufnr, directive, metadata)
  local capture = directive[2]
  local node = match[capture][1]
  local row, col = node:start()
  local first, last = vim.treesitter.get_node_text(node, bufnr):find(directive[3])
  metadata[capture] = metadata[capture] or {}
  metadata[capture].range = first and { row, col + first - 1, row, col + last } or { row, col, row, col }
end, { force = true })
