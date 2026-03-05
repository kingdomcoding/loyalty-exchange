defmodule LoyaltyExchange.Exchange do
  use Ash.Domain,
    extensions: [AshJsonApi.Domain]

  json_api do
    routes do
      base_route "/rates", LoyaltyExchange.Exchange.ExchangeRate do
        index :all
        post :upsert
      end
    end
  end

  resources do
    resource LoyaltyExchange.Exchange.ExchangeRate do
      define :create_rate, action: :create, args: [:from_program_id, :to_program_id, :rate]
      define :upsert_rate, action: :upsert, args: [:from_program_id, :to_program_id, :rate]
      define :list_rates, action: :all
    end

    resource LoyaltyExchange.Exchange.Transaction do
      define :create_transaction, action: :create, args: [:member_id, :from_program_id, :to_program_id, :from_amount, :to_amount, :rate_applied, :status, :idempotency_key]
      define :mark_processing, action: :mark_processing
      define :mark_completed, action: :mark_completed
      define :mark_failed, action: :mark_failed, args: [:failure_reason]
      define :get_by_idempotency_key, action: :by_idempotency_key, args: [:idempotency_key]
      define :transaction_stats, action: :stats
      define :list_transactions_by_member, action: :by_member, args: [:member_id]
      define :get_transaction, action: :get_with_details, get_by: [:id]
      define :process_exchange, action: :process_exchange, args: [:transaction_id]
      define :request_exchange, action: :request_exchange, args: [:member_id, :from_program_id, :to_program_id, :from_amount, :idempotency_key]
    end
  end
end
