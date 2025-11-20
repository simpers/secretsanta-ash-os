defmodule Repeated.ListByIds do
  @moduledoc """
  A DSL for creating a standard list of `:read` actions for listing things.
  """

  use Repeated.Utils.MacroHelpers

  @default_id_type Application.compile_env(:secret_santa, :default_id_type, :nanoid)
  @default_pagination_opts [
    countable: :by_default,
    default_limit: 10,
    offset?: true,
  ]

  @doc """
  Creates two new `:read` actions: `:list` and `:list_paginated`.
  """
  @spec list_by_ids(opts :: Keyword.t()) :: Macro.t()
  defmacro list_by_ids(opts \\ []) do
    opts = prew(opts, __CALLER__)

    pagination_opts = opts[:pagination] || @default_pagination_opts
    type = opts[:type] || :nanoid

    [
      list_block(:list_by_ids, type, :id, :ids),
      list_paginated_block(:list_paginated_by_ids, type, :id, :ids, pagination_opts),
    ]
  end

  @doc """
  Creates two new `:read` actions: `:list` and `:list_paginated`.
  """
  @spec list_by(key :: atom(), arg_name :: atom(), opts :: Keyword.t()) :: Macro.t()
  defmacro list_by(key, arg_name, opts \\ []) do
    opts = prew(opts, __CALLER__)

    pagination = opts[:pagination] || @default_pagination_opts
    type = opts[:type] || @default_id_type

    name = :"list_by_#{key}"
    name_paginated = :"list_paginated_by_#{key}"

    [
      list_block(name, type, key, arg_name),
      list_paginated_block(name_paginated, type, key, arg_name, pagination),
    ]
  end

  @doc false
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(_opts) do
    reqimp(__MODULE__)
  end

  # # #
  # ! Private functions
  # # #

  defp list_block(name, type, key, arg_name) do
    quote generated: true, location: :keep do
      read unquote(name) do
        primary? false

        argument unquote(arg_name), {:array, unquote(type)} do
          allow_nil? false
        end

        filter expr(^ref(unquote(key)) in ^arg(unquote(arg_name)))
      end
    end
  end

  defp list_paginated_block(name, type, key, arg_name, pagination_opts) do
    quote generated: true, location: :keep do
      read unquote(name) do
        primary? false

        pagination unquote(pagination_opts)

        argument unquote(arg_name), {:array, unquote(type)} do
          allow_nil? false
        end

        filter expr(^ref(unquote(key)) in ^arg(unquote(arg_name)))
      end
    end
  end
end
