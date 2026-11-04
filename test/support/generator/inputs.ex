defmodule SecretSantaGenerator.Inputs do
  @moduledoc """
  A set of pure input generators
  """

  import Ash.Generator,
    only: [mixed_map: 2]

  import SecretSantaGenerator.Common,
    only: [email: 0, repeating: 1]

  @doc """
  Generates an input map for creating an `Account`
  """
  def account_input(overrides \\ %{}, optional_keys \\ []) do
    %{email: email()}
    |> Map.merge(overrides)
    |> mixed_map(optional_keys)
  end

  @doc """
  Generates an input map for creating a profile for a user
  """
  def user_profile_input(overrides \\ %{}, optional_keys \\ []) do
    %{
      name: repeating(&Faker.Person.first_name/0),
    }
    |> Map.merge(overrides)
    |> mixed_map(optional_keys)
  end
end
