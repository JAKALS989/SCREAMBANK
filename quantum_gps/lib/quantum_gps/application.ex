defmodule QuantumGps.Application do
  use Application

  def start(_type, _args) do
    children = [
      QuantumGps.Repo
    ]

    opts = [strategy: :one_for_one, name: QuantumGps.Supervisor]
    result = Supervisor.start_link(children, opts)

    # Replicating the "EXECUTION TRIGGER" block from the SQL
    run_workflow()

    result
  end

  defp run_workflow do
    # Initialize logic
    QuantumGps.Workflow.init_system_data()
    QuantumGps.Workflow.init_quantum_bell_state()

    # Execute Jack Stickels Request
    # JACK STICKELS "WISHES TO REQUEST $100.00 USD CASH BE HAND DELVIERED TO HIM 5/2/2026"
    QuantumGps.Workflow.request_cash_delivery(
      "JACK STICKELS",
      "+550800727326123",
      100.00,
      ~D[2026-05-02]
    )

    # Final Verification Selects
    QuantumGps.Workflow.verify_status()
  end
end
