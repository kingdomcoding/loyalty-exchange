defmodule LoyaltyExchangeWeb.OpenApiController do
  use LoyaltyExchangeWeb, :controller

  def index(conn, _params) do
    json(conn, spec())
  end

  defp spec do
    %{
      openapi: "3.0.3",
      info: %{
        title: "Loyalty Point Exchange API",
        version: "1.0.0",
        description: "B2B loyalty marketplace API for tokenizing and exchanging loyalty points across programs."
      },
      servers: [
        %{url: LoyaltyExchangeWeb.Endpoint.url(), description: "Current server"}
      ],
      paths: %{
        "/api/programs" => %{
          "get" => %{
            summary: "List all active loyalty programs",
            tags: ["Programs"],
            responses: %{"200" => %{description: "JSON:API list of programs"}}
          },
          "post" => %{
            summary: "Create a new program",
            tags: ["Programs"],
            requestBody: json_api_body("program", %{name: "string", code: "string", currency: "string"}),
            responses: %{"201" => %{description: "Created program"}}
          }
        },
        "/api/programs/{id}" => %{
          "get" => %{
            summary: "Get a specific program",
            tags: ["Programs"],
            parameters: [path_param("id", "Program UUID")],
            responses: %{"200" => %{description: "JSON:API program"}}
          }
        },
        "/api/members" => %{
          "get" => %{
            summary: "List all members",
            tags: ["Members"],
            responses: %{"200" => %{description: "JSON:API list of members"}}
          },
          "post" => %{
            summary: "Create a new member",
            tags: ["Members"],
            requestBody: json_api_body("member", %{external_id: "string", email: "string", name: "string"}),
            responses: %{"201" => %{description: "Created member"}}
          }
        },
        "/api/members/{member_id}/balances" => %{
          "get" => %{
            summary: "List balances for a member",
            tags: ["Balances"],
            parameters: [path_param("member_id", "Member UUID")],
            responses: %{"200" => %{description: "List of balances with points and program_id"}}
          }
        },
        "/api/members/{member_id}/deposit" => %{
          "post" => %{
            summary: "Deposit points into a member's balance",
            tags: ["Balances"],
            parameters: [path_param("member_id", "Member UUID")],
            requestBody: json_body(%{program_id: "uuid", amount: "integer"}),
            responses: %{
              "200" => %{description: "Updated balance"},
              "201" => %{description: "Created balance with initial deposit"}
            }
          }
        },
        "/api/rates" => %{
          "get" => %{
            summary: "List all exchange rates",
            tags: ["Exchange Rates"],
            responses: %{"200" => %{description: "JSON:API list of exchange rates with from/to programs"}}
          },
          "post" => %{
            summary: "Create or update an exchange rate (upsert)",
            tags: ["Exchange Rates"],
            requestBody: json_api_body("exchange_rate", %{from_program_id: "uuid", to_program_id: "uuid", rate: "number"}),
            responses: %{"201" => %{description: "Created/updated exchange rate"}}
          }
        },
        "/api/exchanges" => %{
          "post" => %{
            summary: "Request a point exchange",
            tags: ["Exchanges"],
            description: "Submits an exchange request to the Broadway pipeline for async processing. Requires an idempotency_key to prevent duplicate exchanges.",
            requestBody: json_body(%{
              member_id: "uuid",
              from_program_id: "uuid",
              to_program_id: "uuid",
              from_amount: "integer",
              idempotency_key: "string"
            }),
            responses: %{
              "201" => %{description: "Exchange transaction created (status: pending)"},
              "422" => %{description: "Validation error"}
            }
          }
        },
        "/api/exchanges/{id}" => %{
          "get" => %{
            summary: "Get exchange transaction status",
            tags: ["Exchanges"],
            description: "Poll this endpoint to check if Broadway has finished processing the exchange.",
            parameters: [path_param("id", "Transaction UUID")],
            responses: %{
              "200" => %{description: "Transaction with status (pending/processing/completed/failed)"},
              "404" => %{description: "Transaction not found"}
            }
          }
        },
        "/api/health" => %{
          "get" => %{
            summary: "Health check",
            tags: ["System"],
            responses: %{"200" => %{description: "Status, version, database connectivity, uptime"}}
          }
        }
      },
      tags: [
        %{name: "Programs", description: "Loyalty program management"},
        %{name: "Members", description: "Member registration"},
        %{name: "Balances", description: "Point balances and deposits"},
        %{name: "Exchange Rates", description: "Conversion rates between programs"},
        %{name: "Exchanges", description: "Point exchange transactions (async via Broadway)"},
        %{name: "System", description: "Health and monitoring"}
      ]
    }
  end

  defp path_param(name, description) do
    %{name: name, in: "path", required: true, schema: %{type: "string", format: "uuid"}, description: description}
  end

  defp json_body(properties) do
    schema_props =
      Map.new(properties, fn {k, v} ->
        {k, %{type: v}}
      end)

    %{
      required: true,
      content: %{
        "application/json" => %{
          schema: %{type: "object", properties: schema_props}
        }
      }
    }
  end

  defp json_api_body(type, properties) do
    schema_props =
      Map.new(properties, fn {k, v} ->
        {k, %{type: v}}
      end)

    %{
      required: true,
      content: %{
        "application/vnd.api+json" => %{
          schema: %{
            type: "object",
            properties: %{
              data: %{
                type: "object",
                properties: %{
                  type: %{type: "string", enum: [type]},
                  attributes: %{type: "object", properties: schema_props}
                }
              }
            }
          }
        }
      }
    }
  end
end
