defmodule SecretSantaGenerator.GroupsGenerator do
  @moduledoc """
  Generators related to the `SecretSanta.Accounts` domain
  """

  import Ash.Generator, only: [mixed_map: 2]

  import SecretSantaGenerator.Common

  alias SecretSanta.Groups.Group

  @doc """
  A generic `Group` generator
  """
  def group(opts \\ []) do
    defaults = []

    opts =
      opts
      |> deep_merge([:defaults], defaults, true)
      |> Keyword.put_new(:action, :create)

    common_generator_setup(Group, opts)
  end

  @doc """
  Generates an input map for creating an `Group`
  """
  def group_input(overrides \\ %{}, optional_keys \\ []) do
    %{}
    |> Map.merge(overrides)
    |> mixed_map(optional_keys)
  end
end
