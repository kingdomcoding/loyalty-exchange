defmodule LoyaltyExchangeWeb.Router do
  use LoyaltyExchangeWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/" do
    pipe_through :browser

    get "/", LoyaltyExchangeWeb.PageController, :index
  end

  scope "/api" do
    pipe_through :api

    get "/live_data", LoyaltyExchangeWeb.PageController, :live_data
    get "/health", LoyaltyExchangeWeb.HealthController, :index
    get "/open_api", LoyaltyExchangeWeb.OpenApiController, :index
    post "/members", LoyaltyExchangeWeb.MemberController, :create
    get "/members/:member_id/balances", LoyaltyExchangeWeb.MemberController, :balances
    post "/members/:member_id/deposit", LoyaltyExchangeWeb.DepositController, :create
    post "/exchanges", LoyaltyExchangeWeb.ExchangeController, :create
    get "/exchanges/:id", LoyaltyExchangeWeb.ExchangeController, :show
    forward "/", LoyaltyExchangeWeb.AshJsonApiRouter
  end
end
