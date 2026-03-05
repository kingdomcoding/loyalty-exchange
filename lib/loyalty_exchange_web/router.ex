defmodule LoyaltyExchangeWeb.Router do
  use LoyaltyExchangeWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/api", LoyaltyExchangeWeb do
    pipe_through :api
  end
end
