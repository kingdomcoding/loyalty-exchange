defmodule LoyaltyExchange.Programs.Balance do
  use Ash.Resource,
    domain: LoyaltyExchange.Programs,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshJsonApi.Resource]

  postgres do
    table "balances"
    repo LoyaltyExchange.Repo

    custom_statements do
      statement :points_non_negative do
        up "ALTER TABLE balances ADD CONSTRAINT points_must_be_non_negative CHECK (points >= 0)"
        down "ALTER TABLE balances DROP CONSTRAINT points_must_be_non_negative"
      end
    end
  end

  json_api do
    type "balance"
  end

  attributes do
    uuid_primary_key :id

    attribute :points, :integer, allow_nil?: false, default: 0, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  identities do
    identity :unique_member_program, [:member_id, :program_id]
  end

  relationships do
    belongs_to :member, LoyaltyExchange.Programs.Member, allow_nil?: false, public?: true
    belongs_to :program, LoyaltyExchange.Programs.Program, allow_nil?: false, public?: true
  end

  actions do
    defaults [:read]

    create :create do
      accept [:points]
      argument :member_id, :uuid, allow_nil?: false
      argument :program_id, :uuid, allow_nil?: false
      change manage_relationship(:member_id, :member, type: :append)
      change manage_relationship(:program_id, :program, type: :append)
    end

    update :credit do
      require_atomic? false
      accept []
      argument :amount, :integer, allow_nil?: false

      validate {LoyaltyExchange.Programs.Validations.PositiveAmount, attribute: :amount}

      change fn changeset, _context ->
        amount = Ash.Changeset.get_argument(changeset, :amount)
        current = Ash.Changeset.get_attribute(changeset, :points) || 0
        Ash.Changeset.force_change_attribute(changeset, :points, current + amount)
      end
    end

    update :debit do
      require_atomic? false
      accept []
      argument :amount, :integer, allow_nil?: false

      validate {LoyaltyExchange.Programs.Validations.PositiveAmount, attribute: :amount}
      validate {LoyaltyExchange.Programs.Validations.SufficientBalance, []}

      change fn changeset, _context ->
        amount = Ash.Changeset.get_argument(changeset, :amount)
        current = Ash.Changeset.get_attribute(changeset, :points) || 0
        Ash.Changeset.force_change_attribute(changeset, :points, current - amount)
      end
    end

    read :for_member do
      argument :member_id, :uuid, allow_nil?: false
      filter expr(member_id == ^arg(:member_id))
      prepare build(load: [:program])
    end

    read :get_by_member_and_program do
      argument :member_id, :uuid, allow_nil?: false
      argument :program_id, :uuid, allow_nil?: false
      filter expr(member_id == ^arg(:member_id) and program_id == ^arg(:program_id))
    end
  end
end
