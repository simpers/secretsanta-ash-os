defmodule SecretSantaWeb.Themes do
  @moduledoc """
  All the themes!
  """

  @themes ~w(business cupcake dracula luxury night sunset)a
          |> Enum.into(%{}, &{&1, %{value: &1, label: &1 |> to_string() |> String.capitalize()}})

  @theme_keys Map.keys(@themes)

  def all(),
    do:
      @themes
      |> Map.values()
      |> Enum.sort_by(& &1.value)

  for theme_key <- @theme_keys do
    val = Macro.escape(@themes[theme_key])
    @compile {:inline, [{theme_key, 0}]}
    def unquote(theme_key)(), do: unquote(val)
  end

  @doc """
  Returns the name of the event that is dispatched when the theme is changed
  """
  def theme_changed_event(), do: "phx:set-theme"

  @doc """
  Returns the key to the default theme, as an atom
  """
  def default_theme(), do: :nord
end
