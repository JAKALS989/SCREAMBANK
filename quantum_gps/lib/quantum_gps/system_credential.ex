defmodule QuantumGps.SystemCredential do
  use Ecto.Schema
  import Ecto.Changeset

  schema "system_credentials" do
    field :service_name, :string
    field :host, :string
    field :port, :integer
    field :db_name, :string
    field :username, :string
    field :password_hash, :string
    field :api_key, :string
    field :connection_string, :string
    field :ssl_mode, :string, default: "require"
    timestamps()
  end

  def changeset(struct, params \\ %{}) do
    struct
    |> cast(params, [:service_name, :host, :port, :db_name, :username, :password_hash, :api_key, :connection_string, :ssl_mode])
    |> validate_required([:service_name])
  end
end
