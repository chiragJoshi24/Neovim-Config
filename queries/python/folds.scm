; Replaces nvim-treesitter's folds, which take an if with all of its elif and else as one fold. zc on the
; elif then closed the if above it. As in VS Code, each part folds by itself here.

; Two captures make one fold, from the start of the first to the end of the second.
(if_statement "if" @fold consequence: (block) @fold)
(for_statement "for" @fold body: (block) @fold)
(while_statement "while" @fold body: (block) @fold)
(try_statement "try" @fold body: (block) @fold)

[
  (elif_clause)
  (else_clause)
  (except_clause)
  (finally_clause)
  (case_clause)

  ; The rest is the same as in nvim-treesitter.
  (function_definition)
  (class_definition)
  (with_statement)
  (match_statement)
  (import_from_statement)
  (parameters)
  (argument_list)
  (parenthesized_expression)
  (generator_expression)
  (list_comprehension)
  (set_comprehension)
  (dictionary_comprehension)
  (tuple)
  (list)
  (set)
  (dictionary)
  (string)
] @fold

[
  (import_statement)
  (import_from_statement)
]+ @fold
