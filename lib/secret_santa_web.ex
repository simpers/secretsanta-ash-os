defmodule SecretSantaWeb do
  @moduledoc """
  The entrypoint for defining your web interface, such
  as controllers, components, channels, and so on.

  This can be used in your application as:

      use SecretSantaWeb, :controller
      use SecretSantaWeb, :html

  The definitions below will be executed for every controller,
  component, etc, so keep them short and clean, focused
  on imports, uses and aliases.

  Do NOT define functions inside the quoted expressions
  below. Instead, define additional modules and import
  those modules here.
  """

  def static_paths(), do: ~w(assets doc fonts images favicon.ico robots.txt)

  def channel() do
    quote do
      use Phoenix.Channel
    end
  end

  def components(import_components \\ []) do
    quote do
      use Phoenix.Component
      use Gettext, backend: SecretSantaWeb.Gettext

      use SecretSantaWeb.ImportComponents, unquote(import_components)
    end
  end

  def controller() do
    quote do
      use Phoenix.Controller,
        formats: [:html, :json],
        layouts: [html: SecretSantaWeb.Layouts]

      import Plug.Conn

      unquote(verified_routes())
    end
  end

  def live_component(import_components \\ []) do
    quote do
      use Phoenix.LiveComponent

      unquote(html_helpers())

      use SecretSantaWeb.ImportComponents, unquote(import_components)
    end
  end

  def live_handler() do
    quote do
      import Phoenix.Component
      import Phoenix.LiveView

      unquote(html_helpers())
    end
  end

  def live_view(session_type, components \\ []) do
    quote do
      use Phoenix.LiveView

      use SecretSantaWeb.ImportComponents, unquote(components)

      unquote(__MODULE__).unquote(session_type)()
      unquote(html_helpers())
    end
  end

  def html() do
    quote do
      use Phoenix.Component

      # Import convenience functions from controllers
      import Phoenix.Controller,
        only: [get_csrf_token: 0, view_module: 1, view_template: 1]

      # Include general helpers for rendering HTML
      unquote(html_helpers())
    end
  end

  def router() do
    quote do
      use Phoenix.Router, helpers: true

      # Import common connection and controller functions to use in pipelines
      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  def verified_routes() do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: SecretSantaWeb.Endpoint,
        router: SecretSantaWeb.Router,
        statics: SecretSantaWeb.static_paths()
    end
  end

  @doc """
  A macro to add an `:on_mount` to a `Phoenix.LiveView` that checks that the
  user is an admin
  """
  defmacro admin_required() do
    quote do
      on_mount {SecretSantaWeb.LiveUserAuth, :live_admin_required}
    end
  end

  @doc """
  A macro to add an `:on_mount` to a `Phoenix.LiveView` that configures the
  `Phoenix.LiveView` session for both when a user is present and not
  """
  defmacro user_optional() do
    quote do
      on_mount {SecretSantaWeb.LiveUserAuth, :live_user_optional}
    end
  end

  @doc """
  A macro to add an `:on_mount` to a `Phoenix.LiveView` that checks that a
  user is present
  """
  defmacro user_required() do
    quote do
      on_mount {SecretSantaWeb.LiveUserAuth, :live_user_required}
    end
  end

  @doc """
  A macro to add an `:on_mount` to a `Phoenix.LiveView` that checks that no
  registered user is present
  """
  defmacro no_user_required() do
    quote do
      on_mount {SecretSantaWeb.LiveUserAuth, :live_no_user}
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/live_view/etc.
  """
  defmacro __using__(:live_view) do
    raise "When creating LiveViews, it is required to pass one of the following:\n`:user_optional` | `:user_required` | `:no_user_required`"
  end

  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end

  defmacro __using__([:components | rest]) do
    comps = Keyword.get(rest, :comps, [])

    apply(__MODULE__, :components, [comps])
  end

  @types_with_opts ~w(live_component live_view)a

  defmacro __using__(keywords) when is_list(keywords) do
    {type, session_type} =
      cond do
        Keyword.has_key?(keywords, :live_component) and Keyword.has_key?(keywords, :live_view) ->
          raise CompileError, message: "can only pass one of #{inspect(@types_with_opts)}"

        Keyword.has_key?(keywords, :live_component) ->
          {:live_component, nil}

        session_type = Keyword.get(keywords, :live_view) ->
          {:live_view, session_type}

        true ->
          raise CompileError,
            message: "passing a list is only valid for LiveComponent or LiveView modules"
      end

    components =
      keywords
      |> Keyword.get(:comps, [])
      |> List.wrap()

    apply(__MODULE__, type, [session_type, components])
  end

  # # #
  # ! Private functions
  # # #

  defp html_helpers() do
    quote do
      use Gettext, backend: :secret_santa

      # Helper macros need to be required
      use SecretSantaWeb.Utils.LiveHelpers

      # HTML escaping functionality
      import Phoenix.HTML

      # Core UI components and translation

      import SecretSantaWeb.ButtonComponents
      import SecretSantaWeb.CoreComponents

      # Shortcut for generating JS commands

      alias Phoenix.LiveView.JS

      alias SecretSantaWeb.Layouts

      # Routes generation with the ~p sigil
      unquote(verified_routes())
    end
  end
end
