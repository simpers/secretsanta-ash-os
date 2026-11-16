defmodule SecretSanta.Groups.GroupTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  import ExUnitProperties

  import Ash.Generator,
    only: [
      action_input: 3,
      generate: 1,
    ]

  import SecretSantaGenerator.AccountsGenerator,
    only: [
      actor: 0,
    ]

  alias SecretSanta.Accounts
  alias SecretSanta.Accounts.Account
  alias SecretSanta.Actors
  alias SecretSanta.Groups
  alias SecretSanta.Groups.Budget
  alias SecretSanta.Groups.Group
  alias SecretSanta.Groups.UserGroup
  alias SecretSanta.Users
  alias SecretSanta.Users.UserProfile

  defp unique_email() do
    "invited_#{System.unique_integer([:positive])}@secret-santa.test"
  end

  defp actor!() do
    actor()
    |> generate()
  end

  defp assert_empty(list, name) do
    assert Enum.empty?(list) == true,
           "expected #{inspect(name)} to be empty, but it is: #{inspect(list, pretty: true)}"
  end

  defp load_groups!(account) do
    account
    |> Ash.load!([user_profile: [groups: [:participants, :rejections, :invitees]]],
      actor: account
    )
  end

  defp generators() do
    %{}
  end

  describe "Groups.create properties" do
    @describetag feature: :groups

    property "accepts all valid inputs" do
      actor = actor!()

      check all(input <- action_input(Group, :create, generators())) do
        cset = Groups.changeset_to_create_group(input, actor: actor)

        assert cset.valid?, """
        #{inspect(cset.errors, pretty: true)}
        """
      end
    end

    property "can create all valid inputs" do
      actor = actor!()

      check all(input <- action_input(Group, :create, generators())) do
        assert {:ok, %Group{}} =
                 Groups.create_group(
                   input,
                   actor: actor
                 )
      end
    end
  end

  describe "Groups.create!" do
    @describetag feature: :groups

    @tag lead?: true
    test "create works without inviting", %{
      lead: user = %Account{user_profile: _profile = %{id: profile_id}},
    } do
      args = %{name: Faker.Team.creature()}

      created_group =
        %Group{id: group_id, participant_count: participant_count, participants: participants} =
        Groups.create_group!(args, actor: user)

      actual_participant_count = Enum.count(participants)
      assert created_group.name == args[:name]
      assert created_group.lead_santa_id == profile_id

      assert actual_participant_count == participant_count,
             "the number of participants and participant_count are not equal: #{actual_participant_count} != #{participant_count}"

      assert participant_count == 1,
             "expected lead and only lead to be a participant, but got #{participant_count} participants"

      assert {:ok, _group} = Groups.get_group_by_id(group_id, actor: user)
      assert {:ok, [%Group{id: ^group_id}]} = Groups.list_groups(actor: user)
    end

    @tag lead?: true, people: 3
    test "create! works with inviting", %{
      lead: user = %Account{user_profile: profile},
      people: people,
    } do
      args = %{
        name: Faker.Team.creature(),
        invited_users: people,
      }

      group = %Group{name: group_name} = Groups.create_group!(args, actor: user)

      assert group_name == args[:name]
      assert group.lead_santa_id == profile.id
      assert {:ok, _group} = Groups.get_group_by_id(group.id, actor: user)
      assert [_group] = Groups.list_groups!(authorize?: false)
    end

    @tag group?: true, people: 1
    test "dummy for reprod", %{lead: lead, group: group, people: [person]} do
      %Group{invitees: [invitee]} = Groups.invite_participants!(group, [person], actor: lead)

      person_account = Accounts.get_by_id!(invitee.account_id, actor: Actors.admin())

      assert _account =
               %Account{user_profile: _profile} =
               person_account
               |> load_groups!()
    end

    @people_count 5

    @tag group?: true, people: @people_count
    test "invite unregistered people to existing group",
         %{lead: lead_acc = %Account{}, group: group = %Group{id: group_id}, people: people} do
      %Group{
        all_users: all_users,
        participants: participants,
      } = group

      expected_user_count = @people_count + 1

      user_count = Enum.count(all_users)
      participant_count = Enum.count(participants)

      assert Enum.count(people) == @people_count,
             "did not get the expected amount of people: #{@people_count} != #{Enum.count(people)}"

      assert user_count == 1,
             "expected lead (and only lead) to be a all_users at this time, but got #{Enum.count(all_users)} users"

      assert participant_count == 1,
             "expected lead (and only lead) to be a participant at this time, but got #{Enum.count(participants)} participants"

      assert participant_count == participant_count

      # updated_group =
      %Group{
        all_users: all_users,
        id: ^group_id,
        invitees: invitees,
        invitee_count: invitee_count,
        participant_count: participant_count,
        user_count: user_count,
      } = Groups.invite_participants!(group, people, actor: Actors.admin())

      assert user_count == expected_user_count
      assert participant_count == 1
      assert invitee_count == @people_count

      # Need to reload as admin to get :account due to policy
      invitees =
        invitees
        |> Enum.map(& &1.id)
        |> Users.list_user_profiles_by_ids!(actor: Actors.admin())

      # Lead can read Group
      %Group{id: ^group_id} =
        Groups.get_group_by_id!(group_id, actor: lead_acc)

      assert Enum.count(all_users) == expected_user_count
      refute Enum.empty?(invitees), ":invitees is empty when it ought to be #{@people_count}"

      # All guests can read Group
      for invitee <- invitees do
        actor = Accounts.get_by_id!(invitee.account_id, actor: Actors.admin())

        invitee_id = invitee.id

        %Group{
          id: ^group_id,
        } = Groups.get_group_by_id!(group_id, actor: actor)

        [%Group{id: ^group_id}] = Groups.list_groups!(actor: actor)

        %UserGroup{group_id: ^group_id, user_id: ^invitee_id, accepted_at: accepted_at} =
          Groups.get_user_group_by_ids!(group_id, invitee_id)
          |> Groups.accept_invitation!()

        %Group{participant_count: participant_count, participants: participants} =
          Groups.get_group_by_id!(group_id, actor: actor)

        assert not is_nil(accepted_at), "the field :accepted_at is still nil after accepting!"
        assert Enum.count(participants) == participant_count
      end

      _final_group =
        %Group{
          id: ^group_id,
          invitees: invitees,
          rejections: rejections,
        } = Groups.get_group_by_id!(group.id, actor: lead_acc)

      assert_empty(invitees, :invitees)
      assert_empty(rejections, :rejections)
    end

    @tag group?: true, people: 1
    test "can accept an invitation",
         %{
           lead: lead = %_{id: lead_id},
           group: group = %Group{id: group_id},
           people: [guest],
         } do
      %Group{invitees: invitees = [%UserProfile{id: invitee_id}]} =
        Groups.invite_participants!(group, [guest], actor: lead)

      assert Enum.count(invitees) == 1,
             """
             invitees should only contain the invited user with name #{guest.name}
             #{inspect(invitees, pretty: true)}
             """

      assert Enum.count(Groups.list_user_groups_by_group_id!(group_id)) == 2

      _lead_groups = Groups.list_user_groups_by_user_id!(lead_id)

      participant_groups = Groups.list_user_groups_by_user_id!(invitee_id)

      assert Enum.count(participant_groups) == 1

      %UserGroup{
        accepted_at: accepted_at,
        user_id: ^invitee_id,
        group_id: ^group_id,
      } =
        Groups.get_user_group_by_ids!(group_id, invitee_id)
        |> Groups.accept_invitation!(actor: guest)

      refute is_nil(accepted_at), "expected :accepted_at to not be nil!"
    end

    @tag group?: true, people: 2
    test "each invitation's status decides who is an invitee, participant or rejection",
         %{lead: lead = %Account{}, group: group = %Group{id: group_id}, people: people} do
      %Group{invitees: [%UserProfile{id: accepted_id}, %UserProfile{id: rejected_id}]} =
        Groups.invite_participants!(group, people, actor: lead)

      Groups.get_user_group_by_ids!(group_id, accepted_id)
      |> Groups.accept_invitation!()

      Groups.get_user_group_by_ids!(group_id, rejected_id)
      |> Groups.reject_invitation!()

      assert %Group{
               invitees: [],
               invitee_count: 0,
               participants: participants,
               participant_count: 2,
               rejections: [%UserProfile{id: ^rejected_id}],
               rejection_count: 1,
               user_count: 3,
             } = Groups.get_group_by_id!(group_id, actor: lead)

      assert Enum.sort(Enum.map(participants, & &1.id)) ==
               Enum.sort([lead.user_profile.id, accepted_id])
    end

    @tag group?: true, guests: 2
    test "lead can read guests, and guests can read each other and lead",
         %{
           lead: lead = %_{},
           group: %Group{},
           guests: guests,
         } do
      [
        lhs = %Account{},
        rhs = %Account{},
      ] = guests

      profile_ids = Enum.map(guests, & &1.user_profile.id)

      assert Enum.count(Users.list_user_profiles_by_ids!(profile_ids, actor: lead)) == 2

      Users.get_user_profile_by_id!(lhs.user_profile.id, actor: rhs)
      Users.get_user_profile_by_id!(rhs.user_profile.id, actor: lhs)
      Users.get_user_profile_by_id!(lead.user_profile.id, actor: lhs)
    end

    @tag group?: true, people: 1
    test "cannot read if not lead_santa and not guest",
         %{
           lead: lead = %Account{},
           group: %Group{id: group_id},
           people: [person = %UserProfile{}],
         } do
      outsider = Accounts.get_by_id!(person.account_id, actor: Actors.admin())

      assert Enum.empty?(Groups.list_groups!(actor: outsider)),
             "expected outsider's list_groups! result to be empty!"

      assert Enum.count(Groups.list_groups!(actor: lead)) == 1,
             "expected lead's list_groups! result to have exactly one element!"

      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Groups.get_group_by_id(group_id, actor: outsider)
    end
  end

  describe "Groups.create_group/2 validation" do
    @describetag feature: :groups

    test "needs an actor to lead the group" do
      assert {:error, %Ash.Error.Invalid{}} = Groups.create_group(%{name: "No Lead"})
    end

    @tag lead?: true
    test "refuses an invalid input", %{lead: lead} do
      for input <- [
            %{},
            %{name: String.duplicate("a", 65)},
            %{name: "Short Description", desc: "shorter than 32 characters"},
          ] do
        assert {:error, %Ash.Error.Invalid{}} = Groups.create_group(input, actor: lead)
      end
    end

    @tag lead?: true
    test "invites new people by their name and email", %{lead: lead} do
      invited = for n <- 1..2, do: %{name: "Invited #{n}", account: %{email: unique_email()}}

      assert {:ok, %Group{id: group_id}} =
               Groups.create_group(%{name: "Fresh Santa", invited_users: invited}, actor: lead)

      assert %Group{invitee_count: 2, participant_count: 1, user_count: 3} =
               Groups.get_group_by_id!(group_id, actor: lead)
    end
  end

  describe "Groups.update_group/3" do
    @describetag feature: :groups

    @tag group?: true
    test "the lead changes the description and budget", %{lead: lead, group: group} do
      desc = "A group for everyone at the office, and their plus ones."

      assert {:ok, updated = %Group{desc: ^desc, budget: %Budget{currency: :eur}}} =
               Groups.update_group(
                 group,
                 %{desc: desc, budget: %{max: 10, currency: "EUR"}},
                 actor: lead
               )

      assert {:ok, %Group{budget: nil}} =
               Groups.update_group(updated, %{budget: nil}, actor: lead)
    end

    @tag group?: true
    test "refuses to change the name", %{lead: lead, group: group} do
      assert {:error, %Ash.Error.Invalid{}} =
               Groups.update_group(group, %{name: "Renamed"}, actor: lead)
    end

    @tag group?: true, guests: 1
    test "a guest cannot update the group", %{group: group, guests: [guest]} do
      desc = "A group for everyone at the office, and their plus ones."

      assert {:error, %Ash.Error.Forbidden{}} =
               Groups.update_group(group, %{desc: desc}, actor: guest)
    end
  end

  describe "Group invitations" do
    @describetag feature: :groups

    @tag group?: true
    test "inviting someone already in the group changes nothing", %{lead: lead, group: group} do
      assert {:ok, %Group{}} =
               Groups.invite_participants_by_ids(group, [lead.user_profile.id], actor: lead)

      assert %Group{user_count: 1, participant_count: 1, invitee_count: 0} =
               Groups.get_group_by_id!(group.id, actor: lead)
    end

    @tag group?: true, people: 2
    test "the lead withdraws invitations by id",
         %{lead: lead, group: group, people: [kept, withdrawn]} do
      group = Groups.invite_participants!(group, [kept, withdrawn], actor: lead)

      assert {:ok, %Group{}} =
               Groups.uninvite_participants_by_ids(group, [withdrawn.id], actor: lead)

      kept_id = kept.id

      assert %Group{invitees: [%UserProfile{id: ^kept_id}], user_count: 2} =
               Groups.get_group_by_id!(group.id, actor: lead)
    end

    @tag group?: true, people: 1
    test "the lead withdraws invitations by profile",
         %{lead: lead, group: group, people: [person]} do
      group = Groups.invite_participants!(group, [person], actor: lead)

      assert {:ok, %Group{}} = Groups.uninvite_participants(group, [person], actor: lead)

      assert %Group{invitee_count: 0, user_count: 1} =
               Groups.get_group_by_id!(group.id, actor: lead)
    end

    @tag group?: true, guests: 1, people: 1
    test "a guest cannot invite or withdraw invitations",
         %{group: group, guests: [guest], people: [person]} do
      assert {:error, %Ash.Error.Forbidden{}} =
               Groups.invite_participants_by_ids(group, [person.id], actor: guest)

      assert {:error, %Ash.Error.Forbidden{}} =
               Groups.uninvite_participants_by_ids(group, [guest.user_profile.id], actor: guest)
    end
  end

  describe "Group deletion" do
    @describetag feature: :groups

    @tag group?: true
    test "deleting keeps the group, marked as deleted", %{lead: lead, group: group} do
      assert :ok = Groups.delete_group(group, actor: lead)

      assert %Group{deleted_at: %DateTime{}} = Groups.get_group_by_id!(group.id, actor: lead)
    end

    @tag group?: true, guests: 1
    test "a guest cannot delete or destroy the group", %{group: group, guests: [guest]} do
      assert {:error, %Ash.Error.Forbidden{}} = Groups.delete_group(group, actor: guest)
      assert {:error, %Ash.Error.Forbidden{}} = Groups.destroy_group(group, actor: guest)
    end

    @tag group?: true, guests: 1
    test "destroying removes the group and its memberships", %{lead: lead, group: group} do
      assert :ok = Groups.destroy_group(group, actor: lead)

      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Groups.get_group_by_id(group.id, actor: Actors.admin())

      assert [] = Groups.list_user_groups_by_group_id!(group.id)
    end
  end

  describe "Group.can_shuffle" do
    @describetag feature: :groups

    @tag group?: true, guests: 1
    test "is false below three participants", %{lead: lead, group: group} do
      assert %Group{can_shuffle: false} = Ash.load!(group, :can_shuffle, actor: lead)
    end

    @tag group?: true, guests: 2
    test "is true from three participants", %{lead: lead, group: group} do
      assert %Group{can_shuffle: true} = Ash.load!(group, :can_shuffle, actor: lead)
    end
  end
end
