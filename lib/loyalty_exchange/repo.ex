defmodule LoyaltyExchange.Repo do
  use AshPostgres.Repo, otp_app: :loyalty_exchange

  def installed_extensions do
    ["uuid-ossp", "ash-functions"]
  end

  def min_pg_version do
    %Version{major: 16, minor: 0, patch: 0}
  end
end
