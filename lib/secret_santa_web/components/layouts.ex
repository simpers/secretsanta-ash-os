defmodule SecretSantaWeb.Layouts do
  @moduledoc """
  This module holds different layouts used by your application.

  See the `layouts` directory for all templates available.
  The "root" layout is a skeleton rendered as part of the
  application router. The "app" layout is set as the default
  layout on both `use SecretSantaWeb, :controller` and
  `use SecretSantaWeb, live_view: <session_requirements>`.
  """

  use SecretSantaWeb, :html

  alias SecretSanta.Users.UserProfile

  embed_templates "layouts/*"

  @doc """
  A layout that includes an admin navbar
  """
  attr :flash, :map,
    required: false,
    default: %{}

  attr :actor, :any,
    required: false,
    default: nil

  attr :user_profile, UserProfile,
    required: false,
    default: nil

  slot :inner_block, required: true

  def admin(assigns) do
    ~H"""
    <.admin_navbar actor={@actor} user_profile={@user_profile} />

    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-2xl space-y-4">
        {render_slot(@inner_block)}
      </div>
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  The main layout of `SecretSantaWeb`
  """
  attr :flash, :map,
    required: false,
    default: %{}

  attr :actor, :any,
    required: false,
    default: nil

  attr :user_profile, UserProfile,
    required: false,
    default: nil

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <.navbar actor={@actor} user_profile={@user_profile} />

    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-4xl space-y-4">
        {render_slot(@inner_block)}
      </div>
    </main>

    <.flash_group flash={@flash} />
    <header class="px-4 sm:px-6 lg:px-8">
      <div class="flex items-center justify-between border-b border-zinc-100 py-3 text-sm">
        <div class="flex items-center gap-4 text-brand text-sm font-semibold">
          <a href="/">
            <h3>SecretSanta</h3>
          </a>
          <p class="bg-brand/5 text-brand rounded-full px-2 font-medium leading-6">
            v{Application.spec(:secret_santa, :vsn)}
          </p>
        </div>
        <div class="flex items-center gap-4 font-semibold leading-6 text-zinc-900">
          <%= if !is_nil(@current_account) do %>
            <%= if !is_nil(@current_account.user_profile) do %>
              <span class="px-3 py-2 text-sm font-medium text-brand rounded-md">
                {"#{@current_account.user_profile.name}"}
              </span>
              -
            <% end %>
            <span class="px-3 py-2 text-sm font-medium text-brand rounded-md">
              {"#{@current_account.email}"}
            </span>
            <a
              href={~p"/sign-out"}
              class="rounded-lg bg-zinc-100 px-2 py-1 text-[0.8125rem] font-semibold leading-6 text-zinc-900 hover:bg-zinc-200/80 active:text-zinc-900/70"
            >
              Sign out
            </a>
          <% else %>
            <a
              href={~p"/sign-in"}
              class="rounded-lg bg-zinc-100 px-2 py-1 text-[0.8125rem] font-semibold leading-6 text-zinc-900 hover:bg-zinc-200/80 active:text-zinc-900/70"
            >
              Sign in
            </a>
          <% end %>
        </div>
      </div>
    </header>
    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-2xl">
        <.flash_group flash={@flash} />
        {@inner_content}
      </div>
    </main>
    """
  end

  @doc """
  The main layout of `SecretSantaWeb`
  """
  attr :flash, :map,
    required: false,
    default: %{}

  slot :inner_block, required: true

  def app_no_navbar(assigns) do
    ~H"""
    <main class="px-4 py-20 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-4xl space-y-4">
        {render_slot(@inner_block)}
      </div>
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  The navbar layout of `SecretSantaWeb`
  """

  attr :actor, :any,
    required: false,
    default: nil

  attr :user_profile, UserProfile,
    required: false,
    default: nil

  def navbar(assigns) do
    ~H"""
    <header class={navbar_classes()}>
      <div class="navbar-start">
        <a href="/" class="flex-1 flex flex-row items-center gap-2">
          <span class="text-sm font-semibold">v{Application.spec(:lpe, :vsn)}</span>
        </a>
      </div>
      <div class="navbar-end">
        <.dropdown_menu actor={@actor} user_profile={@user_profile} />
      </div>
    </header>
    """
  end

  @doc """
  The admin navbar component of `SecretSantaWeb`
  """

  attr :actor, :any,
    required: false,
    default: nil

  attr :user_profile, UserProfile,
    required: false,
    default: nil

  def admin_navbar(assigns) do
    ~H"""
    <header class={navbar_classes()}>
      <div class="flex-1">
        <a href="/" class="flex-1 flex flex-row items-center gap-2">
          <span class="text-sm font-semibold">v{Application.spec(:lpe, :vsn)}</span>
          <span class="text-sm font-semibold">Admin</span>
        </a>
      </div>
      <.dropdown_menu actor={@actor} user_profile={@user_profile} />
    </header>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """

  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 h-3 w-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Hang in there while we get back on track")}
        <.icon name="hero-arrow-path" class="ml-1 h-3 w-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  # # #
  # ! Private functions
  # # #

  defp navbar_classes() do
    "navbar bg-base-300 px-4 py-2 sm:py-4 lg:py-6 sm:px-6 lg:px-8"
  end
end
