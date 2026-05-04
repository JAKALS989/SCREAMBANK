defmodule QuantumGps.CircuitGate do
  use Ecto.Schema
  import Ecto.Changeset

  schema "circuit_gates" do
    field :circuit_id, :string
    field :gate_type, :string
    field :qubit_index, :integer
    field :target_qubit_index, :integer
    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:circuit_id, :gate_type, :qubit_index, :target_qubit_index])
  end
end
