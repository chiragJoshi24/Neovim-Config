; Replaces nvim-treesitter's Python query, whose captures group tokens differently from VS Code
; (it can't tell the "in" of a for loop from the operator, for example). The captures here follow
; the scopes of VS Code's own Python grammar. The language server's semantic tokens are drawn on
; top. Names it can't resolve get no token, and VS Code leaves those in the plain text color, so
; only names the grammar itself recognizes are colored here. Colors are in
; lua/configs/python_colors.lua.

(identifier) @punctuation

[ "." "," ":" ";" "->" "(" ")" "[" "]" "{" "}" ] @punctuation

[
  "-" "-=" ":=" "!=" "*" "**" "**=" "*=" "/" "//" "//=" "/=" "&" "&=" "%" "%=" "^" "^=" "+" "+="
  "<" "<<" "<<=" "<=" "<>" "=" "==" ">" ">=" ">>" ">>=" "@" "@=" "|" "|=" "~"
] @operator

[ "and" "in" "is" "not" "or" "is not" "not in" ] @keyword

[ "def" "class" "lambda" "async" "global" "nonlocal" "type" ] @keyword

[
  "import" "from" "as" "if" "elif" "else" "for" "while" "break" "continue" "try" "except" "finally"
  "raise" "return" "yield" "with" "assert" "pass" "del" "await" "match" "case"
] @keyword.control

(for_statement "in" @keyword.control)
(for_in_clause "in" @keyword.control)

; VS Code only treats "async" as a storage keyword in front of def.
(for_statement "async" @keyword.control)
(with_statement "async" @keyword.control)
(for_in_clause "async" @keyword.control)

[ (none) (true) (false) (ellipsis) ] @constant.builtin

[ (integer) (float) ] @number

(comment) @comment
((comment) @keyword (#match-range! @keyword "%f[%w_]TODO%f[^%w_]"))
((comment) @keyword (#match-range! @keyword "%f[%w_]FIXME%f[^%w_]"))
((comment) @keyword (#match-range! @keyword "%f[%w_]NOTE%f[^%w_]"))
((comment) @keyword (#match-range! @keyword "%f[%w_]XXX%f[^%w_]"))
((comment) @keyword (#match-range! @keyword "%f[%w_]HACK%f[^%w_]"))
((comment) @keyword (#match-range! @keyword "%f[%w_]BUG%f[^%w_]"))

(string) @string
(escape_sequence) @string.escape
(escape_interpolation) @string.escape

; Reset what is inside f-string braces, which would otherwise inherit the string color.
(interpolation) @punctuation
(interpolation expression: (string) @string)
(type_conversion) @keyword
(format_specifier) @keyword

; VS Code reads every lowercase r"" string as a regular expression.
((string (string_start) @_start) @string.regexp
  (#lua-match? @_start "^[bB]?r"))

; #match-range! is defined in lua/autocmds.lua. It narrows a capture to the text it matches.
((string_start) @string.prefix
  (#match-range! @string.prefix "%a+"))

((identifier) @function
  (#any-of? @function
    "__import__" "abs" "aiter" "all" "any" "anext" "ascii" "bin" "breakpoint" "callable" "chr"
    "compile" "copyright" "credits" "delattr" "dir" "divmod" "enumerate" "eval" "exec" "exit"
    "filter" "format" "getattr" "globals" "hasattr" "hash" "help" "hex" "id" "input" "isinstance"
    "issubclass" "iter" "len" "license" "locals" "map" "max" "memoryview" "min" "next" "oct" "open"
    "ord" "pow" "print" "quit" "range" "reload" "repr" "reversed" "round" "setattr" "sorted" "sum"
    "vars" "zip"))
((identifier) @type
  (#any-of? @type
    "bool" "bytearray" "bytes" "classmethod" "complex" "dict" "float" "frozenset" "int" "list"
    "object" "property" "set" "slice" "staticmethod" "str" "tuple" "type" "super"))
(attribute attribute: (identifier) @punctuation)

(function_definition name: (identifier) @function)
(class_definition name: (identifier) @type)
(class_definition superclasses: (argument_list (identifier) @type))

(parameters (identifier) @variable.parameter)
(parameters (_ . (identifier) @variable.parameter))
(lambda_parameters (identifier) @variable.parameter)
(lambda_parameters (_ . (identifier) @variable.parameter))

; Priority 130 puts the rest above semantic tokens (125 to 127), where the server disagrees with
; Pylance: it colors a variable or keyword argument that holds a function or class as one, such as
; "model = User" in a Meta class. Django's per-model exceptions are attributes to Pylance too.
((keyword_argument name: (identifier) @variable.parameter)
  (#set! priority 130))
((assignment left: (identifier) @variable.parameter)
  (#lua-match? @variable.parameter "^[%l_]")
  (#set! priority 130))
((assignment left: (identifier) @constant)
  (#lua-match? @constant "^[A-Z][A-Z0-9_]*$")
  (#set! priority 130))
((attribute attribute: (identifier) @variable.parameter)
  (#any-of? @variable.parameter "DoesNotExist" "MultipleObjectsReturned")
  (#set! priority 130))

; Django settings, which no server can resolve but our gd can (see lua/configs/lspconfig.lua).
((attribute object: (identifier) @_object attribute: (identifier) @constant)
  (#eq? @_object "settings")
  (#lua-match? @constant "^[A-Z][A-Z0-9_]*$")
  (#set! priority 130))

; The server also sends every decorator as "decorator", but Pylance colors the ones that are classes as
; classes.
(decorator "@" @function)
(decorator (attribute "." @function))
(decorator (call function: (attribute "." @function)))
((decorator (identifier) @type)
  (#any-of? @type "property" "classmethod" "staticmethod" "cached_property")
  (#set! priority 130))
