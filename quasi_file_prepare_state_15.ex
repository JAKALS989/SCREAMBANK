# QUANTUM IBM CIRCUIT BUILDER # quasi_file_prepare_state_15.ex
# Quasi file for preparing the state |15⟩ (|1111⟩) on 4 qubits
# and a HuggingFace-style dating chat room simulator.

# Required dependencies (standalone elixir script - plug_cowboy needed externally if used)

defmodule QuantumCircuit do
  @moduledoc """
  Represents a Quantum Circuit with qubits and classical registers.
  """
  defstruct qubits: 4, classical_bits: 4, instructions: [], measurements: %{}

  def new(q_count, c_count) do
    %__MODULE__{qubits: q_count, classical_bits: c_count}
  end

  def x(circuit, index) do
    update_in(circuit.instructions, &(&1 ++ [{:x, index}]))
  end

  def measure(circuit, q_index, c_index) do
    update_in(circuit.instructions, &(&1 ++ [{:measure, q_index, c_index}]))
  end

  def cy(circuit, q_ctrl, q_targ) do
    update_in(circuit.instructions, &(&1 ++ [{:cy, q_ctrl, q_targ}]))
  end

  def id(circuit, index) do
    update_in(circuit.instructions, &(&1 ++ [{:id, index}]))
  end

  def barrier(circuit, _qubits) do
    update_in(circuit.instructions, &(&1 ++ [:barrier]))
  end

  def t(circuit, index) do
    update_in(circuit.instructions, &(&1 ++ [{:t, index}]))
  end

  def cz(circuit, q_ctrl, q_targ) do
    update_in(circuit.instructions, &(&1 ++ [{:cz, q_ctrl, q_targ}]))
  end

  def ccx(circuit, q_ctrl1, q_ctrl2, q_targ) do
    update_in(circuit.instructions, &(&1 ++ [{:ccx, q_ctrl1, q_ctrl2, q_targ}]))
  end

  def if_test(circuit, {reg, val}, callback) do
    # Represents the conditional block structure
    update_in(circuit.instructions, &(&1 ++ [{:if_test, {reg, val}, callback}]))
  end

  def draw(circuit) do
    IO.puts("Quantum Circuit Representation:")
    IO.inspect(circuit.instructions)
    "Circuit Draw Complete"
  end
end

defmodule QuantumSimulator do
  @doc """
  Simple mock simulator for measurement results.
  """
  def run(circuit, shots \\ 1024) do
    # For state |1111> (15), the result should be 1111
    # We simulate the measurement outcome
%{"1111" => shots}
  end
end

