defmodule SecretSanta.Users.UserProfile do
  @moduledoc false

  use SecretSanta.Resource,
    domain: SecretSanta.Users,
    authorizers: [Ash.Policy.Authorizer],
    notifiers: [
      Ash.Notifier.PubSub,
    ]

  alias SecretSanta.Accounts.Account
  alias SecretSanta.Groups.Group
  alias SecretSanta.Groups.UserGroup

  @manage_invitation_relationship [
    on_lookup: :relate,
    on_no_match: {:create, :create_by_invitation},
    on_match: :error,
    on_missing: :error,
  ]

  resource do
    description """
    The user profile resource is representing a user's profile in the
    """

    plural_name :user_profiles
  end

  actions do
    get_by_id prepare: [load: [:account]]
    list_actions prepare: [load: [:account]]
    list_by_ids prepare: [load: [:account]]
    soft_delete()

    create :create do
      primary? true
      accept [:name]
    end

    create :create_by_sign_up do
      primary? false
      accept [:name]
    end

    create :create_by_invitation do
      primary? false
      accept [:name]

      argument :account, :map do
        allow_nil? false
      end

      change manage_relationship(:account, @manage_invitation_relationship)
    end

    read :read do
      primary? true
    end

    update :update do
      primary? true
      accept [:name]
    end

    destroy :destroy do
      primary? false
    end
  end

  attributes do
    nanoid()

    timestamps public?: true

    deleted_at()

    attribute :name, :string do
      allow_nil? false
      public? true

      constraints max_length: 64
    end
  end

  relationships do
    belongs_to :account, Account do
      allow_nil? false
    end

    has_many :leading_groups, Group do
      public? true
      destination_attribute :lead_santa_id
    end

    has_many :group_memberships, UserGroup do
      public? true
      destination_attribute :user_id
    end

    many_to_many :groups, Group do
      public? true
      join_relationship :group_memberships

      source_attribute_on_join_resource :user_id
      destination_attribute_on_join_resource :group_id
    end
  end

  policies do
    aa_bypass()
    admin_bypass()
    system_bypass()

    always_create()

    policy action_type(:read) do
      authorize_if relates_to_actor_via(:account)
      authorize_if relates_to_actor_via([:groups, :lead_santa, :account])
      authorize_if relates_to_actor_via([:groups, :participants, :account])
      authorize_if relates_to_actor_via([:groups, :rejections, :account])
    end

    policy action_type([:update, :destroy]) do
      authorize_if relates_to_actor_via([:groups, :lead_santa, :account])
    end
  end

  postgres do
    repo SecretSanta.Repo

    table "user_profiles"

    references do
      reference :account,
        on_delete: :delete,
        on_update: :update,
        name: "user_profile_account_fkey"
    end
  end
end
