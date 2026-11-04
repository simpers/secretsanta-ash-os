[
  autofix?: true,
  color: true,
  dry: false,
  verbose: true,
  inputs: [
    "mix.exs",
    ".iex.exs",
    ".formatter.exs",
    "{config,lib,test}/**/*.{ex,exs}",
  ],
  formatters: [
    Fixer.CliFormatter,
  ],
  tasks: [
    {Fixer.Task.AliasExpansion, []},
    {Fixer.Task.AliasOrder, []},
    {Fixer.Task.ParameterPatternMatching, []},
  ],
]
