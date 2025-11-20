defmodule SecretSantaWeb.Utils.AccountHelpers do
  @moduledoc """
  A collection of helpful functions to make it easier to work with
  `SecretSanta.Accounts.Account` resources, and their related resources
  that might be needed in the `SecretSantaWeb` layer
  """

  @compile {:inline,
            [
              actor_key: 0,
              account_key: 0,
              account_key: 1,
              presence_token_key: 0,
              profile_key: 0,
            ]}

  @doc """
  Returns the make of the subject – based on the type of
  resource that `account` is – in the `Plug.Conn`
  """
  def account_key(account \\ SecretSanta.Accounts.Account)

  def account_key(%struct_name{}) do
    account_key(struct_name)
  end

  def account_key(resource) when is_atom(resource) do
    :"current_#{AshAuthentication.Info.authentication_subject_name!(resource)}"
  end

  @doc """
  The key used to store the `SecretSanta.Actors.Actor` in the `Plug.Conn`
  """
  def actor_key() do
    :actor
  end

  @doc """
  The key used to store the token allowing a user to connect to
  the `SecretSantaWeb.Presence`
  """
  def presence_token_key() do
    :presence_token
  end

  @doc """
  The key used to store the `SecretSanta.Users.UserProfile` in the `Plug.Conn`
  """
  def profile_key() do
    :user_profile
  end
end
