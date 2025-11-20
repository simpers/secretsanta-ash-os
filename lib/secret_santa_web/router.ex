defmodule SecretSantaWeb.Router do
  @moduledoc false

  use SecretSantaWeb, :router
  use AshAuthentication.Phoenix.Router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {SecretSantaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :load_from_session
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug :load_from_bearer
  end

  scope "/", SecretSantaWeb do
    pipe_through :browser

    scope "/admin" do
      import Phoenix.LiveDashboard.Router

      live_dashboard "/runtime",
        home_app: {"SecretSanta Runtime", :secret_santa},
        metrics: SecretSantaWeb.Telemetry
    end

    auth_routes AuthController, SecretSanta.Accounts.Account, path: "/auth"
    sign_out_route AuthController

    # Remove these if you'd like to use your own authentication views
    sign_in_route register_path: "/register",
                  reset_path: "/session/reset",
                  auth_routes_prefix: "/auth",
                  on_mount: [{SecretSantaWeb.LiveUserAuth, :live_no_user}],
                  overrides: [
                    SecretSantaWeb.AuthOverrides,
                    AshAuthentication.Phoenix.Overrides.Default,
                  ]

    # Remove this if you do not want to use the reset password feature
    reset_route auth_routes_prefix: "/auth",
                overrides: [
                  SecretSantaWeb.AuthOverrides,
                  AshAuthentication.Phoenix.Overrides.Default,
                ]

    scope "/" do
      ash_authentication_live_session :aa_session do
        scope "/dev" do
          live "/theme-inspector", DevLive.ThemeInspector
        end

        # Group View
        scope "/groups" do
          # Index
          live "/", GroupLive.Index, :index
          live "/new", GroupLive.Index, :new
          live "/:id/edit", GroupLive.Index, :edit

          # Show
          live "/:id", GroupLive.Show, :show
          live "/:id/show/edit", GroupLive.Show, :edit
        end

        # Home
        live "/", HomeLive
      end
    end
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:secret_santa, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).

    scope "/dev" do
      pipe_through :browser

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
