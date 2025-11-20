defmodule SecretSantaTest.CaseHelpers do
  @moduledoc false

  import SecretSantaGenerator.Common

  import SecretSantaGenerator.AccountsGenerator

  alias Ecto.Adapters.SQL.Sandbox, as: SqlSandbox

  @doc """
  Parses the test context to generate any pre-requisite data
  """
  def setup(ctx) do
    handle_tags(ctx)
  end

  @doc """
  Runs the setup steps required to run a Channel test
  """
  def setup_channel_case(ctx) do
    setup_sandbox(ctx)
  end

  @doc """
  Runs the setup steps required to run a Conn test
  """
  def setup_conn_case(ctx) do
    :ok = setup_sandbox(ctx)

    with {:ok, test_ctx} <- setup(ctx) do
      conn = Phoenix.ConnTest.build_conn()
      {:ok, Keyword.merge(test_ctx, conn: conn)}
    end
  end

  @doc """
  Runs the setup steps required to run a Data test
  """
  def setup_data_case(ctx) do
    :ok = setup_sandbox(ctx)

    setup(ctx)
  end

  @doc """
  Sets up the `repo` in a sandbox mode
  """
  def setup_sandbox(ctx, repo \\ Lpe.Repo) do
    pid = SqlSandbox.start_owner!(repo, shared: not ctx[:async])
    ExUnit.Callbacks.on_exit(fn -> SqlSandbox.stop_owner(pid) end)
  end

  # # #
  # ! Private functions
  # # #

  @spec handle_tags(ctx :: map(), test_ctx :: Keyword.t()) :: {:ok, Keyword.t()} | {:error, any()}
  defp handle_tags(ctx, test_ctx \\ [])

  defp handle_tags(ctx, test_ctx) do
    test_ctx = Enum.reduce(ctx, test_ctx, fn {k, v}, acc -> handle_tag(acc, k, v) end)

    Enum.into(test_ctx, %{})
  end

  @account_tags ~w(account accounts)a
  @group_tags ~w(group groups)a
  @lead ~w(lead?)a

  @resource_tags [
                   @account_tags,
                   @group_tags,
                   @lead,
                 ]
                 |> List.flatten()
  @requires_action [@account_tags]
                   |> List.flatten()

  defp handle_tag(test_ctx, tag, true) do
    handle_tag(test_ctx, tag, [])
  end

  defp handle_tag(test_ctx, tag, opts) when tag in @resource_tags do
    action = g(opts, :action, nil)

    if tag in @requires_action and is_nil(action) do
      raise RuntimeError, message: "the tag `#{inspect(tag)}`, `:action` is required!"
    end

    changeset? = g(opts, :changeset?, false)
    count = g(opts, :count, 1)
    gen_opts = g(opts, :opts)

    fun =
      cond do
        changeset? -> &take_changesets(&1, count)
        true -> &generate_many(&1, count)
      end

    generator =
      cond do
        tag in @account_tags -> account(action, gen_opts)
        tag in @group_tags -> group(gen_opts)
        tag in @registered -> fully_registered_account(g(opts, :account), g(opts, :profile))
        true -> nil
      end

    values =
      {generator, tag}
      |> case do
        {nil, _} -> nil
        {generator, :registered_actor} -> fun.(generator) |> Enum.map(&flip_account_to_actor/1)
        {generator, _} -> fun.(generator)
      end

    Keyword.put(test_ctx, tag_to_ctx_key(tag), values)
  end

  defp handle_tag(test_ctx, _k, _v) do
    test_ctx
  end

  defp g(opts, key, default \\ []) do
    Keyword.get(opts, key, default)
  end

  defp tag_to_ctx_key(tag) when tag in @account_tags, do: :accounts
  defp tag_to_ctx_key(tag) when tag in @registered, do: :actors
end
