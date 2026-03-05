defmodule LoyaltyExchange.Exchange.QueueProducer do
  use GenStage
  alias LoyaltyExchange.Exchange.Queue

  @poll_interval 500

  def start_link(opts), do: GenStage.start_link(__MODULE__, opts)

  @impl true
  def init(_opts) do
    {:producer, %{demand: 0}, dispatcher: GenStage.DemandDispatcher}
  end

  @impl true
  def handle_demand(incoming_demand, %{demand: pending} = state) do
    new_demand = incoming_demand + pending
    {messages, remaining_demand} = fetch_messages(new_demand)
    maybe_schedule_poll(remaining_demand)
    {:noreply, messages, %{state | demand: remaining_demand}}
  end

  @impl true
  def handle_info(:poll, %{demand: demand} = state) do
    {messages, remaining_demand} = fetch_messages(demand)
    maybe_schedule_poll(remaining_demand)
    {:noreply, messages, %{state | demand: remaining_demand}}
  end

  defp fetch_messages(demand) when demand > 0 do
    transaction_ids = Queue.dequeue(demand)

    messages =
      Enum.map(transaction_ids, fn id ->
        %Broadway.Message{
          data: id,
          acknowledger: {__MODULE__, :ack_id, id}
        }
      end)

    {messages, demand - length(messages)}
  end

  defp fetch_messages(0), do: {[], 0}

  def ack(:ack_id, _successful, _failed), do: :ok

  defp maybe_schedule_poll(demand) when demand > 0 do
    Process.send_after(self(), :poll, @poll_interval)
  end

  defp maybe_schedule_poll(_), do: :ok
end
