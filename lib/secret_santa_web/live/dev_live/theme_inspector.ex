defmodule SecretSantaWeb.DevLive.ThemeInspector do
  @moduledoc """
  A `Phoenix.LiveView` to just inspect the available themes
  """

  use SecretSantaWeb,
    live_view: :user_required

  require Logger

  @colors [:primary, :secondary, :neutral, :success, :info, :warning, :error]

  @impl Phoenix.LiveView
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:themes, SecretSantaWeb.Themes.all())
     |> assign(:colors, @colors)}
  end

  @impl Phoenix.LiveView
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} actor={actor_from_assigns(assigns)} user_profile={@current_user}>
      <div class="flex-auto items-center justify-center">
        <div class="flex flex-row items-center justify-center">
          <.header class="text-4xl">Toasts</.header>
        </div>
        <ul class="flex flex-row items-center justify-center gap-2">
          <li :for={flash_type <- [:success, :info, :warning, :error]}>
            <.button variant={to_string(flash_type)} phx-click={flash_type}>
              {flash_type |> to_string() |> String.capitalize()}
            </.button>
          </li>
        </ul>
      </div>
      <div class="w-full">
        <p class="font-fyran text-5xl">Theme Inspector</p>
        <div id="theme-list" class="flex flex-row gap-2 p-2 ">
          <div
            :for={theme <- @themes}
            data-theme={theme.value}
            class="flex flex-col gap-2 flex-auto items-center justify-center rounded-2 border border-secondary"
          >
            <.header>{theme.label}</.header>

            <ul class="list items-center">
              <li :for={color <- @colors} class="m-2 ">
                <div class={["card w-36 bg-neutral", txtc(color)]}>
                  <div class="card-body items-center text-center">
                    <h2 class="card-title">{color |> to_string() |> String.capitalize()}!</h2>
                    <p>Neutral card bg</p>
                    <div class="card-actions justify-end">
                      <button class={["btn", btn(color)]}>Yes</button>
                    </div>
                  </div>
                </div>
              </li>
            </ul>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @flash_types ~w(success info warning error)

  @impl Phoenix.LiveView
  def handle_event(flash_type, _uri, socket) when flash_type in @flash_types do
    Logger.debug("Setting flash to #{flash_type}!")

    {:noreply,
     socket
     |> put_flash(String.to_existing_atom(flash_type), "Test!")}
  end

  # # #
  # ! Private functions
  # # #

  defp btn(:error), do: "btn-error"
  defp btn(:info), do: "btn-info"
  defp btn(:neutral), do: "btn-neutral"
  defp btn(:primary), do: "btn-primary"
  defp btn(:secondary), do: "btn-secondary"
  defp btn(:success), do: "btn-success"
  defp btn(:warning), do: "btn-warning"

  defp txtc(:error), do: "text-error-content"
  defp txtc(:info), do: "text-info-content"
  defp txtc(:neutral), do: "text-neutral-content"
  defp txtc(:primary), do: "text-primary-content"
  defp txtc(:secondary), do: "text-secondary-content"
  defp txtc(:success), do: "text-success-content"
  defp txtc(:warning), do: "text-warning-content"
end
