defmodule Repeated.Utils.MacroHelpers do
  @moduledoc """
  Helper functions for processing macro arguments
  """

  @default_quote_opts generated: true, location: :keep

  @doc """
  Returns the project's default `opts` meant to be used in
  a `quote/2` block
  """
  def default_quote_opts(args \\ []) do
    Keyword.merge(@default_quote_opts, args)
  end

  @doc """
  Performs a prewalk, expanding completely, merging the result with `default`, which
  defaults to `[allow_nil?: false, public?: true]`.
  """
  def prew(opts, caller, default \\ [], fun \\ &Macro.expand/2) do
    default
    |> Keyword.merge(opts |> Macro.prewalk(&fun.(&1, caller)))
  end

  @doc "Performs a prewalk, expanding once"
  def prew_once(opts, caller, default \\ []) do
    prew(opts, caller, default, &Macro.expand_once/2)
  end

  @doc false
  def reqimp(module) do
    quote @default_quote_opts do
      require unquote(module)
      import unquote(module)
    end
  end

  @doc false
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(_opts) do
    reqimp(__MODULE__)
  end
end
