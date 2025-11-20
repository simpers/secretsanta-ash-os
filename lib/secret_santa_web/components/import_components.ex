defmodule SecretSantaWeb.ImportComponents do
  @moduledoc """
  A way to automatically import the desired component modules
  with one `use`-statement
  """

  use Repeated.Utils.MacroHelpers

  alias SecretSantaWeb.ButtonComponents
  alias SecretSantaWeb.CoreComponents

  @default_quote_opts default_quote_opts()

  @doc """
  Creates a `Phoenix.Component` module
  """
  defmacro __using__(atom) when is_atom(atom) do
    quote_p([atom], __CALLER__)
  end

  defmacro __using__(opts) do
    quote_p(opts, __CALLER__)
  end

  # # #
  # ! Private functions
  # # #

  defp map_include(key) when is_atom(key),
    do: map_include({key, []})

  defp map_include({key, opts}),
    do: {key, opts}

  defp resolve_block({key, opts}) do
    quote(
      @default_quote_opts,
      do: import(unquote(resolve_module(key)), unquote(opts))
    )
  end

  defp resolve_module(:button), do: ButtonComponents
  defp resolve_module(:buttons), do: ButtonComponents
  defp resolve_module(:core), do: CoreComponents

  defp quote_p(opts, caller) do
    opts = prew(opts, caller)

    if not Enum.empty?(opts) and caller.module == CoreComponents do
      raise CompileError,
        message: """
        #{CoreComponents} is not allowed to include other component modules due to
        possibly causing a dependency cycle!
        """
    end

    opts
    |> Stream.map(&map_include/1)
    |> Stream.map(&resolve_block/1)
    |> Stream.reject(&is_nil/1)
    |> Enum.into([])
  end
end
