defmodule QuantumGps.McpConfiguration do
  use Ecto.Schema
  import Ecto.Changeset

  schema "mcp_configurations" do
    field :client_name, :string
    field :server_key, :string
    field :command, :string
    field :args, :map
    field :is_active, :boolean, default: true
    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:client_name, :server_key, :command, :args, :is_active])
  end
end

