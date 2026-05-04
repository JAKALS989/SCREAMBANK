defmodule QuantumGps.MixProject do
  use Mix.Project

  def project do
    [
      app: :quantum_gps,
      version: "0.1.0",
      elixir: "~> 1.14",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger, :crypto],
      mod: {QuantumGps.Application, []}
    ]
  end

  defp deps do
    [
      {:ecto_sql, "~> 3.10.0"},
      {:postgrex, "~> 0.17.0"},
      {:jason, "~> 1.4"},
      {:decimal, "~> 2.0"}
    ]
  end

end
