defmodule LoyaltyExchangeWeb.HealthController do
  use LoyaltyExchangeWeb, :controller

  def index(conn, _params) do
    db_status =
      try do
        Ecto.Adapters.SQL.query!(LoyaltyExchange.Repo, "SELECT 1")
        "connected"
      rescue
        _ -> "disconnected"
      end

    json(conn, %{
      status: "ok",
      version: Application.spec(:loyalty_exchange, :vsn) |> to_string(),
      database: db_status,
      uptime_seconds: :erlang.statistics(:wall_clock) |> elem(0) |> div(1000)
    })
  end
end
