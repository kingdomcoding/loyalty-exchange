alias LoyaltyExchange.Programs, as: ProgramsDomain
alias LoyaltyExchange.Exchange, as: ExchangeDomain

# Idempotent helper: find existing program by code or create it
find_or_create_program = fn name, code, currency ->
  case ProgramsDomain.get_program_by_code(code) do
    {:ok, [program | _]} -> program
    _ ->
      {:ok, program} = ProgramsDomain.create_program(name, code, currency)
      program
  end
end

# Idempotent helper: find existing member by external_id or create
find_or_create_member = fn external_id, email, name ->
  require Ash.Query
  case LoyaltyExchange.Programs.Member
       |> Ash.Query.filter(external_id == ^external_id)
       |> Ash.read() do
    {:ok, [member | _]} -> member
    _ ->
      {:ok, member} = ProgramsDomain.create_member(external_id, email, name)
      member
  end
end

# Idempotent helper: find or create balance
find_or_create_balance = fn member_id, program_id, points ->
  case ProgramsDomain.get_balance(member_id, program_id) do
    {:ok, [_ | _]} -> :exists
    _ -> ProgramsDomain.create_balance(member_id, program_id, points)
  end
end

# --- Programs ---
sky  = find_or_create_program.("SkyMiles Airways", "SKY", "miles")
shop = find_or_create_program.("ShopRewards Plus", "SHOP", "points")
stay = find_or_create_program.("StayLoyalty Hotels", "STAY", "nights")
fuel = find_or_create_program.("FuelSaver Card", "FUEL", "litres")

# --- Exchange Rates (upsert is already idempotent) ---
ExchangeDomain.upsert_rate(sky.id, shop.id, 2.5)    # 1 SkyMile = 2.5 ShopPoints
ExchangeDomain.upsert_rate(shop.id, sky.id, 0.3)    # 1 ShopPoint = 0.3 SkyMiles
ExchangeDomain.upsert_rate(sky.id, stay.id, 0.8)    # 1 SkyMile = 0.8 StayNights
ExchangeDomain.upsert_rate(stay.id, sky.id, 1.1)    # 1 StayNight = 1.1 SkyMiles
ExchangeDomain.upsert_rate(shop.id, fuel.id, 1.5)   # 1 ShopPoint = 1.5 FuelLitres
ExchangeDomain.upsert_rate(fuel.id, shop.id, 0.6)   # 1 FuelLitre = 0.6 ShopPoints

# --- Members ---
alice = find_or_create_member.("USR-001", "alice@example.com", "Alice Chen")
bob   = find_or_create_member.("USR-002", "bob@example.com", "Bob Mueller")

# --- Initial Balances ---
find_or_create_balance.(alice.id, sky.id, 10_000)
find_or_create_balance.(alice.id, shop.id, 5_000)
find_or_create_balance.(bob.id, stay.id, 3_000)
find_or_create_balance.(bob.id, fuel.id, 2_000)

IO.puts("""

Seeded (idempotent):
  4 loyalty programs (SKY, SHOP, STAY, FUEL)
  6 exchange rates
  2 members (Alice, Bob) with initial balances

Try:
  curl localhost:4300/api/programs
  curl localhost:4300/api/members
""")
