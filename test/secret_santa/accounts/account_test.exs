defmodule SecretSanta.Accounts.AccountTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  import ExUnitProperties

  import Ash.Generator,
    only: [
      action_input: 3,
    ]

  import SecretSantaGenerator.Common,
    only: [email: 0]

  import SecretSantaGenerator.Inputs,
    only: [user_profile_input: 0]

  alias SecretSanta.Accounts
  alias SecretSanta.Accounts.Account
  alias SecretSanta.Users.UserProfile

  defp generators() do
    %{
      email: email(),
      user_profile: user_profile_input(),
    }
  end

  describe "Account.create_by_sign_up" do
    @describetag feature: :accounts

    property "accepts all valid inputs" do
      check all(input <- action_input(Account, :create_by_sign_up, generators())) do
        cset = Accounts.changeset_to_create_by_sign_up(input, actor: nil)

        assert cset.valid?, """
        #{inspect(cset.errors, pretty: true)}
        """
      end
    end

    property "can create all valid inputs" do
      check all(input <- action_input(Account, :create_by_sign_up, generators())) do
        assert {:ok, acc = %Account{user_profile: %UserProfile{id: profile_id}}} =
                 Accounts.create_by_sign_up(input, actor: nil)

        assert %Account{user_profile: %UserProfile{id: ^profile_id}} =
                 Accounts.get_by_id!(acc.id, actor: acc)
      end
    end
  end
end
