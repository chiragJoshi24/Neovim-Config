-- VS Code's Dark Modern colors for Python, as Pylance shows them. Every group ends in .python, so
-- other languages keep the normal theme. The @lsp groups are basedpyright's semantic tokens, the
-- others come from queries/python/highlights.scm.
local text = { fg = "#cccccc" }
local operator = { fg = "#d4d4d4" }
local variable = { fg = "#9cdcfe" }
local constant = { fg = "#4fc1ff" }
local func = { fg = "#dcdcaa" }
local type = { fg = "#4ec9b0" }
local keyword = { fg = "#569cd6" }

return {
  ["@variable.parameter.python"] = variable,
  ["@punctuation.python"] = text,
  ["@operator.python"] = operator,
  ["@keyword.python"] = keyword,
  ["@keyword.control.python"] = { fg = "#c586c0" },
  ["@constant.python"] = constant,
  ["@constant.builtin.python"] = keyword,
  ["@number.python"] = { fg = "#b5cea8" },
  ["@comment.python"] = { fg = "#6a9955" },
  ["@string.python"] = { fg = "#ce9178" },
  ["@string.escape.python"] = { fg = "#d7ba7d" },
  ["@string.prefix.python"] = keyword,
  ["@string.regexp.python"] = { fg = "#d16969" },
  ["@function.python"] = func,
  ["@type.python"] = type,

  ["@lsp.type.namespace.python"] = type,
  ["@lsp.type.type.python"] = type,
  ["@lsp.type.class.python"] = type,
  ["@lsp.type.enum.python"] = type,
  ["@lsp.type.typeParameter.python"] = type,
  ["@lsp.type.parameter.python"] = variable,
  ["@lsp.type.selfParameter.python"] = variable,
  ["@lsp.type.clsParameter.python"] = variable,
  ["@lsp.type.variable.python"] = variable,
  ["@lsp.type.property.python"] = variable,
  ["@lsp.typemod.variable.readonly.python"] = constant,
  ["@lsp.type.enumMember.python"] = constant,
  ["@lsp.type.function.python"] = func,
  ["@lsp.type.method.python"] = func,
  ["@lsp.type.decorator.python"] = func,

  PythonBracket1 = { fg = "#ffd700" },
  PythonBracket2 = { fg = "#da70d6" },
  PythonBracket3 = { fg = "#179fff" },
}
