defmodule QuantumGps.QuantumObservable do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quantum_observables" do
    field :circuit_id, :string
    field :label, :string
    field :expected_value, :float
    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:circuit_id, :label, :expected_value])
  end
end

