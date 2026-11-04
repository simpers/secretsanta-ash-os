defmodule SecretSantaGenerator.AccountsGenerator do
  @moduledoc """
  Generators related to the `SecretSanta.Accounts` domain
  """

  import SecretSantaGenerator.Common

  import SecretSantaGenerator.Inputs,
    only: [
      user_profile_input: 0,
    ]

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
  Creates an account through the magic link registration
  """
  def account_with_magic_link(opts \\ []) do
    account(:register_account_with_magic_link, opts)
  end

  @doc """
  Generates an account with a profile that is ready to be an actor
  """
  def actor() do
    defaults = [
      user_profile: user_profile_input(),
    ]

    account(:create_by_sign_up, defaults: defaults)
  end
end
