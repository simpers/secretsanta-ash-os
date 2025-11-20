defmodule SecretSantaWeb.HomeLive do
  @moduledoc """
  The landing page of [`SecretSanta`](https://secretsanta.simpers.codes)
  """

  use SecretSantaWeb,
    live_view: :user_optional

  # Events

  # Assign keys

  # Params

  # Msgs

  # Ash related

  @impl Phoenix.LiveView
  def mount(_params, _session, socket) do
    {:ok, set_page_title(socket)}
  end

  @impl Phoenix.LiveView
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} actor={nil} user_profile={@user_profile}>
      <.header>
        {gettext("Welcome to SecretSanta")}
        <:actions>
          <.button variant="primary" navigate={~p"/groups/new"}>
            <.icon name="hero-plus" />{gettext("New group")}
          </.button>
        </:actions>
      </.header>
    </Layouts.app>
    """
  end

  # # #
  # ! Private functions
  # # #
end
