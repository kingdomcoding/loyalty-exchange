defmodule LoyaltyExchange.Exchange.Transaction do
  use Ash.Resource,
    domain: LoyaltyExchange.Exchange,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshJsonApi.Resource]

  postgres do
    table "transactions"
    repo LoyaltyExchange.Repo
  end

  json_api do
    type "transaction"
  end

  attributes do
    uuid_primary_key :id

    attribute :from_amount, :integer, allow_nil?: false, public?: true
    attribute :to_amount, :integer, allow_nil?: false, public?: true
    attribute :rate_applied, :float, allow_nil?: false, public?: true
    attribute :status, :atom,
      constraints: [one_of: [:pending, :processing, :completed, :failed]],
      default: :pending,
      allow_nil?: false,
      public?: true
    attribute :idempotency_key, :string, allow_nil?: false, public?: true
    attribute :failure_reason, :string, public?: true

    create_timestamp :inserted_at
    update_timestamp :updated_at
  end

  identities do
    identity :unique_idempotency_key, [:idempotency_key]
  end

  relationships do
    belongs_to :member, LoyaltyExchange.Programs.Member, allow_nil?: false, public?: true
    belongs_to :from_program, LoyaltyExchange.Programs.Program, allow_nil?: false, public?: true
    belongs_to :to_program, LoyaltyExchange.Programs.Program, allow_nil?: false, public?: true
  end

  actions do
    defaults [:read]

    create :create do
      accept [:from_amount, :to_amount, :rate_applied, :status, :idempotency_key]
      argument :member_id, :uuid, allow_nil?: false
      argument :from_program_id, :uuid, allow_nil?: false
      argument :to_program_id, :uuid, allow_nil?: false
      change manage_relationship(:member_id, :member, type: :append)
      change manage_relationship(:from_program_id, :from_program, type: :append)
      change manage_relationship(:to_program_id, :to_program, type: :append)
    end

    update :mark_processing do
      require_atomic? false
      accept []
      change set_attribute(:status, :processing)
    end

    update :mark_completed do
      require_atomic? false
      accept []
      change set_attribute(:status, :completed)
    end

    update :mark_failed do
      require_atomic? false
      accept [:failure_reason]
      change set_attribute(:status, :failed)
    end

    read :by_member do
      argument :member_id, :uuid, allow_nil?: false
      filter expr(member_id == ^arg(:member_id))
      prepare build(load: [:from_program, :to_program], sort: [inserted_at: :desc])
    end

    read :get_with_details do
      get? true
      prepare build(load: [:member, :from_program, :to_program])
    end

    action :request_exchange, :struct do
      constraints instance_of: LoyaltyExchange.Exchange.Transaction

      argument :member_id, :uuid, allow_nil?: false
      argument :from_program_id, :uuid, allow_nil?: false
      argument :to_program_id, :uuid, allow_nil?: false
      argument :from_amount, :integer, allow_nil?: false
      argument :idempotency_key, :string, allow_nil?: false

      run fn input, _context ->
        member_id = input.arguments.member_id
        from_program_id = input.arguments.from_program_id
        to_program_id = input.arguments.to_program_id
        from_amount = input.arguments.from_amount
        idempotency_key = input.arguments.idempotency_key

        # Idempotency: return existing transaction if key already used
        require Ash.Query
        query = LoyaltyExchange.Exchange.Transaction |> Ash.Query.filter(idempotency_key == ^idempotency_key)
        case Ash.read(query) do
          {:ok, [existing | _]} ->
            {:ok, existing}

          {:ok, []} ->
            with {:ok, rate} <- LoyaltyExchange.Exchange.RateServer.get_rate(from_program_id, to_program_id) do
              to_amount = floor(from_amount * rate)

              case LoyaltyExchange.Exchange.create_transaction(
                member_id,
                from_program_id,
                to_program_id,
                from_amount,
                to_amount,
                rate,
                :pending,
                idempotency_key
              ) do
                {:ok, transaction} ->
                  LoyaltyExchange.Exchange.Queue.enqueue(transaction.id)
                  {:ok, transaction}

                {:error, error} ->
                  {:error, error}
              end
            end
        end
      end
    end
  end
end
