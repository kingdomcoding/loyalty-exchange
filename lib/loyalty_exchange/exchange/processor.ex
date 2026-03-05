defmodule LoyaltyExchange.Exchange.Processor do
  @moduledoc """
  Processes a pending exchange transaction atomically:
  1. Mark transaction as processing
  2. Debit source balance
  3. Credit destination balance
  4. Mark transaction as completed

  Uses Repo.transaction to ensure all-or-nothing semantics.
  """

  alias LoyaltyExchange.Repo
  alias LoyaltyExchange.Exchange, as: ExchangeDomain
  alias LoyaltyExchange.Programs, as: ProgramsDomain

  def process(transaction_id) do
    {:ok, transaction} = ExchangeDomain.get_transaction(transaction_id)

    case transaction.status do
      :pending -> do_process(transaction)
      _other -> {:ok, transaction}
    end
  end

  defp do_process(transaction) do
    Repo.transaction(fn ->
      # 1. Mark as processing
      {:ok, _} = ExchangeDomain.mark_processing(transaction)

      # 2. Find or create source balance, then debit
      source_balance = find_or_create_balance!(transaction.member_id, transaction.from_program_id, 0)

      case ProgramsDomain.debit_balance(source_balance, transaction.from_amount) do
        {:ok, _} -> :ok
        {:error, error} -> Repo.rollback({:insufficient_balance, error})
      end

      # 3. Find or create destination balance, then credit
      dest_balance = find_or_create_balance!(transaction.member_id, transaction.to_program_id, 0)
      {:ok, _} = ProgramsDomain.credit_balance(dest_balance, transaction.to_amount)

      # 4. Mark as completed
      {:ok, completed} = ExchangeDomain.mark_completed(transaction)
      completed
    end)
    |> case do
      {:ok, completed} ->
        {:ok, completed}

      {:error, {:insufficient_balance, _}} ->
        ExchangeDomain.mark_failed(transaction, "insufficient_balance")
        {:error, :insufficient_balance}

      {:error, reason} ->
        ExchangeDomain.mark_failed(transaction, inspect(reason))
        {:error, reason}
    end
  end

  defp find_or_create_balance!(member_id, program_id, default_points) do
    case ProgramsDomain.get_balance(member_id, program_id) do
      {:ok, [balance | _]} ->
        balance

      {:ok, []} ->
        {:ok, balance} = ProgramsDomain.create_balance(member_id, program_id, default_points)
        balance
    end
  end
end
