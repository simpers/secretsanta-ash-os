defmodule SecretSanta.Groups.Group do
  @moduledoc """
  A group of people playing Secret Santa.
  """

  use SecretSanta.Resource,
    domain: SecretSanta.Groups,
    authorizers: [Ash.Policy.Authorizer],
    data_layer: AshPostgres.DataLayer,
    extensions: [],
    notifiers: [
      Ash.Notifier.PubSub,
    ]

  alias SecretSanta.Changes.AppendLeadAsParticipant
  alias SecretSanta.Changes.ShuffleGroup
  alias SecretSanta.Groups.Budget
  alias SecretSanta.Groups.Pair
  alias SecretSanta.Groups.UserGroup
  alias SecretSanta.Users.UserProfile

  @accept_create [
    :budget,
    :desc,
    :name,
    :starts_on,
  ]

  @manage_participants_relationship [
    on_lookup: :relate,
    on_no_match: {:create, :create_by_invitation},
    on_match: :ignore,
    on_missing: :ignore,
  ]

  # Withdrawing an invitation removes it, rather than using the join resource's
  # primary destroy, which is a soft delete
  @remove_participants_relationship [
    type: :remove,
    on_match: {:unrelate, :destroy},
  ]

  @default_loads [
    :all_user_assocs,
    :all_users,
    :invitee_count,
    :invitees,
    :lead_santa,
    :participant_count,
    :participants,
    :rejection_count,
    :rejections,
    :user_count,
  ]

  resource do
    description "A resource representing a group of people that are playing Secret Santa."

    short_name :group
    plural_name :groups
  end

  actions do
    get_by_id prepare: [load: @default_loads]
    list_actions prepare: [load: @default_loads]

    soft_delete()

    create :create do
      primary? true
      accept @accept_create

      argument :invited_users, {:array, :map} do
        allow_nil? false
        default []
      end

      change relate_actor(:lead_santa, allow_nil?: false, field: :user_profile)
      change manage_relationship(:invited_users, :all_users, @manage_participants_relationship)
      change AppendLeadAsParticipant
    end

    read :read do
      primary? true
    end

    update :update do
      require_atomic? true
      accept [:budget, :desc]
    end

    update :invite_participants do
      require_atomic? false

      argument :participants, {:array, :map}, allow_nil?: false

      change load(@default_loads)
      change load(all_users: [:account])
      change manage_relationship(:participants, :all_users, @manage_participants_relationship)
    end

    update :invite_participants_by_ids do
      require_atomic? false

      argument :ids, {:array, :nanoid}, allow_nil?: false

      change manage_relationship(:ids, :all_users, @manage_participants_relationship)
    end

    update :uninvite_participants do
      require_atomic? false

      argument :participants, {:array, :map}, allow_nil?: false

      change manage_relationship(:participants, :all_users, @remove_participants_relationship)
    end

    update :uninvite_participants_by_ids do
      require_atomic? false

      argument :ids, {:array, :nanoid}, allow_nil?: false

      change manage_relationship(:ids, :all_users, @remove_participants_relationship)
    end

    update :shuffle do
      primary? false
      accept []
      require_atomic? false

      change {ShuffleGroup, [data_key: :participants]}
    end

    destroy :destroy do
      primary? false
    end
  end

  attributes do
    nanoid()
    timestamps()
    deleted_at()

    attribute :name, :string do
      allow_nil? false
      public? true

      constraints max_length: 64
    end

    attribute :desc, :string do
      allow_nil? true
      public? true

      constraints min_length: 32, max_length: 2048
    end

    attribute :budget, Budget do
      allow_nil? true
      public? true

      default nil
    end

    attribute :budget_desc, :string do
      allow_nil? true
      public? true

      constraints max_length: 512
    end

    attribute :starts_on, :date do
      allow_nil? true
      public? true
    end

    attribute :pairs, {:array, Pair} do
      allow_nil? false
      public? true

      default []
    end
  end

  aggregates do
    count :invitee_count, :invitees
    count :participant_count, :participants
    count :rejection_count, :rejections
    count :user_count, :all_users
  end

  calculations do
    calculate :can_shuffle, :boolean, expr(participant_count > 2)
  end

  relationships do
    belongs_to :lead_santa, UserProfile do
      public? true
      allow_nil? false
    end

    has_many :all_user_assocs, UserGroup do
      public? true

      description """
      The user-association relationship underlying all many-to-many
      relationships between groups and users.
      """

      destination_attribute :group_id
    end

    has_many :invitee_assocs, UserGroup do
      description "Invitations that have been neither accepted nor rejected."

      destination_attribute :group_id

      filter expr(is_nil(accepted_at) and is_nil(rejected_at))
    end

    has_many :participant_assocs, UserGroup do
      description "Invitations that have been accepted."

      destination_attribute :group_id

      filter expr(not is_nil(accepted_at))
    end

    has_many :rejection_assocs, UserGroup do
      description "Invitations that have been rejected."

      destination_attribute :group_id

      filter expr(not is_nil(rejected_at))
    end

    many_to_many :all_users, UserProfile do
      public? true
      join_relationship :all_user_assocs

      source_attribute_on_join_resource :group_id
      destination_attribute_on_join_resource :user_id
    end

    many_to_many :invitees, UserProfile do
      public? true
      join_relationship :invitee_assocs

      source_attribute_on_join_resource :group_id
      destination_attribute_on_join_resource :user_id
    end

    many_to_many :participants, UserProfile do
      public? true
      join_relationship :participant_assocs

      source_attribute_on_join_resource :group_id
      destination_attribute_on_join_resource :user_id
    end

    many_to_many :rejections, UserProfile do
      public? true
      join_relationship :rejection_assocs

      source_attribute_on_join_resource :group_id
      destination_attribute_on_join_resource :user_id
    end
  end

  policies do
    admin_bypass()
    system_bypass()

    policy action_type(:read) do
      authorize_if relates_to_actor_via([:lead_santa, :account])
      authorize_if relates_to_actor_via([:all_users, :account])
    end

    policy action_type([:update, :destroy]) do
      authorize_if relates_to_actor_via([:lead_santa, :account])
    end

    policy action_type(:create) do
      authorize_if always()
    end
  end

  postgres do
    repo SecretSanta.Repo

    table "groups"

    references do
      reference :lead_santa,
        on_delete: :delete,
        on_update: :update,
        name: "group_to_lead_santa_fkey"
    end
  end
end
