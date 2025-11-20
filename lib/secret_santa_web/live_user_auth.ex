defmodule SecretSantaWeb.LiveUserAuth do
  @moduledoc """
  Helpers for authenticating users in liveviews
  """

  use SecretSantaWeb, :verified_routes

  require Logger

  import Phoenix.Component

  alias SecretSanta.Accounts.Account
  alias SecretSanta.Actors

  @account_key :current_account
  @profile_key :profile

  @doc """
  The callback to run when mounting a Live Session
  """
  def on_mount(type, params, session, socket) do
    Logger.debug("[#{inspect(type)}] Mounting...")

    {:ok, socket} = maybe_assign_new_relationships(socket, socket.assigns[@account_key])

    on_mount_p(type, params, session, socket)
  end

  # # #
  # ! Private functions
  # # #

  defp assign_new_nils(socket) do
    socket
    |> assign_new(@account_key, fn -> nil end)
    |> assign_new(@profile_key, fn -> nil end)
  end

  defp maybe_assign_new_relationships(socket, nil) do
    {:ok, assign_new_nils(socket)}
  end

  defp maybe_assign_new_relationships(socket, account) do
    account
    |> Ash.load([user_profile: [:name]], actor: Actors.system())
    |> case do
      {:ok, %Account{user_profile: profile}} ->
        {:ok, assign(socket, %{@profile_key => profile})}

      _ ->
        maybe_assign_new_relationships(socket, nil)
    end
  end

  defp on_mount_p(
         :live_admin_required,
         _params,
         _session,
         socket
       ) do
    common_mount(socket, :redirect, true)
  end

  defp on_mount_p(:live_user_optional, _params, _session, socket) do
    {:cont, assign_new_nils(socket)}
  end

  defp on_mount_p(:live_user_required, _params, _session, socket) do
    common_mount(socket, :redirect)
  end

  defp on_mount_p(:live_no_user, _params, _session, socket) do
    common_mount(socket, :assign_nil)
  end

  defp common_mount(socket, on_missing, _require_admin? \\ false) do
    case on_missing do
      :assign_nil -> {:cont, assign_new_nils(socket)}
      :redirect -> {:halt, redirect(socket, ~p"/sign-in")}
    end
  end

  defp redirect(socket, to) do
    Phoenix.LiveView.redirect(socket, to: to)
  end
end
