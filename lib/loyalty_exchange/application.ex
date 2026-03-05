defmodule LoyaltyExchange.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      LoyaltyExchangeWeb.Telemetry,
      LoyaltyExchange.Repo,
      {DNSCluster, query: Application.get_env(:loyalty_exchange, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: LoyaltyExchange.PubSub},
      # Start a worker by calling: LoyaltyExchange.Worker.start_link(arg)
      # {LoyaltyExchange.Worker, arg},
      # Start to serve requests, typically the last entry
      LoyaltyExchangeWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: LoyaltyExchange.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    LoyaltyExchangeWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
