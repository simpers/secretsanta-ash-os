defmodule SecretSanta.Accounts.Account do
  @moduledoc """
  An `Ash.Resource` that represents a user account
  """

  use SecretSanta.Resource,
    domain: SecretSanta.Accounts,
    authorizers: [Ash.Policy.Authorizer],
    extensions: [
      AshAuthentication,
    ],
    notifiers: [
      Ash.Notifier.PubSub,
    ]

  require Ecto.Query

  import Ecto.Query

  alias SecretSanta.Accounts.Secrets
  alias SecretSanta.Accounts.Senders.SendMagicLink
  alias SecretSanta.Accounts.Token
  alias SecretSanta.Checks.ActorIsNil
  alias SecretSanta.Users.UserProfile

  @repo_table_name "accounts"

  @default_load [:user_profile]

  @manage_user_profile_opts [
    on_lookup: :relate,
    on_no_match: {:create, :create_by_sign_up},
    on_match: :error,
  ]

  resource do
    description """
    The account resource is responsible for authenticating a user of the
    system.
    """

    plural_name :accounts
  end

  actions do
    # Repeated-provided actions
    get_by_id prepare: [load: @default_load]
    get_by :email, prepare: [load: @default_load]
    list_actions prepare: [load: @default_load]
    list_by_ids()
    soft_delete()

    create :create_by_sign_up do
      primary? true
      accept [:email]

      argument :user_profile, :map do
        allow_nil? true
      end

      change manage_relationship(:user_profile, @manage_user_profile_opts)
    end

    create :create_by_invitation do
      primary? false
      accept [:email]
    end

    read :read do
      primary? true
    end

    action :request_magic_link do
      argument :email, :ci_string do
        allow_nil? false
      end

      prepare AshAuthentication.Strategy.MagicLink.RequestPreparation
      prepare build(load: @default_load)
    end

    update :update do
      primary? true
      accept [:*]
    end

    destroy :destroy do
      primary? false
    end

    action :destroy_by_emails do
      argument :emails, {:array, :string}, allow_nil?: false

      run fn input, _ ->
        emails = input.arguments.emails

        {_, nil} =
          from(a in @repo_table_name, where: a.email in ^emails)
          |> SecretSanta.Repo.delete_all()

        :ok
      end
    end
  end

  authentication do
    strategies do
      # https://hexdocs.pm/ash_authentication/dsl-ashauthentication-strategy-magiclink.html#authentication-strategies-magic_link
      magic_link do
        identity_field :email
        registration_enabled? true
        require_interaction? true
        # request_action_name :request_magic_link

        sender SendMagicLink
      end
    end

    tokens do
      enabled? true
      store_all_tokens? true
      require_token_presence_for_authentication? true
      signing_secret Secrets
      token_resource Token
    end
  end

  attributes do
    nanoid()

    timestamps()
    deleted_at()

    attribute :email, :ci_string do
      allow_nil? false
      public? true
      sensitive? true

      description """
      The user's email
      """
    end
  end

  identities do
    identity :email, [:email]
  end

  relationships do
    has_one :user_profile, UserProfile do
      allow_nil? true
      public? true

      description """
      The profile of the user associated with the account, which is a
      [`UserProfile`](`SecretSanta.Users.UserProfile`) struct.
      """
    end
  end

  policies do
    aa_bypass()
    admin_bypass()
    system_bypass()

    policy action(:create_by_invitation) do
      authorize_if actor_present()
    end

    policy action(:create_by_sign_up) do
      authorize_if ActorIsNil
    end

    policy action_type(:read) do
      authorize_if action(:invite_participants)
      authorize_if action(:invite_participants_by_ids)
      authorize_if expr(id == ^actor(:id))
    end
  end

  postgres do
    repo SecretSanta.Repo

    table @repo_table_name
  end
end
