defmodule LoyaltyExchangeWeb.Router do
  use LoyaltyExchangeWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/api" do
    pipe_through :api

    post "/members/:member_id/deposit", LoyaltyExchangeWeb.DepositController, :create
    forward "/", LoyaltyExchangeWeb.AshJsonApiRouter
  end
end
