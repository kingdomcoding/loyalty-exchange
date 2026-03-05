defmodule LoyaltyExchange.Exchange.Validations.PositiveRate do
  use Ash.Resource.Validation

  @impl true
  def validate(changeset, _opts, _context) do
    case Ash.Changeset.get_attribute(changeset, :rate) do
      rate when is_number(rate) and rate > 0 -> :ok
      _ -> {:error, field: :rate, message: "must be a positive number"}
    end
  end
end
