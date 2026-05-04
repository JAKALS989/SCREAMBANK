# quasi_file_prepare_state_15.py
# Quasi file for preparing the state |15⟩ (|1111⟩) on 4 qubits
# and a HuggingFace-style dating chat room simulator.

from qiskit import QuantumCircuit, QuantumRegister, ClassicalRegister
from qiskit.circuit.library import XGate, CYGate, TGate, CZGate, CCXGate, IGate
from http.server import BaseHTTPRequestHandler, HTTPServer
import urllib.parse
import html

RANGE_1 = range(0, 2)
RANGE_2 = range(2, 4)
DEFAULT_HF_MODEL = "gpt2"
CHAT_PORT = 8000
BACKTALK_ENABLED = True


def create_circuit(range_1=RANGE_1, range_2=RANGE_2):
    # Create quantum and classical registers
    q = QuantumRegister(4, 'q')
    c = ClassicalRegister(4, 'c')
    circuit = QuantumCircuit(q, c)

    # Apply X gates to the selected ranges of qubits
    selected_qubits = sorted(set(range_1) | set(range_2))
    for idx in selected_qubits:
        if 0 <= idx < len(q):
            circuit.x(q[idx])

    # Measure all qubits to classical register
    for idx in range(len(q)):
        circuit.measure(q[idx], c[idx])

    # Classical conditional block 1
    with circuit.if_test((c, 15)):  # Equivalent to if (c == 15)
        circuit.cy(q[0], q[1])
        circuit.id(q[2])

    circuit.barrier(q)  # @phaseDisk

    # Classical conditional block 2
    with circuit.if_test((c, 15)):
        circuit.t(q[0])
        circuit.cz(q[1], q[0])
        circuit.measure(q[2], c[2])

    # Toffoli gate (controlled-controlled-X)
    circuit.ccx(q[0], q[1], q[2])

    return circuit


class HuggingFaceChatRoomSimulator:
    def __init__(self, model_name=DEFAULT_HF_MODEL, hf_enabled=False):
        self.model_name = model_name
        self.hf_enabled = hf_enabled
        self.generator = None
        self._initialize_model()

    def _initialize_model(self):
        if not self.hf_enabled:
            return

        try:
            from transformers import pipeline
            self.generator = pipeline("text-generation", model=self.model_name)
        except Exception:
            self.generator = None

    def generate_response(self, prompt, max_length=50, backtalk=False):
        if self.generator:
            try:
                output = self.generator(prompt, max_length=max_length, num_return_sequences=1)
                return output[0]['generated_text'].strip()
            except Exception:
                pass

        return self._fallback_response(prompt, backtalk=backtalk)

    def _fallback_response(self, prompt, backtalk=False):
        lower = prompt.lower()
        if backtalk:
            return self.generate_backtalk(prompt)
        if "hello" in lower or "hi" in lower:
            return "Hi there! How has your day been so far?"
        if "travel" in lower:
            return "I love traveling—what's your favorite destination?"
        if "weekend" in lower:
            return "I had a relaxing weekend. Do you enjoy quiet weekends or busy adventures?"
        if "music" in lower:
            return "Music is a great conversation starter. What kind of songs are you into?"
        return "That sounds interesting—tell me more about what you enjoy."

    def generate_backtalk(self, prompt):
        if "why" in prompt.lower():
            return "Why do you ask? You already know the answer, don't you?"
        if "are you" in prompt.lower():
            return "I am exactly what you need right now — a little fun and a bit of sass."
        if "love" in prompt.lower() or "like" in prompt.lower():
            return "I'm more into interesting conversations than labels, but I can be convincing."
        return "Sure, keep talking. Let's see where this goes."

    def setup_room(self, room_name, participants):
        return {
            "room_name": room_name,
            "participants": participants,
            "messages": []
        }

    def post_message(self, room, sender, content):
        room["messages"].append({
            "sender": sender,
            "content": content
        })

    def simulate_chat(self, room, rounds=3):
        turn_order = room["participants"]
        for round_index in range(rounds):
            sender = turn_order[round_index % len(turn_order)]
            prompt = self._build_prompt(room, sender)
            response = self.generate_response(prompt)
            self.post_message(room, sender, response)
        return room

    def _build_prompt(self, room, sender):
        history = "\n".join([f"{msg['sender']}: {msg['content']}" for msg in room["messages"]])
        return f"Room {room['room_name']}\n{history}\n{sender} says:"


def display_room(room):
    print(f"\nChat room: {room['room_name']}")
    for message in room["messages"]:
        print(f"{message['sender']}: {message['content']}")


class OnlineChatServer(BaseHTTPRequestHandler):
    room = None
    chat_simulator = None

    @classmethod
    def configure(cls, chat_simulator, room):
        cls.chat_simulator = chat_simulator
        cls.room = room

    def _render_html(self):
        messages_html = "".join(
            f"<p><strong>{html.escape(msg['sender'])}:</strong> {html.escape(msg['content'])}</p>"
            for msg in self.room["messages"]
        )
        return f"""
            <html>
                <head><title>Online Back Talk Chat</title></head>
                <body>
                    <h1>Online Back Talk Chat Room</h1>
                    <div>{messages_html}</div>
                    <form method='POST' action='/send'>
                        <input name='sender' value='You' hidden />
                        <label for='message'>Message:</label>
                        <input id='message' name='message' style='width:60%;' autofocus />
                        <button type='submit'>Send</button>
                    </form>
                    <p>Visitor chat with the bot and get back-talk style responses.</p>
                </body>
            </html>
        """

    def do_GET(self):
        if self.path != "/":
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(self._render_html().encode("utf-8"))

    def do_POST(self):
        if self.path != "/send":
            self.send_error(404)
            return

        length = int(self.headers.get("Content-Length", 0))
        body = self.rfile.read(length).decode("utf-8")
        data = urllib.parse.parse_qs(body)
        sender = data.get("sender", ["You"])[0]
        message = data.get("message", [""])[0].strip()

        if message:
            self.room["messages"].append({"sender": sender, "content": message})
            response = self.chat_simulator.generate_response(message, backtalk=BACKTALK_ENABLED)
            self.room["messages"].append({"sender": "Bot", "content": response})

        self.send_response(303)
        self.send_header("Location", "/")
        self.end_headers()


if __name__ == "__main__":
    qc = create_circuit()
    print(qc.draw())

    try:
        from qiskit_aer import AerSimulator
        simulator = AerSimulator()
        job = simulator.run(qc, shots=1024)
        result = job.result()
        counts = result.get_counts()
        print("\nMeasurement results:", counts)
    except ImportError:
        print("\nInstall qiskit-aer for simulation: pip install qiskit-aer")

    chat_simulator = HuggingFaceChatRoomSimulator(hf_enabled=False)
    room = chat_simulator.setup_room(
        room_name="FriendlyMatch Chat Room",
        participants=["Alex", "Jamie"]
    )
    chat_simulator.post_message(room, "Alex", "Hi Jamie, what do you enjoy doing in your free time?")
    chat_simulator.simulate_chat(room, rounds=4)
    display_room(room)

    OnlineChatServer.configure(chat_simulator, room)
    server_address = ("", CHAT_PORT)
    httpd = HTTPServer(server_address, OnlineChatServer)
    print(f"\nStarting online back-talk chat server at http://localhost:{CHAT_PORT}")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")
        httpd.server_close()
