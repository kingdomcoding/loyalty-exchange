defmodule LoyaltyExchange.Programs.Program do
  use Ash.Resource,
    domain: LoyaltyExchange.Programs,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshJsonApi.Resource]

  postgres do
    table "programs"
    repo LoyaltyExchange.Repo
  end

  json_api do
    type "program"
  end

  attributes do
    uuid_primary_key :id

    attribute :name, :string, allow_nil?: false, public?: true
    attribute :code, :string, allow_nil?: false, public?: true
    attribute :currency, :string, default: "points", public?: true
    attribute :active, :boolean, default: true, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  identities do
    identity :unique_code, [:code]
  end

  relationships do
    has_many :balances, LoyaltyExchange.Programs.Balance
    has_many :from_rates, LoyaltyExchange.Exchange.ExchangeRate do
      destination_attribute :from_program_id
    end
  end

  actions do
    defaults [:read, :destroy]

    create :create do
      accept [:name, :code, :currency]

      change fn changeset, _context ->
        Ash.Changeset.before_action(changeset, fn changeset ->
          case Ash.Changeset.get_attribute(changeset, :code) do
            nil -> changeset
            code -> Ash.Changeset.force_change_attribute(changeset, :code, String.upcase(code))
          end
        end)
      end
    end

    update :update do
      accept [:name, :active]
    end

    read :all_sorted do
      prepare build(sort: [code: :asc])
    end

    read :by_code do
      argument :code, :string, allow_nil?: false
      filter expr(code == ^arg(:code))
    end

    read :active do
      filter expr(active == true)
    end
  end
end
