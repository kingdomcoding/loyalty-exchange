# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :loyalty_exchange,
  ecto_repos: [LoyaltyExchange.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true],
  ash_domains: [
    LoyaltyExchange.Programs,
    LoyaltyExchange.Exchange
  ]

# Allow AshJsonApi to render errors
config :mime, :types, %{
  "application/vnd.api+json" => ["json"]
}

config :mime, :extensions, %{
  "json" => "application/json"
}

# Configure the endpoint
config :loyalty_exchange, LoyaltyExchangeWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: LoyaltyExchangeWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: LoyaltyExchange.PubSub,
  live_view: [signing_salt: "1pDD7AU8"]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
