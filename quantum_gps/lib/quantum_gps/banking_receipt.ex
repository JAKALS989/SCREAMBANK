  use Ecto.Schema
  import Ecto.Changeset

  schema "banking_receipts" do
    field :request_id, Ecto.UUID
    field :client_name, :string
    field :amount_usd, :decimal
    field :delivery_date, :date
    field :status, :string
    field :reference_number, :string
    field :operator_response, :string
    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:request_id, :client_name, :amount_usd, :delivery_date, :status, :reference_number, :operator_response])
  end
end
