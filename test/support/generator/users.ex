defmodule SecretSantaGenerator.UsersGenerator do
  @moduledoc """
  Generators related to the `SecretSanta.Users` domain
  """

  import SecretSantaGenerator.Common

  import SecretSantaGenerator.AccountsGenerator,
    only: [account_input: 0]

  alias SecretSanta.Users.UserProfile

  @doc """
  A generic account generator. Expects an `action` to be used as the
  creation/registration action
  """
  def user_profile(opts \\ []) do
    defaults = [
      account: account_input(),
      name: Faker.Person.first_name(),
    ]

    opts =
      opts
      |> deep_merge([:defaults], defaults, true)
      |> Keyword.put_new(:action, :create_by_invitation)

    common_generator_setup(UserProfile, opts)
  end
end
