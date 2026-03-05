defmodule LoyaltyExchange.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      LoyaltyExchangeWeb.Telemetry,
      LoyaltyExchange.Repo,
      {DNSCluster, query: Application.get_env(:loyalty_exchange, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: LoyaltyExchange.PubSub},
      LoyaltyExchange.Exchange.Queue,
      LoyaltyExchange.Exchange.RateServer,
      LoyaltyExchange.Exchange.Pipeline,
      LoyaltyExchangeWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: LoyaltyExchange.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    LoyaltyExchangeWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
