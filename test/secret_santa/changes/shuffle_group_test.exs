defmodule SecretSanta.Changes.ShuffleGroupTest do
  @moduledoc false

  use ExUnit.Case, async: true

  alias SecretSanta.Changes.ShuffleGroup

  describe "atomic?/0" do
    test "returns true" do
      assert ShuffleGroup.atomic?() == true
    end
  end

  describe "atomic/3" do
    test "" do
    end
  end
end
