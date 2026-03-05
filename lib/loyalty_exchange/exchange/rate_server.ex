defmodule LoyaltyExchange.Exchange.RateServer do
  use GenServer
  require Logger

  alias LoyaltyExchange.Exchange, as: ExchangeDomain

  @table :exchange_rates_cache
  @refresh_interval :timer.minutes(5)

  # --- Client API ---

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Look up the exchange rate between two programs.
  Reads directly from ETS -- no GenServer bottleneck.
  """
  def get_rate(from_program_id, to_program_id) do
    case :ets.lookup(@table, {from_program_id, to_program_id}) do
      [{_key, rate}] -> {:ok, rate}
      [] -> {:error, :rate_not_found}
    end
  end

  @doc "Force a refresh of all rates from the database."
  def refresh do
    GenServer.cast(__MODULE__, :refresh)
  end

  # --- Server Callbacks ---

  @impl true
  def init(_opts) do
    table = :ets.new(@table, [:set, :named_table, :protected, read_concurrency: true])
    load_rates(table)
    schedule_refresh()
    {:ok, %{table: table}}
  end

  @impl true
  def handle_cast(:refresh, state) do
    load_rates(state.table)
    {:noreply, state}
  end

  @impl true
  def handle_info(:refresh, state) do
    load_rates(state.table)
    schedule_refresh()
    {:noreply, state}
  end

  # --- Private ---

  defp load_rates(table) do
    case ExchangeDomain.list_rates() do
      {:ok, rates} ->
        Enum.each(rates, fn rate ->
          :ets.insert(table, {{rate.from_program_id, rate.to_program_id}, rate.rate})
        end)

        Logger.info("RateServer loaded #{length(rates)} exchange rates into cache")

      {:error, error} ->
        Logger.error("RateServer failed to load rates: #{inspect(error)}")
    end
  end

  defp schedule_refresh do
    Process.send_after(self(), :refresh, @refresh_interval)
  end
end
