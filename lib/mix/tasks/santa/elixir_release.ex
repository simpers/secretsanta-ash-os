defmodule Mix.Tasks.Santa.ElixirRelease do
  @shortdoc "Prints an Elixir release's version and source checksum"

  @moduledoc """
  Prints the version of an Elixir release and the SHA-256 of its source
  tarball, which `Dockerfile.alpine` builds Elixir from.

      mix santa.elixir_release          # the latest release
      mix santa.elixir_release 1.20.5   # a given release

  The output is the two lines to set in `Dockerfile.alpine`.
  """

  use Mix.Task

  @repo "elixir-lang/elixir"
  @user_agent ~c"secret_santa-elixir-release"

  @impl Mix.Task
  def run(args) do
    {:ok, _apps} = Application.ensure_all_started([:inets, :ssl])

    tag =
      case args do
        [] -> latest_tag!()
        [version] -> "v" <> String.trim_leading(version, "v")
        _args -> Mix.raise("Usage: mix santa.elixir_release [VERSION]")
      end

    checksum =
      "https://github.com/#{@repo}/archive/#{tag}.tar.gz"
      |> get!()
      |> sha256()

    Mix.shell().info("""
    ENV ELIXIR_VERSION="#{tag}"
    ARG ELIXIR_SHA256SUM="#{checksum}"\
    """)
  end

  # ! private functions

  defp latest_tag!() do
    "https://api.github.com/repos/#{@repo}/releases/latest"
    |> get!()
    |> JSON.decode!()
    |> Map.fetch!("tag_name")
  end

  defp get!(url) do
    request = {String.to_charlist(url), [{~c"user-agent", @user_agent}]}

    case :httpc.request(:get, request, [ssl: ssl_opts()], body_format: :binary) do
      {:ok, {{_version, 200, _reason}, _headers, body}} ->
        body

      {:ok, {{_version, status, _reason}, _headers, _body}} ->
        Mix.raise("GET #{url} answered #{status}")

      {:error, reason} ->
        Mix.raise("GET #{url} failed: #{inspect(reason)}")
    end
  end

  defp ssl_opts() do
    [
      verify: :verify_peer,
      cacerts: :public_key.cacerts_get(),
      customize_hostname_check: [
        match_fun: :public_key.pkix_verify_hostname_match_fun(:https),
      ],
    ]
  end

  defp sha256(data) do
    :sha256
    |> :crypto.hash(data)
    |> Base.encode16(case: :lower)
  end
end
