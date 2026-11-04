defmodule SecretSantaGenerator.Common do
  @moduledoc """
  Generator helper functions that are commonly used by all generators
  """

  import Ash.Generator, except: [generate: 1, generate_many: 2]

  @doc """
  Returns a `StreamData` that generates `true` or `false` at random
  """
  def bool() do
    repeating(fn -> :rand.uniform(2) == 1 end)
  end

  @doc """
  A helper to unify my generator workflow
  """
  def common_generator_setup(resource, opts) do
    {actor, action, defaults, overrides, _opts} =
      extract_basics(opts, :create)

    generator_opts = [
      defaults: defaults,
      overrides: overrides,
      actor: actor,
    ]

    changeset_generator(resource, action, generator_opts)
  end

  @doc """
  Merges the passed `value` into `path`, of the `Keyword` passed as
  `outer`.

  NOTE: `value_as_default?` changes whether to override or treat the
  value as a default if none was already set
  """
  def deep_merge(outer, path, value, value_as_default?) do
    update_in(outer, path, &merge(&1, value, value_as_default?))
  end

  @doc """
  Generates an email that is unique across the test session
  """
  def email() do
    repeating(fn ->
      "account_#{System.unique_integer([:positive])}@secret-santa.test"
    end)
  end

  @doc """
  Extracts the common basics from `opts`, applying `default_action` as
  the action if one is not passed
  """
  def extract_basics(opts, default_action) do
    {actor, opts} = Keyword.pop(opts, :actor, nil)
    {action, opts} = Keyword.pop(opts, :action, default_action)
    {defaults, opts} = Keyword.pop(opts, :defaults, [])
    {overrides, opts} = Keyword.pop(opts, :overrides, %{})

    {actor, action, defaults, overrides, opts}
  end

  @doc """
  Takes `count` from the generator
  """
  def gen(generator, count) do
    Ash.Generator.generate_many(generator, count)
  end

  @doc """
  Generates a unique key of size `size`
  """
  def key(size \\ 32) do
    size
    |> :crypto.strong_rand_bytes()
    |> Base.encode64()
  end

  @doc """
  Merges the `Keyword` structures `current` and `value`
  """
  def merge(current, value, value_as_default?)
  def merge(nil, value, _value_as_default?), do: value
  def merge(current, value, true), do: Keyword.merge(value, current)
  def merge(current, value, false), do: Keyword.merge(current, value)

  @doc """
  Generates a random Base64 encoded string
  """
  def random_string_b64(size \\ 32) do
    size
    |> :crypto.strong_rand_bytes()
    |> Base.encode64()
  end

  @doc """
  Generates a random integer from `1` up to `max`
  """
  def random_int(max) do
    :rand.uniform(max)
  end

  @doc """
  Generates/takes a random amount from the `generator` source, up to a maximum
  of `max`
  """
  def take_random!(_generator, max) when max <= 0 do
    raise ArgumentError, description: "`max` needs to be above 0! Got #{max}"
  end

  def take_random!(generator, max) when max > 0 do
    Ash.Generator.generate_many(generator, random_int(max))
  end

  @doc """
  A shortcut for `c:StreamData.repeatedly/1`
  """
  def repeating(fun) do
    StreamData.repeatedly(fun)
  end

  @doc """
  Takes `count` from the generator
  """
  def take(generator, count) do
    Enum.take(generator, count)
  end

  @doc """
  Takes one from the `generator_sequence`
  """
  def take_one(generator_sequence) do
    generator_sequence
    |> Enum.take(1)
    |> List.first()
  end
end
