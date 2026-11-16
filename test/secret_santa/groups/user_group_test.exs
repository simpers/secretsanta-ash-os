defmodule SecretSanta.Groups.UserGroupTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  alias SecretSanta.Groups
  alias SecretSanta.Groups.Group
  alias SecretSanta.Groups.UserGroup

  defp invite!(group, lead, person) do
    Groups.invite_participants!(group, [person], actor: lead)
    Groups.get_user_group_by_ids!(group.id, person.id)
  end

  describe "Invitations" do
    @describetag feature: :groups

    @tag group?: true, people: 1
    test "accepting clears an earlier rejection", %{lead: lead, group: group, people: [person]} do
      user_group = invite!(group, lead, person)

      assert %UserGroup{accepted_at: nil, rejected_at: %DateTime{}} =
               rejected = Groups.reject_invitation!(user_group)

      assert %UserGroup{accepted_at: %DateTime{}, rejected_at: nil} =
               Groups.accept_invitation!(rejected)
    end

    @tag group?: true, people: 1
    test "rejecting clears an earlier acceptance", %{lead: lead, group: group, people: [person]} do
      user_group = invite!(group, lead, person)

      assert %UserGroup{accepted_at: %DateTime{}} =
               accepted = Groups.accept_invitation!(user_group)

      assert %UserGroup{accepted_at: nil, rejected_at: %DateTime{}} =
               Groups.reject_invitation!(accepted)
    end

    @tag group?: true, people: 1
    test "destroying one takes the person out of the group",
         %{lead: lead, group: group, people: [person]} do
      user_group = invite!(group, lead, person)

      assert :ok = Groups.destroy_user_group(user_group)

      assert %Group{user_count: 1, invitees: []} = Groups.get_group_by_id!(group.id, actor: lead)
    end
  end

  describe "Hints for the santa" do
    @describetag feature: :groups

    @tag group?: true, people: 1
    test "are stored on the invitation", %{lead: lead, group: group, people: [person]} do
      user_group = invite!(group, lead, person)

      assert %UserGroup{hint_for_santa: "Anything with cats"} =
               Groups.set_hint!(user_group, "Anything with cats")
    end
  end
end
