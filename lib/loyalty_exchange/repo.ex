defmodule LoyaltyExchange.Repo do
  use Ecto.Repo,
    otp_app: :loyalty_exchange,
    adapter: Ecto.Adapters.Postgres
end