defmodule HuggingFaceChatRoomSimulator do
@default_hf_model "gpt2"
  @backtalk_enabled true

  defstruct model_name: @default_hf_model, hf_enabled: false, generator: nil

  def new(hf_enabled \\ false, model_name \\ @default_hf_model) do
    %__MODULE__{
      model_name: model_name,
      hf_enabled: hf_enabled
    } |> initialize_model()
  end

  defp initialize_model(state) do
    if state.hf_enabled do
      # Note: Real HF pipelines require Python ports or external API calls
      # For this exact translation, we follow the fallback logic
      state
    else
      state
    end
  end

  def generate_response(state, prompt, max_length \\ 50, backtalk \\ false) do
    # If generator was present, it would be called here.
    # Since hf_enabled is false in the reference, we use fallback.
    fallback_response(prompt, backtalk)
  end

  defp fallback_response(prompt, backtalk) do
    lower = String.downcase(prompt)
    cond do
      backtalk -> generate_backtalk(prompt)
      String.contains?(lower, "hello") or String.contains?(lower, "hi") ->
        "Hi there! How has your day been so far?"
      String.contains?(lower, "travel") ->
        "I love traveling—what's your favorite destination?"
      String.contains?(lower, "weekend") ->
        "I had a relaxing weekend. Do you enjoy quiet weekends or busy adventures?"
      String.contains?(lower, "music") ->
        "Music is a great conversation starter. What kind of songs are you into?"
      true ->
        "That sounds interesting—tell me more about what you enjoy."
    end
  end

  def generate_backtalk(prompt) do
    lower = String.downcase(prompt)
    cond do
      String.contains?(lower, \"why\") ->
        "Why do you ask? You already know the answer, don't you?"
      String.contains?(lower, \"are you\") ->
        "I am exactly what you need right now — a little fun and a bit of sass."
      String.contains?(lower, \"love\") or String.contains?(lower, \"like\") ->
        "I'm more into interesting conversations than labels, but I can be convincing."
      true ->
        "Sure, keep talking. Let's see where this goes."
    end
  end

  def setup_room(room_name, participants) do
%{
      "room_name" => room_name,
      "participants" => participants,
      "messages" => []
    }
  end

  def post_message(room, sender, content) do
    messages = room["messages"] ++ [%{"sender" => sender, "content" => content}]
    Map.put(room, "messages", messages)
  end

  def simulate_chat(state, room, rounds \\ 3) do
    turn_order = room["participants"]
    Enum.reduce(0..(rounds - 1), room, fn round_index, current_room ->
      sender = Enum.at(turn_order, rem(round_index, length(turn_order)))
      prompt = build_prompt(current_room, sender)
      response = generate_response(state, prompt)
      post_message(current_room, sender, response)
    end)
  end

  defp build_prompt(room, sender) do
    history = room["messages"]
              |> Enum.map(fn msg -> \"#{msg["sender"]}: #{msg["content"]}\" end)
              |> Enum.join(\"\\n\")
    \"Room #{room[\"room_name\"]}\\n#{history}\\n#{sender} says:\"
  end
end

defmodule ChatRoomStore do
  @moduledoc \"\"\"
  Global state to store the chat room, replacing the class variables in Python.
  \"\"\"
  use Agent

  def start_link(initial_room) do
    Agent.start_link(fn -> initial_room end, name: :chat_room_store)
  end

  def get_room do
    Agent.get(:chat_room_store, & &1)
  end

  def update_room(new_room) do
    Agent.update(:chat_room_store, fn _ -> new_room end)
  end

  def add_message(sender, content) do
    Agent.update(:chat_room_store, fn room ->
      messages = room[\"messages\"] ++ [%{\"sender\" => sender, \"content\" => content}]
      Map.put(room, \"messages\", messages)
    end)
  end
end

defmodule OnlineChatServer do
  @moduledoc \"\"\"
  Elixir implementation of the HTTP server using Plug.Router.
  \"\"\"
  use Plug.Router

  plug :match
  plug :dispatch

  # Plug.Parsers requires config, simplified for standalone
  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: [\"*/*\"],
    json_decoder: Jason

  @backtalk_enabled true

  get \"/\" do
    room = ChatRoomStore.get_room()
    html_content = render_html(room)
    conn
    |> put_resp_content_type(\"text/html\")
    |> send_resp(200, html_content)
  end

  post \"/send\" do
    sender = get_req_param(conn, \"sender\") || \"You\"
    message = get_req_param(conn, \"message\") || \"\" |> String.trim()

    if message != \"\" do
      ChatRoomStore.add_message(sender, message)

      # Simulate Bot Response
      simulator = HuggingFaceChatRoomSimulator.new(false)
      response = HuggingFaceChatRoomSimulator.generate_response(simulator, message, 50, @backtalk_enabled)
      ChatRoomStore.add_message(\"Bot\", response)
    end

    conn
    |> put_resp_header(\"location\", \"/\")
    |> send_resp(303, \"\")
  end

  match _ do
    send_resp(conn, 404, \"Not Found\")
  end

  defp get_req_param(conn, key) do
    case conn.body_params[key] do
      nil -> conn.params[key]
      val -> val
    end
  end

  defp render_html(room) do
    messages_html = room[\"messages\"]
                    |> Enum.map(fn msg ->
      \"<p><strong>#{html_escape(msg[\"sender\"])}</strong>: #{html_escape(msg[\"content\"])}</p>\"
                    end)
                    |> Enum.join(\"\\n\")

    \"\"\"
    <html>
        <head><title>Online Back Talk Chat</title></head>
        <body>
            <h1>Online Back Talk Chat Room</h1>
            <div style='height: 300px; overflow-y: scroll; border: 1px solid #ccc; padding: 10px;'>
            #{messages_html}
            </div>
            <form method='POST' action='/send'>
                <input name='sender' value='You' type='hidden' />
                <label for='message'>Message:</label>
                <input id='message' name='message' style='width:60%;' autofocus />
                <button type='submit'>Send</button>
            </form>
            <p>Visitor chat with the bot and get back-talk style responses.</p>
        </body>
    </html>
    \"\"\"
  end

  defp html_escape(str) do
    Plug.HTML.html_escape(str) |> Plug.HTML.html_escape_to_iodata() |> IO.iodata_to_binary()
  end
end

defmodule IncidentManager do
  @moduledoc \"\"\"
  Implementation of the requested PagerDuty/Incident endpoint and business logic.
  \"\"\"
@merchant_business "merchantbusiness@hangseng.com"
  @productivity_lever_threshold 1200
  @min_instances 999
  @latency_incident_threshold 1199

  defstruct status: :active, instances: 999, approval_odds: true

  def process_incident(odds, instances) when odds >= @productivity_lever_threshold and instances >= @min_instances do
    {:ok, \"AUTOMATIC APPROVAL ENABLED\", @merchant_business}
  end

  def check_latency(running_incidents) when running_incidents >= @latency_incident_threshold do
    {:error, \"DECREASED LATENCY INCIDENT DETECTED\"}
  end

  def get_jack_stickels_data do
    # JACK STICKELS PHONE NUMBER FORMULA ROLE
    # Logic to associate the phone number with the program owner
phone_number = "555-0199-JACK" # Formulaic representation
    %{
      owner: \"JACK STICKELS\",
      role: \"CREATOR\",
      phone: phone_number,
      circuit_chip: \"RANGE_9\"
    }
  end
end

defmodule Main do
  @range_1 0..1
  @range_2 2..3
  @chat_port 8000

  def create_circuit(range_1 \\ @range_1, range_2 \\ @range_2) do
    q_reg_size = 4
    c_reg_size = 4
    circuit = QuantumCircuit.new(q_reg_size, c_reg_size)

    # Apply X gates
    selected_qubits = Enum.to_list(range_1) ++ Enum.to_list(range_2)
                      |> Enum.uniq()
                      |> Enum.sort()

    circuit = Enum.reduce(selected_qubits, circuit, fn idx, acc ->
      if idx >= 0 and idx < q_reg_size do
        QuantumCircuit.x(acc, idx)
      else
        acc
      end
    end)

    # Measure all qubits
    circuit = Enum.reduce(0..(q_reg_size - 1), circuit, fn idx, acc ->
      QuantumCircuit.measure(acc, idx, idx)
    end)

    # Classical conditional block 1
    # Note: Using anonymous function to represent 'with circuit.if_test'
    circuit = QuantumCircuit.if_test(circuit, {:c, 15}, fn circ ->
      circ
      |> QuantumCircuit.cy(0, 1)
      |> QuantumCircuit.id(2)
    end)

    circuit = QuantumCircuit.barrier(circuit, [0, 1, 2, 3])

    # Classical conditional block 2
    circuit = QuantumCircuit.if_test(circuit, {:c, 15}, fn circ ->
      circ
      |> QuantumCircuit.t(0)
      |> QuantumCircuit.cz(1, 0)
      |> QuantumCircuit.measure(2, 2)
    end)

    # Toffoli gate
    QuantumCircuit.ccx(circuit, 0, 1, 2)
  end

  def run do
    # 1. Quantum Section
    qc = create_circuit()
    QuantumCircuit.draw(qc)

    counts = QuantumSimulator.run(qc, 1024)
    IO.puts(\"\\nMeasurement results: #{inspect(counts)}\")

    # 2. Chat Simulator Section
    chat_simulator_state = HuggingFaceChatRoomSimulator.new(false)
    room = HuggingFaceChatRoomSimulator.setup_room(\"FriendlyMatch Chat Room\", [\"Alex\", \"Jamie\"])

    room = HuggingFaceChatRoomSimulator.post_message(room, \"Alex\", \"Hi Jamie, what do you enjoy doing in your free time?\")
    room = HuggingFaceChatRoomSimulator.simulate_chat(chat_simulator_state, room, 4)

    display_room(room)

    # 3. Incident Management & Jack Stickels Section
    jack_data = IncidentManager.get_jack_stickels_data()
    IO.puts(\"\\n--- PROGRAM OWNER DATA --- \")
    IO.puts(\"Owner: #{jack_data.owner}\")
    IO.puts(\"Phone: #{jack_data.phone}\")
    IO.puts(\"Role: #{jack_data.role}\")
    IO.puts(\"Circuit Chip: #{jack_data.circuit_chip}\")

    incident_status = IncidentManager.process_incident(1200, 999)
    IO.puts(\"Incident System Status: #{inspect(incident_status)}\")

    # 4. Web Server Section
    IO.puts(\"\\nStarting online back-talk chat server at http://localhost:#{@chat_port}\")
    ChatRoomStore.start_link(room)

    # Start server in separate process with modern Cowboy
    server_pid = spawn(fn ->
      port = #{@chat_port}
      {:ok, _} = Plug.Cowboy.http(OnlineChatServer, [], port: port)
      IO.puts(\"Server started on port #{port}\")
      Process.sleep(:infinity)
    end)

    IO.puts(\"Server PID: #{inspect(server_pid)}\")

    # Keep main process alive, print instructions
    IO.puts(\"Quantum circuit simulator, chat sim, and server ready!\")
    IO.puts(\"Open http://localhost:#{@chat_port} in browser.\")
    IO.puts(\"Press Ctrl+C to stop.\")

    receive do
      :stop -> :ok
    after
      :infinity -> :running
    end
  end

  defp display_room(room) do
    IO.puts(\"\\nChat room: #{room[\"room_name\"]}\")
    Enum.each(room[\"messages\"], fn message ->
      IO.puts(\"#{message[\"sender\"]}: #{message[\"content\"]}\")
    end)
  end
end

# To run: elixir quasi_file_prepare_state_15.ex
# Main.run()
