defmodule LoyaltyExchange.Programs.Member do
  use Ash.Resource,
    domain: LoyaltyExchange.Programs,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshJsonApi.Resource]

  postgres do
    table "members"
    repo LoyaltyExchange.Repo
  end

  json_api do
    type "member"
  end

  attributes do
    uuid_primary_key :id

    attribute :external_id, :string, allow_nil?: false, public?: true
    attribute :email, :string, allow_nil?: false, public?: true
    attribute :name, :string, allow_nil?: false, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  identities do
    identity :unique_external_id, [:external_id]
    identity :unique_email, [:email]
  end

  relationships do
    has_many :balances, LoyaltyExchange.Programs.Balance
    has_many :transactions, LoyaltyExchange.Exchange.Transaction
  end

  actions do
    defaults [:read, :destroy]

    read :all_sorted do
      prepare build(sort: [name: :asc])
    end

    read :by_external_id do
      argument :external_id, :string, allow_nil?: false
      filter expr(external_id == ^arg(:external_id))
    end

    create :create do
      accept [:external_id, :email, :name]
    end
  end
end
