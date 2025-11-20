defmodule SecretSantaGenerator.AccountsGenerator do
  @moduledoc """
  Generators related to the `SecretSanta.Accounts` domain
  """

  import Ash.Generator, only: [mixed_map: 2]

  import SecretSantaGenerator.Common

  alias SecretSanta.Accounts.Account

  @doc """
  A generic account generator. Expects an `action` to be used as the
  creation/registration action
  """
  def account(action, opts \\ []) do
    defaults = [
      email: email(),
    ]

    opts = deep_merge(opts, [:defaults], defaults, true)

    common_generator_setup(Account, Keyword.put_new(opts, :action, action))
  end

  @doc """
  Generates an input map for creating an `Account`
  """
  def account_input(overrides \\ %{}, optional_keys \\ []) do
    %{email: email()}
    |> Map.merge(overrides)
    |> mixed_map(optional_keys)
  end

  @doc """
  Creates an account through the magic link registration
  """
  def account_with_magic_link(opts \\ []) do
    account(:register_account_with_magic_link, opts)
  end

  @doc """
  Generates an email that is unique across the test session
  """
  def email() do
    repeating(fn ->
      "account_#{System.unique_integer([:positive])}@secret-santa.test"
    end)
  end
end
