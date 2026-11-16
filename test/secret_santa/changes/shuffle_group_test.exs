defmodule SecretSanta.Changes.ShuffleGroupTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  alias SecretSanta.Groups
  alias SecretSanta.Groups.Group

  defp profile_ids(accounts) do
    accounts
    |> Enum.map(& &1.user_profile.id)
    |> Enum.sort()
  end

  describe "Groups.shuffle/2" do
    @describetag feature: :groups

    @tag group?: true, guests: 3
    test "gives every participant someone else to buy for",
         %{lead: lead, group: group = %Group{}, guests: guests} do
      assert {:ok, %Group{pairs: pairs}} = Groups.shuffle(group, actor: lead)

      expected_ids = profile_ids([lead | guests])

      assert Enum.sort(Enum.map(pairs, & &1.participant_id)) == expected_ids
      assert Enum.sort(Enum.map(pairs, & &1.target_id)) == expected_ids
      refute Enum.any?(pairs, &(&1.participant_id == &1.target_id))
    end

    @tag group?: true, guests: 1
    test "refuses fewer than three participants", %{lead: lead, group: group = %Group{}} do
      assert {:error, error = %Ash.Error.Invalid{}} = Groups.shuffle(group, actor: lead)
      assert Exception.message(error) =~ "needs at least 3 participants"
    end

    @tag group?: true
    test "refuses a group of only the lead", %{lead: lead, group: group = %Group{}} do
      assert {:error, error = %Ash.Error.Invalid{}} = Groups.shuffle(group, actor: lead)
      assert Exception.message(error) =~ "needs at least 3 participants"
    end
  end
end
