defmodule QuantumGps.Repo do
  use Ecto.Repo,
    otp_app: :quantum_gps,
    adapter: Ecto.Adapters.Postgres
end
