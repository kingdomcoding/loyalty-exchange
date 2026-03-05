defmodule LoyaltyExchange.Exchange.ProcessorTest do
  use LoyaltyExchange.DataCase, async: false

  alias LoyaltyExchange.Programs, as: ProgramsDomain
  alias LoyaltyExchange.Exchange, as: ExchangeDomain
  alias LoyaltyExchange.Exchange.Processor

  setup do
    {:ok, from_prog} = ProgramsDomain.create_program("Program A", "AAA", "points")
    {:ok, to_prog} = ProgramsDomain.create_program("Program B", "BBB", "points")
    {:ok, member} = ProgramsDomain.create_member("ext-1", "test@test.com", "Test User")

    ExchangeDomain.upsert_rate(from_prog.id, to_prog.id, 2.0)
    Process.sleep(50)

    {:ok, _balance} = ProgramsDomain.create_balance(member.id, from_prog.id, 1000)

    %{from_prog: from_prog, to_prog: to_prog, member: member}
  end

  test "processes a pending transaction atomically", ctx do
    {:ok, txn} = ExchangeDomain.create_transaction(
      ctx.member.id, ctx.from_prog.id, ctx.to_prog.id,
      100, 200, 2.0, :pending, "test-key-1"
    )

    {:ok, completed} = Processor.process(txn.id)

    assert completed.status == :completed

    {:ok, [from_bal | _]} = ProgramsDomain.get_balance(ctx.member.id, ctx.from_prog.id)
    assert from_bal.points == 900

    {:ok, [to_bal | _]} = ProgramsDomain.get_balance(ctx.member.id, ctx.to_prog.id)
    assert to_bal.points == 200
  end

  test "fails with insufficient balance", ctx do
    {:ok, txn} = ExchangeDomain.create_transaction(
      ctx.member.id, ctx.from_prog.id, ctx.to_prog.id,
      99_999, 199_998, 2.0, :pending, "test-key-2"
    )

    {:error, :insufficient_balance} = Processor.process(txn.id)

    {:ok, failed} = ExchangeDomain.get_transaction(txn.id)
    assert failed.status == :failed
  end

  test "idempotent -- skips already completed transactions", ctx do
    {:ok, txn} = ExchangeDomain.create_transaction(
      ctx.member.id, ctx.from_prog.id, ctx.to_prog.id,
      50, 100, 2.0, :pending, "test-key-3"
    )

    {:ok, _} = Processor.process(txn.id)
    {:ok, second} = Processor.process(txn.id)
    assert second.status == :completed
  end
end
