defmodule SecretSanta.Resource do
  @moduledoc """
  A wrapper for `Ash.Resource` which enforces some standard stuff.
  """

  @doc """
  Declares an `SecretSanta.Resource`, which is an `Ash.Resource`
  with project-wide conventions and defaults enforced.
  """
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(opts) do
    opts = set_defaults(opts)

    quote generated: true, location: :keep do
      use Ash.Resource, unquote(opts)

      use Repeated.GetBy
      use Repeated.GetById
      use Repeated.NanoId
      use Repeated.ListActions
      use Repeated.ListByIds
      use Repeated.SoftDelete
      use Repeated.Timestamps

      use SecretSanta.Utils.PolicyHelpers

      alias SecretSanta.Repo
    end
  end

  # # #
  # ! private functions
  # # #

  @spec set_defaults(opts :: Keyword.t()) :: Keyword.t()
  defp set_defaults(opts) do
    {add_docs?, opts} = Keyword.pop(opts, :skip_docs?, false)

    opts = maybe_docs_extension(opts, not add_docs?)

    opts
    |> Keyword.put_new(:data_layer, AshPostgres.DataLayer)
  end

  defp maybe_docs_extension(opts, false), do: opts

  defp maybe_docs_extension(opts, true) do
    current_extensions = Keyword.get(opts, :extensions, [])

    extensions =
      [Ash.Docs.Extension | current_extensions]
      |> Enum.uniq()

    opts
    |> Keyword.put(:extensions, extensions)
  end
end
