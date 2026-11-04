defmodule SecretSantaGenerator.UsersGenerator do
  @moduledoc """
  Generators related to the `SecretSanta.Users` domain
  """

  import SecretSantaGenerator.Common

  import SecretSantaGenerator.Inputs,
    only: [
      account_input: 0,
    ]

  alias SecretSanta.Users.UserProfile

  @doc """
  A generic account generator. Expects an `action` to be used as the
  creation/registration action
  """
  def user_profile(opts \\ []) do
    defaults = [
      account: account_input(),
      name: repeating(&Faker.Person.first_name/0),
    ]

    opts =
      opts
      |> deep_merge([:defaults], defaults, true)
      |> Keyword.put_new(:action, :create_by_invitation)

    common_generator_setup(UserProfile, opts)
  end
end
