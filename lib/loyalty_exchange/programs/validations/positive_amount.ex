defmodule LoyaltyExchange.Programs.Validations.PositiveAmount do
  use Ash.Resource.Validation

  @impl true
  def validate(changeset, opts, _context) do
    field = opts[:attribute] || :amount

    case Ash.Changeset.get_argument(changeset, field) do
      amount when is_integer(amount) and amount > 0 -> :ok
      _ -> {:error, field: field, message: "must be a positive integer"}
    end
  end
end
