defmodule SecretSanta.Groups.BudgetTest do
  @moduledoc false

  use ExUnit.Case, async: true

  alias SecretSanta.Groups.Budget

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
end
