defmodule QuantumGps.QuantumCircuit do
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:circuit_id, :string, []}

  schema "quantum_circuits" do
    field :qubit_count, :integer, default: 2
    field :optimization_level, :integer, default: 1
    field :backend_type, :string, default: "least_busy"
    has_many :gates, QuantumGps.CircuitGate, foreign_key: :circuit_id
    has_many :observables, QuantumGps.QuantumObservable, foreign_key: :circuit_id
    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:qubit_count, :optimization_level, :backend_type])
  end
end
