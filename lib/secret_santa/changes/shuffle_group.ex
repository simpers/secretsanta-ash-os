defmodule SecretSanta.Changes.ShuffleGroup do
  @moduledoc """
  An `Ash.Resource.Change` module that shuffles the `SecretSanta.Groups.Group`'s
  pairings.
  """

  use Ash.Resource.Change

  require Logger

  alias SecretSanta.Groups.Pair

  # With two people, each would just buy for the other
  @min_participants 3

  @impl true
  def change(changeset, [data_key: data_key], context) do
    Ash.Changeset.before_action(changeset, &shuffle_pairs(&1, data_key, context))
  end

  # ! private functions

  # Loads the participants fresh, since the record passed in may be stale
  defp shuffle_pairs(changeset, data_key, context) do
    with {:ok, record} <- Ash.load(changeset.data, data_key, Ash.Context.to_opts(context)),
         {:ok, pairs} <- record |> Map.fetch!(data_key) |> Enum.map(& &1.id) |> shuffle() do
      Ash.Changeset.force_change_attribute(changeset, :pairs, pairs)
    else
      {:error, :too_few_participants} ->
        Ash.Changeset.add_error(changeset,
          field: :pairs,
          message: "needs at least #{@min_participants} participants to shuffle"
        )

      {:error, error} ->
        Ash.Changeset.add_error(changeset, error)
    end
  end

  defp shuffle(user_ids) when length(user_ids) < @min_participants do
    {:error, :too_few_participants}
  end

  defp shuffle(user_ids) do
    shuffle_p(user_ids)
  end

  defp shuffle_p(user_ids) do
    user_ids
    |> pairing()
    |> validate_pairings()
    |> case do
      result = {:ok, _pairings} ->
        result

      {:error, :invalid_pairings} ->
        Logger.info("Reshuffling as somebody got themselves")
        shuffle_p(user_ids)
    end
  end

  defp pairing(user_ids) do
    [first | rest] = user_ids = Enum.shuffle(user_ids)

    user_ids
    |> Enum.zip(rest ++ [first])
    |> Enum.reduce(
      [],
      fn {lhs, rhs}, acc ->
        with {:ok, pair} <- Pair.create(%{participant_id: lhs, target_id: rhs}) do
          [pair | acc]
        end
      end
    )
  end

  defp validate_pairings(pairings) do
    pairings
    |> Enum.any?(&(&1.target_id == &1.participant_id))
    |> case do
      true ->
        {:error, :invalid_pairings}

      false ->
        {:ok, pairings}
    end
  end
end
