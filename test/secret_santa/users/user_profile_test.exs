defmodule SecretSanta.Users.UserProfileTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  import ExUnitProperties

  import Ash.Generator,
    only: [
      action_input: 3,
    ]

  import SecretSantaGenerator.Inputs, only: [account_input: 0]

  alias SecretSanta.Accounts.Account
  alias SecretSanta.Actors
  alias SecretSanta.Groups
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

    test "creates the account it is invited with" do
      email = "invited_#{System.unique_integer([:positive])}@secret-santa.test"

      assert {:ok, %UserProfile{id: id}} =
               Users.create_user_profile_by_invitation(
                 %{name: "Invited", account: %{email: email}},
                 actor: Actors.system()
               )

      assert %UserProfile{account: %Account{email: account_email}} =
               Users.get_user_profile_by_id!(id, actor: Actors.admin())

      assert to_string(account_email) == email
    end

    test "refuses an invalid input" do
      account = %{email: "invited_#{System.unique_integer([:positive])}@secret-santa.test"}

      for input <- [%{name: "No Account"}, %{account: account}, %{name: "", account: account}] do
        assert {:error, %Ash.Error.Invalid{}} =
                 Users.create_user_profile_by_invitation(input, actor: Actors.system())
      end

      assert {:error, %Ash.Error.Invalid{}} =
               Users.create_user_profile_by_invitation(
                 %{name: String.duplicate("a", 65), account: account},
                 actor: Actors.system()
               )
    end
  end

  describe "UserProfile reads" do
    @describetag feature: :users

    @tag lead?: true
    test "an account reads its own profile", %{lead: lead} do
      profile_id = lead.user_profile.id

      assert {:ok, %UserProfile{id: ^profile_id}} =
               Users.get_user_profile_by_id(profile_id, actor: lead)
    end

    @tag lead?: true, people: 1
    test "an account reads no profile outside its groups", %{lead: lead, people: [person]} do
      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Users.get_user_profile_by_id(person.id, actor: lead)

      assert [] = Users.list_user_profiles_by_ids!([person.id], actor: lead)
    end

    @tag group?: true, guests: 2, people: 1
    test "lists only the profiles of the actor's groups",
         %{lead: lead, guests: guests, people: [outsider]} do
      expected_ids = [lead | guests] |> Enum.map(& &1.user_profile.id) |> Enum.sort()

      for actor <- [lead | guests] do
        profile_ids = Users.list_user_profiles!(actor: actor) |> Enum.map(& &1.id)

        assert Enum.sort(profile_ids) == expected_ids
        refute outsider.id in profile_ids
      end
    end

    @tag group?: true, people: 1
    test "the lead reads someone invited before they answer",
         %{lead: lead, group: group, people: [person]} do
      Groups.invite_participants!(group, [person], actor: lead)

      assert {:ok, %UserProfile{}} = Users.get_user_profile_by_id(person.id, actor: lead)
    end

    @tag people: 3
    test "an admin lists all profiles, with their accounts", %{people: people} do
      profiles = Users.list_user_profiles!(actor: Actors.admin())

      assert profiles |> Enum.map(& &1.id) |> Enum.sort() ==
               people |> Enum.map(& &1.id) |> Enum.sort()

      assert Enum.all?(profiles, &match?(%UserProfile{account: %Account{}}, &1))
    end
  end
end
