defmodule LoyaltyExchange.Exchange.Pipeline do
  use Broadway
  require Logger

  alias LoyaltyExchange.Exchange.{Processor, QueueProducer}

  def start_link(_opts) do
    Broadway.start_link(__MODULE__,
      name: __MODULE__,
      producer: [
        module: {QueueProducer, []},
        concurrency: 1
      ],
      processors: [
        default: [concurrency: 4]
      ],
      batchers: [
        default: [batch_size: 10, batch_timeout: 1_000, concurrency: 2]
      ]
    )
  end

  @impl true
  def handle_message(_processor, %Broadway.Message{data: transaction_id} = message, _context) do
    case Processor.process(transaction_id) do
      {:ok, transaction} ->
        Logger.info("Exchange #{transaction_id} completed: #{transaction.from_amount} -> #{transaction.to_amount}")
        message

      {:error, reason} ->
        Logger.warning("Exchange #{transaction_id} failed: #{inspect(reason)}")
        Broadway.Message.failed(message, reason)
    end
  end

  @impl true
  def handle_batch(_batcher, messages, _batch_info, _context) do
    messages
  end
end
