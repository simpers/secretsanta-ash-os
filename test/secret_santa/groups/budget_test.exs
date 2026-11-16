defmodule SecretSanta.Groups.BudgetTest do
  @moduledoc false

  use SecretSanta.DataCase, async: true

  alias SecretSanta.Groups
  alias SecretSanta.Groups.Budget
  alias SecretSanta.Groups.Group

  # `Number` separates the thousands of SEK with a no-break space
  @nbsp " "

  defp budget(min, max, currency) do
    %Budget{min: min && Decimal.new(min), max: max && Decimal.new(max), currency: currency}
  end

  describe "String.Chars for Budget" do
    @describetag feature: :groups

    test "shows a maximum in its currency" do
      assert to_string(budget(nil, 1000, :sek)) == "1#{@nbsp}000 kr"
      assert to_string(budget(nil, 10, :eur)) == "€10"
      assert to_string(budget(nil, 100, :gbp)) == "£100"
      assert to_string(budget(nil, 20, :usd)) == "$20"
    end

    test "shows a minimum on its own" do
      assert to_string(budget(5, nil, :gbp)) == "Min £5"
    end

    test "shows a range with the unit only once" do
      assert to_string(budget(5, 10, :eur)) == "5 - €10"
      assert to_string(budget(100, 250, :sek)) == "100 - 250 kr"
    end

    test "shows n/a without any amount" do
      assert to_string(budget(nil, nil, :usd)) == "n/a"
    end
  end

  describe "Budget on a Group" do
    @describetag feature: :groups

    @tag lead?: true
    test "is stored with its amounts and currency", %{lead: lead} do
      args = %{name: "Budget Santa", budget: %{min: "5", max: "1000.00", currency: "SEK"}}

      assert {:ok, %Group{id: group_id}} = Groups.create_group(args, actor: lead)

      assert %Group{budget: %Budget{min: min, max: max, currency: :sek}} =
               Groups.get_group_by_id!(group_id, actor: lead)

      assert Decimal.eq?(min, 5)
      assert Decimal.eq?(max, 1000)
    end

    @tag lead?: true
    test "needs a maximum and a currency", %{lead: lead} do
      for budget <- [%{max: 10}, %{currency: "SEK"}] do
        assert {:error, %Ash.Error.Invalid{}} =
                 Groups.create_group(%{name: "Budget Santa", budget: budget}, actor: lead)
      end
    end

    @tag lead?: true
    test "refuses amounts below one", %{lead: lead} do
      for budget <- [%{max: 0, currency: "SEK"}, %{min: 0, max: 10, currency: "SEK"}] do
        assert {:error, %Ash.Error.Invalid{}} =
                 Groups.create_group(%{name: "Budget Santa", budget: budget}, actor: lead)
      end
    end

    @tag lead?: true
    test "refuses an unknown currency", %{lead: lead} do
      budget = %{max: 10, currency: "XYZ"}

      assert {:error, %Ash.Error.Invalid{}} =
               Groups.create_group(%{name: "Budget Santa", budget: budget}, actor: lead)
    end
  end
end
