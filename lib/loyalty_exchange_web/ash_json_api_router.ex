defmodule LoyaltyExchangeWeb.AshJsonApiRouter do
  use AshJsonApi.Router,
    domains: [
      LoyaltyExchange.Programs,
      LoyaltyExchange.Exchange
    ],
    open_api: "/open_api"
end
