defmodule LoyaltyExchangeWeb.ExchangeController do
  use LoyaltyExchangeWeb, :controller

  alias LoyaltyExchange.Exchange, as: ExchangeDomain

  def create(conn, %{"member_id" => member_id, "from_program_id" => from_program_id, "to_program_id" => to_program_id, "from_amount" => from_amount, "idempotency_key" => idempotency_key}) do
    case ExchangeDomain.request_exchange(member_id, from_program_id, to_program_id, from_amount, idempotency_key) do
      {:ok, transaction} ->
        conn
        |> put_status(:created)
        |> json(%{data: %{
          id: transaction.id,
          status: transaction.status,
          from_amount: transaction.from_amount,
          to_amount: transaction.to_amount,
          rate_applied: transaction.rate_applied,
          idempotency_key: transaction.idempotency_key
        }})

      {:error, error} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: inspect(error)})
    end
  end

  def show(conn, %{"id" => id}) do
    case ExchangeDomain.get_transaction(id) do
      {:ok, transaction} ->
        json(conn, %{data: %{
          id: transaction.id,
          status: transaction.status,
          from_amount: transaction.from_amount,
          to_amount: transaction.to_amount,
          rate_applied: transaction.rate_applied,
          idempotency_key: transaction.idempotency_key,
          failure_reason: transaction.failure_reason
        }})

      {:error, _} ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "transaction not found"})
    end
  end
end
