defmodule LoyaltyExchangeWeb.DepositController do
  use LoyaltyExchangeWeb, :controller

  alias LoyaltyExchange.Programs, as: ProgramsDomain

  def create(conn, %{"member_id" => member_id, "program_id" => program_id, "amount" => amount}) do
    case ProgramsDomain.get_balance(member_id, program_id) do
      {:ok, [balance | _]} ->
        {:ok, updated} = ProgramsDomain.credit_balance(balance, amount)
        json(conn, %{data: %{id: updated.id, points: updated.points, program_id: updated.program_id}})

      {:ok, []} ->
        {:ok, balance} = ProgramsDomain.create_balance(member_id, program_id, amount)
        conn |> put_status(:created) |> json(%{data: %{id: balance.id, points: balance.points, program_id: balance.program_id}})
    end
  end
end
