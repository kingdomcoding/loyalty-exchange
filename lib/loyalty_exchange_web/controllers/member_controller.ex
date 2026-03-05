defmodule LoyaltyExchangeWeb.MemberController do
  use LoyaltyExchangeWeb, :controller

  alias LoyaltyExchange.Programs, as: ProgramsDomain

  def create(conn, %{"data" => %{"attributes" => attrs}}) do
    case ProgramsDomain.create_member(attrs["external_id"], attrs["email"], attrs["name"]) do
      {:ok, member} ->
        conn
        |> put_status(:created)
        |> json(%{data: %{
          id: member.id,
          type: "member",
          attributes: %{
            external_id: member.external_id,
            email: member.email,
            name: member.name
          }
        }})

      {:error, error} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: inspect(error)})
    end
  end

  def balances(conn, %{"member_id" => member_id}) do
    case ProgramsDomain.list_balances_for_member(member_id) do
      {:ok, balances} ->
        data = Enum.map(balances, fn b ->
          %{
            id: b.id,
            type: "balance",
            attributes: %{
              points: b.points,
              program_id: b.program_id,
              member_id: b.member_id
            }
          }
        end)
        json(conn, %{data: data})

      {:error, error} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: inspect(error)})
    end
  end
end
