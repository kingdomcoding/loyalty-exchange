defmodule LoyaltyExchange.Exchange.Queue do
  @moduledoc """
  Simple in-memory queue backed by a GenServer.
  In production, replace with BroadwaySQS.Producer or BroadwayRabbitMQ.Producer.
  """
  use GenServer

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  def enqueue(transaction_id) do
    GenServer.cast(__MODULE__, {:enqueue, transaction_id})
  end

  def dequeue(demand) do
    GenServer.call(__MODULE__, {:dequeue, demand})
  end

  @impl true
  def init(_opts), do: {:ok, :queue.new()}

  @impl true
  def handle_cast({:enqueue, transaction_id}, queue) do
    {:noreply, :queue.in(transaction_id, queue)}
  end

  @impl true
  def handle_call({:dequeue, demand}, _from, queue) do
    {items, remaining} = dequeue_n(queue, demand, [])
    {:reply, items, remaining}
  end

  defp dequeue_n(queue, 0, acc), do: {Enum.reverse(acc), queue}

  defp dequeue_n(queue, n, acc) do
    case :queue.out(queue) do
      {{:value, item}, rest} -> dequeue_n(rest, n - 1, [item | acc])
      {:empty, queue} -> {Enum.reverse(acc), queue}
    end
  end
end
