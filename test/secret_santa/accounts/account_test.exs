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
  alias SecretSanta.Actors
  alias SecretSanta.Users
  alias SecretSanta.Users.UserProfile

  defp unique_email() do
    "account_#{System.unique_integer([:positive])}@secret-santa.test"
  end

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

    test "creates an account without a profile" do
      assert {:ok, %Account{id: id}} = Accounts.create_by_sign_up(%{email: unique_email()})

      assert %Account{user_profile: nil} = Accounts.get_by_id!(id, actor: Actors.admin())
    end

    @tag lead?: true
    test "refuses a signed-in actor", %{lead: lead} do
      assert {:error, %Ash.Error.Forbidden{}} =
               Accounts.create_by_sign_up(%{email: unique_email()}, actor: lead)
    end

    test "refuses an email already in use, whatever its case" do
      email = unique_email()

      assert {:ok, %Account{}} = Accounts.create_by_sign_up(%{email: email})

      assert {:error, %Ash.Error.Invalid{}} =
               Accounts.create_by_sign_up(%{email: String.upcase(email)})
    end

    test "refuses an invalid input" do
      assert {:error, %Ash.Error.Invalid{}} = Accounts.create_by_sign_up(%{})

      assert {:error, %Ash.Error.Invalid{}} =
               Accounts.create_by_sign_up(%{
                 email: unique_email(),
                 user_profile: %{name: String.duplicate("a", 65)},
               })
    end
  end

  describe "Account.create_by_invitation" do
    @describetag feature: :accounts

    @tag lead?: true
    test "creates an account for an actor", %{lead: lead} do
      email = unique_email()

      assert {:ok, %Account{email: created_email}} =
               Accounts.create_by_invitation(%{email: email}, actor: lead)

      assert to_string(created_email) == email
    end

    test "refuses without an actor" do
      assert {:error, %Ash.Error.Forbidden{}} =
               Accounts.create_by_invitation(%{email: unique_email()})
    end
  end

  describe "Account reads" do
    @describetag feature: :accounts

    @tag lead?: true
    test "an account gets itself by email, whatever its case", %{lead: lead = %{id: id}} do
      email = lead.email |> to_string() |> String.upcase()

      assert {:ok, %Account{id: ^id, user_profile: %UserProfile{}}} =
               Accounts.get_by_email(email, actor: lead)
    end

    @tag lead?: true, people: 1
    test "an account reads no other account", %{lead: lead, people: [person]} do
      other = Accounts.get_by_id!(person.account_id, actor: Actors.admin())

      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Accounts.get_by_id(other.id, actor: lead)

      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Accounts.get_by_email(other.email, actor: lead)

      assert [%Account{id: lead_id}] = Accounts.list_accounts!(actor: lead)
      assert lead_id == lead.id

      assert [] = Accounts.list_accounts_by_ids!([other.id], actor: lead)
    end

    @tag people: 3
    test "lists accounts by ids", %{people: [first, second, _third]} do
      ids = Enum.sort([first.account_id, second.account_id])

      accounts = Accounts.list_accounts_by_ids!(ids, actor: Actors.admin())

      assert accounts |> Enum.map(& &1.id) |> Enum.sort() == ids
    end

    @tag people: 3
    test "lists accounts a page at a time", %{people: people} do
      ids = people |> Enum.map(& &1.account_id) |> Enum.sort()

      assert %Ash.Page.Offset{results: first_page, count: 3, more?: true} =
               Accounts.list_accounts_paginated!(actor: Actors.admin(), page: [limit: 2])

      assert %Ash.Page.Offset{results: second_page, more?: false} =
               Accounts.list_accounts_paginated!(
                 actor: Actors.admin(),
                 page: [limit: 2, offset: 2]
               )

      assert Enum.count(first_page) == 2
      assert (first_page ++ second_page) |> Enum.map(& &1.id) |> Enum.sort() == ids
    end
  end

  describe "Account updates and deletes" do
    @describetag feature: :accounts

    @tag people: 1
    test "an admin updates an account's email", %{people: [person]} do
      account = Accounts.get_by_id!(person.account_id, actor: Actors.admin())
      email = unique_email()

      assert {:ok, %Account{email: updated_email}} =
               Accounts.update_account(account, %{email: email}, actor: Actors.admin())

      assert to_string(updated_email) == email
    end

    @tag lead?: true, people: 1
    test "an account cannot update or delete another account", %{lead: lead, people: [person]} do
      other = Accounts.get_by_id!(person.account_id, actor: Actors.admin())

      assert {:error, %Ash.Error.Forbidden{}} =
               Accounts.update_account(other, %{email: unique_email()}, actor: lead)

      assert {:error, %Ash.Error.Forbidden{}} = Accounts.delete_account(other, actor: lead)
      assert {:error, %Ash.Error.Forbidden{}} = Accounts.destroy_account(other, actor: lead)
    end

    @tag people: 1
    test "deleting an account keeps it, marked as deleted", %{people: [person]} do
      account = Accounts.get_by_id!(person.account_id, actor: Actors.admin())

      assert :ok = Accounts.delete_account(account, actor: Actors.admin())

      assert %Account{deleted_at: %DateTime{}} =
               Accounts.get_by_id!(account.id, actor: Actors.admin())
    end

    @tag people: 1
    test "destroying an account also removes its profile", %{people: [person]} do
      account = Accounts.get_by_id!(person.account_id, actor: Actors.admin())

      assert :ok = Accounts.destroy_account(account, actor: Actors.admin())

      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Accounts.get_by_id(account.id, actor: Actors.admin())

      assert {:error, %Ash.Error.Invalid{errors: [%Ash.Error.Query.NotFound{}]}} =
               Users.get_user_profile_by_id(person.id, actor: Actors.admin())
    end

    @tag people: 2
    test "destroys only the accounts with the given emails", %{people: [gone, kept]} do
      [gone, kept] =
        Accounts.list_accounts_by_ids!([gone.account_id, kept.account_id], actor: Actors.admin())
        |> Enum.sort_by(&(&1.id == kept.account_id))

      assert :ok =
               Accounts.destroy_accounts_by_emails([to_string(gone.email)], actor: Actors.admin())

      assert [%Account{id: kept_id}] =
               Accounts.list_accounts_by_ids!([gone.id, kept.id], actor: Actors.admin())

      assert kept_id == kept.id
    end

    @tag lead?: true
    test "only an admin or the system destroys accounts by emails", %{lead: lead} do
      assert {:error, %Ash.Error.Forbidden{}} =
               Accounts.destroy_accounts_by_emails([to_string(lead.email)], actor: lead)
    end
  end
end
