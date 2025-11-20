defmodule SecretSanta.Users.UserProfileTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  import ExUnitProperties

  import Ash.Generator,
    only: [
      action_input: 3,
    ]

  import SecretSantaGenerator.AccountsGenerator, only: [account_input: 0]

  alias SecretSanta.Actors
  alias SecretSanta.Users
  alias SecretSanta.Users.UserProfile

  defp generators() do
    %{
      account: account_input(),
      name: Faker.Person.first_name(),
    }
  end

  describe "UserProfile.create_by_invitation" do
    @describetag feature: :users

    property "accepts all valid inputs" do
      check all(input <- action_input(UserProfile, :create_by_invitation, generators())) do
        cset =
          Users.changeset_to_create_user_profile_by_invitation(
            input,
            actor: Actors.system()
          )

        assert cset.valid?, """
        #{inspect(cset.errors, pretty: true)}
        """
      end
    end

    property "can create all valid inputs" do
      check all(input <- action_input(UserProfile, :create_by_invitation, generators())) do
        assert {:ok, %UserProfile{}} =
                 Users.create_user_profile_by_invitation(
                   input,
                   actor: Actors.system()
                 )
      end
    end
  end
end
