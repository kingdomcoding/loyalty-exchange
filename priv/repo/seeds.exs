alias LoyaltyExchange.Programs, as: ProgramsDomain
alias LoyaltyExchange.Exchange, as: ExchangeDomain

# --- Programs ---
{:ok, sky}  = ProgramsDomain.create_program("SkyMiles Airways", "SKY", "miles")
{:ok, shop} = ProgramsDomain.create_program("ShopRewards Plus", "SHOP", "points")
{:ok, stay} = ProgramsDomain.create_program("StayLoyalty Hotels", "STAY", "nights")
{:ok, fuel} = ProgramsDomain.create_program("FuelSaver Card", "FUEL", "litres")

# --- Exchange Rates ---
ExchangeDomain.upsert_rate(sky.id, shop.id, 2.5)    # 1 SkyMile = 2.5 ShopPoints
ExchangeDomain.upsert_rate(shop.id, sky.id, 0.3)    # 1 ShopPoint = 0.3 SkyMiles
ExchangeDomain.upsert_rate(sky.id, stay.id, 0.8)    # 1 SkyMile = 0.8 StayNights
ExchangeDomain.upsert_rate(stay.id, sky.id, 1.1)    # 1 StayNight = 1.1 SkyMiles
ExchangeDomain.upsert_rate(shop.id, fuel.id, 1.5)   # 1 ShopPoint = 1.5 FuelLitres
ExchangeDomain.upsert_rate(fuel.id, shop.id, 0.6)   # 1 FuelLitre = 0.6 ShopPoints

# --- Members ---
{:ok, alice} = ProgramsDomain.create_member("USR-001", "alice@example.com", "Alice Chen")
{:ok, bob}   = ProgramsDomain.create_member("USR-002", "bob@example.com", "Bob Mueller")

# --- Initial Balances ---
{:ok, _b1} = ProgramsDomain.create_balance(alice.id, sky.id, 10_000)
{:ok, _b2} = ProgramsDomain.create_balance(alice.id, shop.id, 5_000)
{:ok, _b3} = ProgramsDomain.create_balance(bob.id, stay.id, 3_000)
{:ok, _b4} = ProgramsDomain.create_balance(bob.id, fuel.id, 2_000)

IO.puts("""

Seeded:
  4 loyalty programs (SKY, SHOP, STAY, FUEL)
  6 exchange rates
  2 members (Alice, Bob) with initial balances

Try:
  curl localhost:4300/api/programs
  curl localhost:4300/api/members
""")
