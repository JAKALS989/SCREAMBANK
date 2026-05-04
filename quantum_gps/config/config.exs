import Config

config :quantum_gps, ecto_repos: [QuantumGps.Repo]

config :quantum_gps, QuantumGps.Repo,
  database: "quantum_gps_dev",
  username: "postgres",
  password: "postgres",
  hostname: "localhost"


config :logger, :console,
  level: :info,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]
