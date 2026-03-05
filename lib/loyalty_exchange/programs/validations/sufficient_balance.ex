defmodule LoyaltyExchange.Programs.Validations.SufficientBalance do
  use Ash.Resource.Validation

  @impl true
  def validate(changeset, _opts, _context) do
    amount = Ash.Changeset.get_argument(changeset, :amount)
    current = Ash.Changeset.get_attribute(changeset, :points) || 0

    if current >= amount do
      :ok
    else
      {:error, field: :points, message: "insufficient balance"}
    end
  end
end
