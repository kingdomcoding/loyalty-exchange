defmodule LoyaltyExchange.Programs do
  use Ash.Domain,
    extensions: [AshJsonApi.Domain]

  json_api do
    routes do
      base_route "/programs", LoyaltyExchange.Programs.Program do
        index :active
        get :read
        post :create
      end

      base_route "/members", LoyaltyExchange.Programs.Member do
        index :read
        get :read
        post :create
      end

      base_route "/members/:member_id/balances", LoyaltyExchange.Programs.Balance do
        index :for_member
      end
    end
  end

  resources do
    resource LoyaltyExchange.Programs.Program do
      define :create_program, action: :create, args: [:name, :code, :currency]
      define :list_programs, action: :active
      define :list_programs_sorted, action: :all_sorted
      define :get_program, action: :read, get_by: [:id]
      define :get_program_by_code, action: :by_code, args: [:code]
    end

    resource LoyaltyExchange.Programs.Member do
      define :create_member, action: :create, args: [:external_id, :email, :name]
      define :list_members, action: :read
      define :list_members_sorted, action: :all_sorted
      define :get_member, action: :read, get_by: [:id]
      define :get_member_by_external_id, action: :by_external_id, args: [:external_id]
    end

    resource LoyaltyExchange.Programs.Balance do
      define :create_balance, action: :create, args: [:member_id, :program_id, :points]
      define :credit_balance, action: :credit, args: [:amount]
      define :debit_balance, action: :debit, args: [:amount]
      define :list_balances_for_member, action: :for_member, args: [:member_id]
      define :get_balance, action: :get_by_member_and_program, args: [:member_id, :program_id]
    end
  end
end
