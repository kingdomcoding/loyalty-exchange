defmodule LoyaltyExchange.Exchange.ExchangeRate do
  use Ash.Resource,
    domain: LoyaltyExchange.Exchange,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshJsonApi.Resource]

  postgres do
    table "exchange_rates"
    repo LoyaltyExchange.Repo
  end

  json_api do
    type "exchange-rate"
  end

  attributes do
    uuid_primary_key :id

    attribute :rate, :float, allow_nil?: false, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  identities do
    identity :unique_pair, [:from_program_id, :to_program_id]
  end

  relationships do
    belongs_to :from_program, LoyaltyExchange.Programs.Program, allow_nil?: false, public?: true
    belongs_to :to_program, LoyaltyExchange.Programs.Program, allow_nil?: false, public?: true
  end

  actions do
    defaults [:read, :destroy]

    create :create do
      accept [:rate]
      argument :from_program_id, :uuid, allow_nil?: false
      argument :to_program_id, :uuid, allow_nil?: false
      change manage_relationship(:from_program_id, :from_program, type: :append)
      change manage_relationship(:to_program_id, :to_program, type: :append)

      validate {LoyaltyExchange.Exchange.Validations.PositiveRate, []}
    end

    create :upsert do
      accept [:rate]
      argument :from_program_id, :uuid, allow_nil?: false
      argument :to_program_id, :uuid, allow_nil?: false
      change manage_relationship(:from_program_id, :from_program, type: :append)
      change manage_relationship(:to_program_id, :to_program, type: :append)
      upsert? true
      upsert_identity :unique_pair
      upsert_fields [:rate]

      change after_action(fn _changeset, record, _context ->
        LoyaltyExchange.Exchange.RateServer.refresh()
        {:ok, record}
      end)
    end

    read :all do
      prepare build(load: [:from_program, :to_program])
    end
  end
end
