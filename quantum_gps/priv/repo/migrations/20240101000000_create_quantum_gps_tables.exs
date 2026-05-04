defmodule QuantumGps.Migrations.CreateQuantumGpsTables do
  use Ecto.Migration

  def change do
    # Table to store Environment and Connection Details (Neon, SkySQL, PagerDuty)
    create table(:system_credentials) do
      add :service_name, :string, null: false
      add :host, :string
      add :port, :integer
      add :db_name, :string
      add :username, :string
      add :password_hash, :string
      add :api_key, :text
      add :connection_string, :text
      add :ssl_mode, :string, default: "require"
      timestamps()
    end

    create index(:system_credentials, [:service_name])

    # Table to store MCP Server Configurations (Cline, Windsurf, Zed, Jules)
    create table(:mcp_configurations) do
      add :client_name, :string, size: 50
      add :server_key, :string, size: 50
      add :command, :string, size: 50
      add :args, :map # Translated from JSON
      add :is_active, :boolean, default: true
      timestamps()
    end

    # Table to store Quantum Circuit Definitions (Qiskit logic)
    create table(:quantum_circuits, primary_key: false) do
      add :circuit_id, :string, primary_key: true
      add :qubit_count, :integer, default: 2
      add :optimization_level, :integer, default: 1
      add :backend_type, :string, default: "least_busy"
      timestamps()
    end

    # Table to store Circuit Instructions/Gates
    create table(:circuit_gates) do
      add :circuit_id, references(:quantum_circuits, column: :circuit_id, type: :string, on_delete: :delete_all)
      add :gate_type, :string, size: 20 # 'H', 'CX', etc.
      add :qubit_index, :integer
      add :target_qubit_index, :integer # For controlled gates
      timestamps()
    end

    create index(:circuit_gates, [:circuit_id])

    # Table to store Quantum Observables (IZ, IX, ZI, XI, ZZ, XX)
    create table(:quantum_observables) do
      add :circuit_id, references(:quantum_circuits, column: :circuit_id, type: :string, on_delete: :delete_all)
      add :label, :string, size: 10
      add :expected_value, :float
      timestamps()
    end

    create index(:quantum_observables, [:circuit_id])

    # Table to store Banking Transactions and Receipts
    create table(:banking_receipts) do
      add :request_id, :uuid
      add :client_name, :string
      add :amount_usd, :decimal, precision: 10, scale: 2
      add :delivery_date, :date
      add :status, :string, size: 50
      add :reference_number, :string, size: 100
      add :operator_response, :text
      timestamps()
    end
  end
end
