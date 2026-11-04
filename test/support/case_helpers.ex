defmodule SecretSantaTest.CaseHelpers do
  @moduledoc false

  import SecretSantaGenerator.Common

  import SecretSantaGenerator.AccountsGenerator
  import SecretSantaGenerator.GroupsGenerator

  import SecretSantaGenerator.UsersGenerator,
    only: [
      user_profile: 1,
    ]

  import SecretSantaGenerator.Inputs,
    only: [
      user_profile_input: 0,
    ]

  alias Ecto.Adapters.SQL.Sandbox, as: SqlSandbox

  alias SecretSanta.Actors
  alias SecretSanta.Groups

  @account_tags ~w(account accounts)a
  @group_tags ~w(group? group groups)a
  @guest_tags ~w(guests)a
  @lead_tags ~w(lead? lead)a
  @people_tags ~w(people)a

  @resource_tags [
                   @account_tags,
                   @group_tags,
                   @guest_tags,
                   @lead_tags,
                   @people_tags,
                 ]
                 |> List.flatten()
  @requires_action [@account_tags]
                   |> List.flatten()

  @doc """
  Parses the test context to generate any pre-requisite data
  """
  def setup(ctx) do
    ctx
    |> Map.take(@resource_tags)
    |> Enum.into([])
    |> resolve_deps()
    |> handle_tags()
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

    ctx
    |> setup()
    |> Map.put(:conn, Phoenix.ConnTest.build_conn())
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
  def setup_sandbox(ctx, repo \\ SecretSanta.Repo) do
    pid = SqlSandbox.start_owner!(repo, shared: not ctx[:async])
    ExUnit.Callbacks.on_exit(fn -> SqlSandbox.stop_owner(pid) end)
  end

  # # #
  # ! Private functions
  # # #

  @spec handle_tags(tags :: Keyword.t(), test_ctx :: map()) :: map()
  defp handle_tags(tags, test_ctx \\ %{})

  defp handle_tags(tags, test_ctx) do
    tags
    |> Enum.reduce(%{test_ctx: test_ctx, tags: tags}, fn {k, v}, acc ->
      handle_tag(acc, k, v)
    end)
    |> Map.get(:test_ctx)
  end

  defp handle_tag(acc, tag, int) when is_integer(int) do
    handle_tag(acc, tag, count: int)
  end

  defp handle_tag(acc, tag, opts)
       when tag in @resource_tags and is_list(opts) do
    action = g(opts, :action, nil)

    if tag in @requires_action and is_nil(action) do
      raise RuntimeError, message: "the tag `#{inspect(tag)}`, `:action` is required!"
    end

    changeset? = g(opts, :changeset?, false)
    count = g(opts, :count, 1)
    gen_opts = g(opts, :opts)

    fun =
      cond do
        changeset? -> &take(&1, count)
        true -> &gen(&1, count)
      end

    generator =
      cond do
        tag in @account_tags ->
          account(action, gen_opts)

        tag in @group_tags ->
          gen_opts
          |> Keyword.put(
            :actor,
            get_in(acc, [:test_ctx, :lead])
          )
          |> group()

        tag in @lead_tags ->
          defaults =
            [
              email: get_in(opts, [:email]) || nil,
              user_profile: get_in(opts, [:user_profile]) || user_profile_input(),
            ]
            |> Enum.reject(fn {_k, v} -> is_nil(v) end)

          account(:create_by_sign_up, defaults: defaults)

        tag in @guest_tags ->
          actor()

        tag in @people_tags ->
          user_profile(actor: Actors.system())

        true ->
          nil
      end

    values =
      {generator, tag}
      |> case do
        {nil, _} ->
          nil

        {generator, tag} when tag in [:group?, :lead?] ->
          fun.(generator) |> List.first()

        {generator, tag} when tag in @guest_tags ->
          fun.(generator) |> join_group!(get_in(acc, [:test_ctx, :group]))

        {generator, _tag?} ->
          fun.(generator)
      end

    put_in(acc, [:test_ctx, tag_to_ctx_key(tag)], values)
  end

  defp handle_tag(test_ctx, tag, true) do
    handle_tag(test_ctx, tag, [])
  end

  defp handle_tag(test_ctx, _k, _v) do
    test_ctx
  end

  defp g(opts, key, default \\ []) do
    get_in(opts, List.wrap(key)) || default
  end

  # Invites `guests` to the `group` and accepts on their behalf
  defp join_group!(guests, group) do
    user_ids = Enum.map(guests, & &1.user_profile.id)

    Groups.invite_participants_by_ids!(group, user_ids, actor: Actors.system())

    Enum.each(user_ids, fn user_id ->
      group.id
      |> Groups.get_user_group_by_ids!(user_id)
      |> Groups.accept_invitation!()
    end)

    guests
  end

  defp resolve_deps(tags) do
    cond do
      Keyword.has_key?(tags, :guests) and not Keyword.has_key?(tags, :group?) ->
        [{:group?, true} | tags]
        |> resolve_deps()

      Keyword.has_key?(tags, :group?) and not Keyword.has_key?(tags, :lead?) ->
        [{:lead?, true} | tags]
        |> resolve_deps()

      true ->
        Enum.sort_by(tags, fn {tag, _value} -> tag_rank(tag) end)
    end
  end

  # A group needs its lead, and guests need their group
  defp tag_rank(tag) when tag in @lead_tags, do: 0
  defp tag_rank(tag) when tag in @group_tags, do: 1
  defp tag_rank(_tag), do: 2

  defp tag_to_ctx_key(tag) when tag in @account_tags, do: :accounts
  defp tag_to_ctx_key(tag) when tag in @group_tags, do: :group
  defp tag_to_ctx_key(tag) when tag in @guest_tags, do: :guests
  defp tag_to_ctx_key(tag) when tag in @lead_tags, do: :lead
  defp tag_to_ctx_key(tag) when tag in @people_tags, do: :people
end
