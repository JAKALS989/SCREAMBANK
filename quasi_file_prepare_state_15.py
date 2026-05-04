# quasi_file_prepare_state_15.py
# Quasi file for preparing the state |15⟩ (|1111⟩) on 4 qubits
# and a HuggingFace-style dating chat room simulator.

from qiskit import QuantumCircuit, QuantumRegister, ClassicalRegister
from qiskit.circuit.library import XGate, CYGate, TGate, CZGate, CCXGate, IGate

RANGE_1 = range(0, 2)
RANGE_2 = range(2, 4)
DEFAULT_HF_MODEL = "gpt2"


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

    def generate_response(self, prompt, max_length=50):
        if self.generator:
            try:
                output = self.generator(prompt, max_length=max_length, num_return_sequences=1)
                return output[0]['generated_text'].strip()
            except Exception:
                pass

        return self._fallback_response(prompt)

    def _fallback_response(self, prompt):
        if "hello" in prompt.lower() or "hi" in prompt.lower():
            return "Hi there! How has your day been so far?"
        if "travel" in prompt.lower():
            return "I love traveling—what's your favorite destination?"
        if "weekend" in prompt.lower():
            return "I had a relaxing weekend. Do you enjoy quiet weekends or busy adventures?"
        if "music" in prompt.lower():
            return "Music is a great conversation starter. What kind of songs are you into?"
        return "That sounds interesting—tell me more about what you enjoy."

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
