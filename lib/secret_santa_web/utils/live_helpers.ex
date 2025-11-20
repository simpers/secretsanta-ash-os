defmodule SecretSantaWeb.Utils.LiveHelpers do
  @moduledoc """
  Convenience functions for accessing various data from a `Phoenix.LiveView`
  """

  use Gettext, backend: SecretSantaWeb.Gettext

  require Logger

  import SecretSantaWeb.Utils.AccountHelpers,
    only: [
      account_key: 0,
      actor_key: 0,
      profile_key: 0,
    ]

  alias Phoenix.Socket

  alias SecretSanta.Accounts.Account

  @compile {:inline,
   [
     account_from_assigns: 1,
     actor_from_assigns: 1,
     # actor_with_profile: 1,
     current_form: 1,
     profile_from_assigns: 1,
   ]}

  @default_quote_opts location: :keep, generated: true

  @account_key account_key()
  @actor_key actor_key()

  @doc """
  Returns `assigns[account_key()]`
  """
  def account_from_assigns(%_{assigns: assigns}) do
    account_from_assigns(assigns)
  end

  def account_from_assigns(assigns) do
    assigns[@account_key]
  end

  @doc """
  Returns `assigns[actor_key()]`
  """
  def actor_from_assigns(%_{assigns: assigns}) do
    actor_from_assigns(assigns)
  end

  def actor_from_assigns(assigns) do
    assigns[@actor_key]
  end

  # @doc """
  # Returns the current actor, with `[:account, :profile]` added to it, to make
  # resource management that requires the user's profile possible from the actor
  # """
  # def actor_with_profile(%Phoenix.LiveView.Socket{assigns: assigns}) do
  #   actor_with_profile(assigns)
  # end
  #
  # def actor_with_profile(%Phoenix.Socket{assigns: assigns}) do
  #   actor_with_profile(assigns)
  # end
  #
  # def actor_with_profile(assigns) do
  #   with actor = %Actor{} <- actor_from_assigns(assigns),
  #        account = %Account{} <- account_from_assigns(assigns),
  #        profile = %UserProfile{} <- profile_from_assigns(assigns) do
  #     %Actor{actor | account: %Account{account | profile: profile}}
  #   end
  # end

  @doc """
  Returns `assigns[actor_key()]`
  """
  def current_form(assigns) do
    assigns[:form]
  end

  @doc """
  Returns `assigns[profile_key()]`
  """
  def profile_from_assigns(assigns) do
    get_in(assigns, [profile_key()])
  end

  @doc """
  Assigns the `:page_title` to be the passed `title`

  NOTE: if omitted, `:title` is set to `"SecretSanta"`
  """
  def set_page_title(socket, title \\ "SecretSanta") do
    Phoenix.Component.assign(socket, :page_title, title)
  end

  @doc """
  Returns `true` if an actor can be found on the socket's assigns,
  otherwise returns `false`
  """
  def signed_in?(%Socket{assigns: %{@account_key => %Account{}}}) do
    true
  end

  def signed_in?(_socket) do
    false
    # actor_key = @actor_key
    # not is_nil(socket.assigns[actor_key])
  end

  @doc """
  Turns a bool into `"Yes"` or `"No"`, and passes it through `Gettext`
  """
  def yes_or_no(bool) do
    if bool do
      gettext("Yes")
    else
      gettext("No")
    end
  end

  defmacro __using__(_opts) do
    quote @default_quote_opts do
      import unquote(__MODULE__)
    end
  end
end
