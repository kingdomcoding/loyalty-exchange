# Loyalty Point Exchange API

A proof-of-concept Elixir/Phoenix JSON API that simulates a B2B loyalty marketplace where brands tokenize loyalty points and users exchange them across programs.

Built with **Ash Framework** for declarative resource modeling, **AshJsonApi** for controller-less JSON:API endpoints, **Broadway** for async exchange processing, and **Docker Compose** for one-command deployment.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    AshJsonApi Router                          │
│  POST /api/exchanges  GET /api/programs  GET /api/members    │
│  (routes generated from Ash resources + custom controllers)  │
└──────────────┬──────────────────────────────────┬───────────┘
               │                                  │
       ┌───────▼────────┐                ┌────────▼─────────┐
       │ Exchange Domain │                │ Programs Domain   │
       │ (Ash.Domain)    │                │ (Ash.Domain)      │
       │                 │                │                   │
       │ - Transaction   │                │ - Program         │
       │ - ExchangeRate  │                │ - Member          │
       │                 │                │ - Balance         │
       └───────┬─────────┘                └──────────────────┘
               │                                    │
       ┌───────▼─────────┐       ┌──────────────────┘
       │ Broadway Pipeline│       │
       │                  │       │  ┌──────────────────────┐
       │ - pull from queue│       │  │ RateServer (GenServer)│
       │ - apply rate     │◄──────┘  │                       │
       │ - debit/credit   │◄─────────│ - ETS-backed cache    │
       │ - ack/fail       │          │ - periodic refresh    │
       └───────┬──────────┘          └──────────────────────┘
               │
       ┌───────▼──────────┐
       │  PostgreSQL 16    │
       └──────────────────┘
```

### OTP Supervision Tree

```
Application
└── Supervisor (one_for_one)
    ├── Repo
    ├── PubSub
    ├── ExchangeQueue (GenServer)
    ├── RateServer (GenServer + ETS)
    ├── ExchangePipeline (Broadway)
    └── Endpoint
```

## Quick Start

### Local Development

```bash
# Install dependencies
mix setup

# Start the server
mix phx.server

# Run tests
mix test
```

### Docker Compose

```bash
# Generate a secret (one time)
echo "SECRET_KEY_BASE=$(openssl rand -base64 64)" > .env

# Launch everything
docker compose up --build

# Seed data (first time only)
docker compose exec app /app/bin/loyalty_exchange eval "LoyaltyExchange.Release.seed()"
```

## API Endpoints

### JSON:API Endpoints (AshJsonApi -- controller-less)

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/programs` | List all active loyalty programs |
| GET | `/api/programs/:id` | Get a specific program |
| POST | `/api/programs` | Create a new program |
| GET | `/api/members` | List all members |
| GET | `/api/members/:id` | Get a specific member |
| POST | `/api/members` | Create a new member |
| GET | `/api/members/:member_id/balances` | List balances for a member |
| GET | `/api/rates` | List all exchange rates |
| POST | `/api/rates` | Create/update an exchange rate |

### Custom Controller Endpoints

| Method | Path | Description |
|--------|------|-------------|
| POST | `/api/exchanges` | Request a point exchange |
| GET | `/api/exchanges/:id` | Get exchange transaction status |
| POST | `/api/members/:member_id/deposit` | Deposit points into a balance |

## Example: Complete Exchange Lifecycle

```bash
# 1. List programs
curl http://localhost:4000/api/programs

# 2. Create a member
curl -X POST http://localhost:4000/api/members \
  -H "Content-Type: application/vnd.api+json" \
  -d '{"data":{"type":"member","attributes":{"external_id":"USR-100","email":"demo@test.com","name":"Demo User"}}}'

# 3. Deposit points
curl -X POST http://localhost:4000/api/members/{member_id}/deposit \
  -H "Content-Type: application/json" \
  -d '{"program_id":"{sky_program_id}","amount":5000}'

# 4. Request an exchange (100 SKY -> SHOP at rate 2.5 = 250 SHOP)
curl -X POST http://localhost:4000/api/exchanges \
  -H "Content-Type: application/json" \
  -d '{
    "member_id": "{member_id}",
    "from_program_id": "{sky_id}",
    "to_program_id": "{shop_id}",
    "from_amount": 100,
    "idempotency_key": "unique-key-123"
  }'

# 5. Poll for completion (Broadway processes asynchronously)
curl http://localhost:4000/api/exchanges/{transaction_id}
# Returns: {"data":{"status":"completed","from_amount":100,"to_amount":250,...}}

# 6. Verify balances updated
curl http://localhost:4000/api/members/{member_id}/balances
```

## Key Design Decisions

### Ash Framework for Declarative Resources
All CRUD operations, validations, and JSON:API serialization are declared in Ash resource DSL. This eliminates boilerplate controllers, JSON views, and context modules while maintaining full control via custom actions.

### Atomic Exchange Processing
The `Processor` module wraps debit/credit/status transitions in `Repo.transaction/1` for all-or-nothing semantics. If the debit fails (insufficient balance), the entire transaction rolls back and is marked as `:failed`.

### ETS-Backed Rate Cache
Exchange rates are cached in an ETS table by the `RateServer` GenServer. Broadway processors read rates from ETS (O(1) concurrent reads) instead of hitting PostgreSQL on every exchange -- a deliberate performance optimization.

### Broadway Pipeline
Exchange requests are queued via an in-memory GenServer queue and processed by a Broadway pipeline with configurable concurrency (4 processors, 2 batchers). In production, swap the in-memory queue for SQS or RabbitMQ.

### Idempotency Keys
Every exchange request requires a unique `idempotency_key`. Duplicate requests return the existing transaction without re-processing, preventing double-spend scenarios.

### PostgreSQL Constraints
A CHECK constraint (`points >= 0`) on the `balances` table provides a database-level safety net against negative balances, complementing the application-level validation.

## Database Schema

5 tables with proper indexes and constraints:

- **programs** -- loyalty program definitions (unique code index)
- **members** -- user accounts (unique external_id and email indexes)
- **balances** -- point balances per member per program (unique member+program index, non-negative CHECK)
- **exchange_rates** -- conversion rates between programs (unique pair index)
- **transactions** -- exchange transaction records (unique idempotency_key index)

## Tech Stack

- **Elixir** / **Phoenix** -- web framework
- **Ash Framework** -- declarative resource modeling
- **AshJsonApi** -- JSON:API spec compliance
- **AshPostgres** -- database layer with auto-generated migrations
- **Broadway** -- async processing pipeline
- **PostgreSQL 16** -- relational database
- **Docker Compose** -- one-command deployment
