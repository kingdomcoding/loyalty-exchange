defmodule LoyaltyExchange.Exchange.Processor do
  @moduledoc """
  Delegates exchange processing to the Transaction.process_exchange
  generic action, which runs inside an Ash-managed transaction.
  Handles failure marking outside the transaction boundary.
  """

  alias LoyaltyExchange.Exchange, as: ExchangeDomain

  def process(transaction_id) do
    case ExchangeDomain.process_exchange(transaction_id) do
      {:ok, result} ->
        {:ok, result}

      {:error, %Ash.Error.Unknown{errors: [%{error: "unknown error: :insufficient_balance"} | _]}} ->
        {:ok, transaction} = ExchangeDomain.get_transaction(transaction_id)
        ExchangeDomain.mark_failed(transaction, "insufficient_balance")
        {:error, :insufficient_balance}

      {:error, error} ->
        {:ok, transaction} = ExchangeDomain.get_transaction(transaction_id)
        ExchangeDomain.mark_failed(transaction, inspect(error))
        {:error, error}
    end
  end
end
