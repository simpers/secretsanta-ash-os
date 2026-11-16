defmodule SecretSanta.MixProject do
  use Mix.Project

  @ash_deps ~w(ash ash_authentication ash_authentication_phoenix ash_phoenix ash_postgres)a
  @ash_fork_owner "simpers"

  # Deps in private repositories, which are only fetched with `GET_PRIV_DEPS=true`
  @private_deps ~w(fixer)a

  def project do
    [
      app: :secret_santa,
      version: version(),
      elixir: "~> 1.19",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps() |> resolve_ash_deps() |> reject_private_deps(),
      docs: docs(),
      releases: releases(),
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {SecretSanta.Application, []},
      extra_applications: [:logger, :runtime_tools],
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(:dev), do: ["lib", "priv/repo/seeds"]
  defp elixirc_paths(_), do: ["lib"]

  defp version() do
    [
      read_version_file(),
      resolve_git_sha_env(),
    ]
    |> Stream.reject(&(is_nil(&1) or &1 == ""))
    |> Enum.join("-")
  end

  @components ~w(component components)a

  defp docs() do
    [
      main: "SecretSanta",
      source_ref: "v#{version()}",
      formatters: ["html"],
      output: "priv/static/doc",

      # Grouping
      groups_for_docs: [
        Components: &(&1[:kind] in @components or &1[:type] in @components),
      ],
    ]
  end

  defp releases() do
    [
      secret_santa: [
        version: version(),
        applications: [secret_santa: :permanent],
        include_executables_for: [:unix],
        include_erts: true,
        strip_beams: true,
        quiet: false,
        steps: [:assemble, :tar],
      ],
    ]
  end

  defp read_version_file() do
    Path.join(__DIR__, "VERSION")
    |> File.read!()
    |> String.trim()
  end

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps() do
    [
      # Tmp
      {:fixer,
       git: "git@github.com:simpers/fixer", ref: "1619bbd75d15", only: :dev, optional: true},

      # Ash
      {:ash, "~> 3.37"},
      # WebAuthn, until team-alembic/ash_authentication#1178 and
      # team-alembic/ash_authentication_phoenix#780 are released
      {:ash_authentication,
       github: "simpers/ash_authentication", branch: "feat/webauthn-no-identity", override: true},
      {:ash_authentication_phoenix,
       github: "simpers/ash_authentication_phoenix",
       branch: "feat/webauthn-no-identity",
       override: true},
      {:ash_phoenix, "~> 2.3"},
      {:ash_postgres, "~> 2.16"},

      # cache
      {:nebulex, "~> 3.1"},

      # certificates
      {:castore, "~> 1.0", override: true},

      # clustering
      {:dns_cluster, "~> 0.2"},

      # data & formats
      {:gettext, "~> 1.0"},
      {:jason, "~> 1.2"},
      {:nanoid, "~> 2.1"},
      {:number, "~> 1.0"},
      # `number` caps decimal at 2.x, but Ecto 3.14, and so recent Ash, needs
      # 3.x. Decimal 3 only tightened its precision defaults, and `number`
      # calls nothing it changed.
      {:decimal, "~> 3.0", override: true},
      {:picosat_elixir, "~> 0.2.3"},
      {:stream_data, "~> 1.2"},

      # database stuff
      {:ecto_sql, "~> 3.10"},
      {:phoenix_ecto, "~> 4.4"},
      {:postgrex, ">= 0.0.0"},

      # email
      {:swoosh, "~> 1.3"},

      # http client
      {:finch, "~> 0.18"},

      # http server
      {:bandit, "~> 1.0"},
      {:phoenix, "~> 1.8"},
      {:phoenix_html, "~> 4.0"},
      {:plug_early_hints, "~> 0.1"},
      {:remote_ip, "~> 1.0"},

      # liveview
      {:phoenix_live_view, "~> 1.0", override: true},

      # oban
      {:oban, "~> 2.16"},

      # telemetry
      {:telemetry, "~> 1.0"},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},

      # OpenTelmetry
      {:opentelemetry, "~> 1.5"},
      {:opentelemetry_api, "~> 1.2"},
      {:opentelemetry_bandit, "~> 0.2"},
      {:opentelemetry_ecto, "~> 1.2"},
      {:opentelemetry_exporter, "~> 1.6"},
      {:opentelemetry_finch, "~> 0.2"},
      {:opentelemetry_phoenix, "~> 2.0"},
      {:opentelemetry_semantic_conventions, "~> 1.27", override: true},
      {:opentelemetry_tesla, "~> 2.4"},

      # {:opentelemetry_dataloader, "~> 0.1"},
      # {:opentelemetry_nebulex, "~> 0.1"},

      {:eqrcode, "~> 0.2"},

      # Spark & Splode
      {:spark, "~> 2.6", override: true},
      {:splode, "~> 0.3", override: true},

      # tools
      {:credo, "~> 1.7", only: :dev},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:faker, "~> 0.19", only: [:test]},
      {:floki, ">= 0.36.2", only: :test},
      {:freedom_formatter, "~> 2.1", only: [:dev, :test]},
      # {:freedom_formatter, path: "../freedom_formatter", only: [:dev, :test]},
      {:hammox, "~> 1.0", only: :test},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},
      {:igniter, "~> 0.5", only: :dev},
      {:phoenix_live_dashboard, "~> 0.8"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:sourceror, "~> 1.7", only: [:dev, :test]},
      {:tailwind, "~> 0.4", runtime: Mix.env() == :dev},
    ]
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      seed: ["run priv/repo/seeds.exs"],
      setup: ["deps.get", "ecto.setup", "assets.setup", "assets.build"],
      "ecto.setup": ["ecto.create", "ecto.migrate"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      "assets.setup": ["tailwind.install --if-missing", "esbuild.install --if-missing"],
      "assets.build": ["tailwind default", "esbuild default"],
      "assets.deploy": ["tailwind default --minify", "esbuild default --minify", "phx.digest"],
    ]
  end

  # Lets the Ash dependencies come from somewhere other than Hex, without
  # touching `deps/0`, which has to stay a literal list for Igniter to edit it.
  #
  #     ASH_AUTHENTICATION_BRANCH=feat/webauthn-no-identity mix deps.get
  #     ASH_AUTHENTICATION_PATH=../ash-framework/aa mix deps.get
  #
  # The variables are named after the app. A `_BRANCH` is looked up on the fork
  # of `@ash_fork_owner`, and a `_PATH` wins over a `_BRANCH`. Other Ash
  # packages require these from Hex, hence the `override: true`.
  defp resolve_ash_deps(deps) do
    Enum.map(deps, fn dep ->
      if elem(dep, 0) in @ash_deps, do: resolve_ash_dep(dep), else: dep
    end)
  end

  defp resolve_ash_dep(dep) do
    app = elem(dep, 0)
    prefix = app |> Atom.to_string() |> String.upcase()

    case {System.get_env("#{prefix}_PATH"), System.get_env("#{prefix}_BRANCH")} do
      {nil, nil} ->
        dep

      {nil, branch} ->
        {app, github: "#{@ash_fork_owner}/#{app}", branch: branch, override: true}

      {path, _branch} ->
        {app, path: path, override: true}
    end
  end

  # Anyone without access to the private repositories can still fetch and build
  # the project. Set `GET_PRIV_DEPS=true`, e.g. in `mise.local.toml`, to get them.
  defp reject_private_deps(deps) do
    if get_private_deps?() do
      deps
    else
      Enum.reject(deps, &(elem(&1, 0) in @private_deps))
    end
  end

  defp get_private_deps?(), do: System.get_env("GET_PRIV_DEPS") == "true"

  defp resolve_git_sha_env() do
    System.get_env("GIT_VERSION_SHA", "dev")
    |> String.trim()
  end
end
