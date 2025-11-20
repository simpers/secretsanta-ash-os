defmodule SecretSanta.Accounts.AccountTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  import ExUnitProperties

  import Ash.Generator,
    only: [
      action_input: 3,
      # generate: 1,
    ]

  import SecretSantaGenerator.AccountsGenerator,
    only: [email: 0]

  alias SecretSanta.Accounts
  alias SecretSanta.Accounts.Account

  defp generators() do
    %{email: email()}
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
        assert {:ok, %Account{}} = Accounts.create_by_sign_up(input, actor: nil)
      end
    end
  end
end
