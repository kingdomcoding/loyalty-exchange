defmodule LoyaltyExchange.Exchange.RateServerTest do
  use LoyaltyExchange.DataCase, async: false

  alias LoyaltyExchange.Programs, as: ProgramsDomain
  alias LoyaltyExchange.Exchange, as: ExchangeDomain
  alias LoyaltyExchange.Exchange.RateServer

  test "get_rate returns cached rate after upsert" do
    {:ok, p1} = ProgramsDomain.create_program("P1", "PP1", "points")
    {:ok, p2} = ProgramsDomain.create_program("P2", "PP2", "points")

    ExchangeDomain.upsert_rate(p1.id, p2.id, 3.5)
    Process.sleep(50)

    assert {:ok, 3.5} = RateServer.get_rate(p1.id, p2.id)
  end

  test "get_rate returns error for unknown pair" do
    assert {:error, :rate_not_found} = RateServer.get_rate(Ash.UUID.generate(), Ash.UUID.generate())
  end
end
