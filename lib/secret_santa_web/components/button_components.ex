defmodule SecretSantaWeb.ButtonComponents do
  @moduledoc """
  A collection of button components
  """

  use Phoenix.Component
  use Gettext, backend: SecretSantaWeb.Gettext

  use SecretSantaWeb, :verified_routes

  require Logger

  @button_variants %{
    nil => "btn-primary btn-soft",
    "accent" => "btn-accent",
    "dropdown" => "btn-ghost",
    "dropdown-info" => "btn-info btn-ghost",
    "dropdown-success" => "btn-success btn-ghost",
    "dropdown-warning" => "btn-warning btn-ghost",
    "dropdown-error" => "btn-error btn-ghost",
    "neutral" => "btn-neutral",
    "primary" => "btn-primary",
    "popover" => "btn-soft",
    "secondary" => "btn-secondary",
    "info" => "btn-info",
    "success" => "btn-success",
    "warning" => "btn-warning",
    "error" => "btn-error",
  }

  @button_variant_keys @button_variants
                       |> Map.keys()
                       |> Enum.filter(&is_binary/1)

  @doc """
  Renders a button with navigation support.

  ## Examples

      <.button>Send!</.button>
      <.button phx-click="go" variant="primary">Send!</.button>
      <.button navigate={~p"/"}>Home</.button>
  """
  attr :class, :string
  attr :rest, :global, include: ~w(href navigate patch popovertarget style)
  attr :variant, :string, values: @button_variant_keys
  slot :inner_block, required: true

  def button(assigns = %{rest: rest}) do
    variants = @button_variants

    assigns =
      assigns
      |> assign(
        :class,
        [
          Map.fetch!(variants, assigns[:variant]),
          Map.get(assigns, :class),
        ]
      )

    if rest[:href] || rest[:navigate] || rest[:patch] do
      ~H"""
      <.link class={["btn", @class]} {@rest}>
        {render_slot(@inner_block)}
      </.link>
      """
    else
      ~H"""
      <button class={["btn", @class]} {@rest}>
        {render_slot(@inner_block)}
      </button>
      """
    end
  end
end
