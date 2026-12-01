import binascii
import struct
import time
from dataclasses import asdict, dataclass

from ..config import BACKENDS, PROFILES

MAGIC = b"SL"
VERSION = 1
MAX_PAYLOAD = 1024
GET_INFO, GENERATE, RESET_CONTEXT = 0x01, 0x02, 0x03
LOAD_SIGNS, VERIFY_SIGNS = 0x10, 0x11
INFO, TOKEN, DONE, ACK, ERROR = 0x81, 0x82, 0x83, 0x84, 0xFF
GET_ACTIVITY, ACTIVITY = 0x12, 0x85
INFO_LAYOUT = struct.Struct("<BBHBBHHI8s8sB")
COUNTERS = (
    "core_cycles", "first_token_cycles", "decode_cycles", "uart_stall_cycles",
    "transformer_steps", "output_projections", "sign_rom_reads", "specialized_rows",
    "external_read_transactions", "external_read_bytes", "external_write_transactions",
    "external_write_bytes",
)
ACTIVITY_COUNTERS = (
    "nonbinary_rom_reads", "constant_selector_issues", "specialized_terms", "kv_reads", "kv_writes",
    "compute_cycles", "memory_wait_cycles", "control_cycles", "activation_access_cycles", "prefill_cycles",
)
ACTIVITY_LAYOUT = struct.Struct("<10Q")
ERRORS = ("", "BAD_VERSION", "BAD_LENGTH", "BAD_CRC", "BAD_OPCODE", "BUSY", "NOT_READY",
          "BAD_RANGE", "TIMEOUT", "INTERNAL", "VERIFY_FAILED")


class ProtocolError(RuntimeError):
    pass


def crc16(data):
    return binascii.crc_hqx(data, 0xFFFF)


@dataclass(frozen=True)
class Frame:
    opcode: int
    request_id: int
    payload: bytes = b""

    def encode(self):
        if len(self.payload) > MAX_PAYLOAD:
            raise ValueError("payload exceeds protocol bound")
        body = struct.pack("<BBHH", VERSION, self.opcode, self.request_id, len(self.payload)) + self.payload
        return MAGIC + body + struct.pack("<H", crc16(body))


def read_frame(transport, timeout):
    deadline = time.monotonic() + timeout

    def read_exact(size):
        data = bytearray()
        while len(data) < size:
            if time.monotonic() >= deadline:
                raise TimeoutError("serial frame timed out")
            data.extend(transport.read(size - len(data)))
        return bytes(data)

    previous = b""
    while True:
        value = read_exact(1)
        if previous + value == MAGIC:
            break
        previous = value
    header = read_exact(6)
    version, opcode, request_id, length = struct.unpack("<BBHH", header)
    if version != VERSION or length > MAX_PAYLOAD:
        raise ProtocolError("invalid response version or length")
    payload = read_exact(length)
    (checksum,) = struct.unpack("<H", read_exact(2))
    if checksum != crc16(header + payload):
        raise ProtocolError("invalid response CRC")
    return Frame(opcode, request_id, payload)


@dataclass(frozen=True)
class DeviceInfo:
    profile: str
    backend: str
    dim: int
    layers: int
    heads: int
    context: int
    vocab: int
    clock_hz: int
    model_id_prefix: str
    build_id_prefix: str
    provisioning_ready: bool

    @classmethod
    def decode(cls, payload):
        if len(payload) != INFO_LAYOUT.size:
            raise ProtocolError("invalid INFO length")
        p, b, d, l, h, c, v, clock, model, build, ready = INFO_LAYOUT.unpack(payload)
        if p >= len(PROFILES) or b >= len(BACKENDS) or ready > 1:
            raise ProtocolError("invalid INFO profile, backend or ready flag")
        profile = tuple(PROFILES.values())[p]
        if (d, l, h, c, v) != (profile.dim, profile.layers, profile.heads, profile.context, profile.vocab) or not clock:
            raise ProtocolError("invalid INFO dimensions or clock")
        return cls(profile.name, BACKENDS[b], d, l, h, c, v,
                   clock, model.hex(), build.hex(), bool(ready))


class Device:
    def __init__(self, transport, timeout=5):
        self.transport = transport
        self.timeout = timeout
        self.request_id = 0

    def send(self, opcode, payload=b""):
        self.request_id = (self.request_id + 1) & 0xFFFF
        frame = Frame(opcode, self.request_id, payload).encode()
        self.transport.write(frame)

    def receive(self, expected):
        frame = read_frame(self.transport, self.timeout)
        if frame.request_id != self.request_id:
            raise ProtocolError(f"unexpected request ID {frame.request_id}")
        if frame.opcode == ERROR:
            if len(frame.payload) != 3:
                raise ProtocolError("invalid ERROR length")
            code, detail = struct.unpack("<BH", frame.payload)
            name = ERRORS[code] if 0 < code < len(ERRORS) else f"error {code}"
            raise ProtocolError(f"device responded {name} (detail {detail})")
        if frame.opcode != expected:
            raise ProtocolError(f"unexpected opcode 0x{frame.opcode:02x}")
        return frame.payload

    def info(self, model_id=None, backend=None, profile=None, build_id=None):
        self.send(GET_INFO)
        result = DeviceInfo.decode(self.receive(INFO))
        for field, expected in (("model_id_prefix", model_id), ("build_id_prefix", build_id),
                                ("backend", backend), ("profile", profile)):
            actual = getattr(result, field)
            if expected is not None and (expected.lower()[:16] if field.endswith("_prefix") else expected) != actual:
                raise ProtocolError(f"unexpected {field}: {actual}")
        return result

    def acknowledge(self, opcode, payload=b""):
        self.send(opcode, payload)
        if self.receive(ACK) != bytes([opcode]):
            raise ProtocolError("invalid acknowledgement")

    def provision(self, signs, device_info):
        if device_info.backend != "external":
            raise ProtocolError("provisioning is available on the external backend")
        expected_len = PROFILES[device_info.profile].counts()["binary"] // 8
        if len(signs) != expected_len:
            raise ValueError("sign image length does not match the device profile")
        for offset in range(0, len(signs), 256):
            chunk = signs[offset:offset+256]
            self.acknowledge(LOAD_SIGNS, struct.pack("<IH", offset, len(chunk)) + chunk)
        self.acknowledge(VERIFY_SIGNS, struct.pack("<I", binascii.crc32(signs)))

    def activity(self):
        self.send(GET_ACTIVITY)
        payload = self.receive(ACTIVITY)
        if len(payload) != ACTIVITY_LAYOUT.size:
            raise ProtocolError("invalid ACTIVITY length")
        return dict(zip(ACTIVITY_COUNTERS, ACTIVITY_LAYOUT.unpack(payload), strict=True))

    def generate(self, prompt, count, device_info, on_byte=None, *, activity=False):
        if not prompt or count < 1 or len(prompt) + count > device_info.context:
            raise ValueError("prompt and continuation must be nonempty and fit the device context")
        if max(prompt) >= device_info.vocab:
            raise ValueError("prompt contains a token outside the model vocabulary")
        if not device_info.provisioning_ready:
            raise ProtocolError("device requires sign provisioning")
        start = time.perf_counter()
        self.send(GENERATE, struct.pack("<HH", len(prompt), count) + prompt)
        output = bytearray()
        for index in range(count):
            payload = self.receive(TOKEN)
            if len(payload) != 3:
                raise ProtocolError("invalid TOKEN length")
            token_index, token = struct.unpack("<HB", payload)
            if token_index != index:
                raise ProtocolError(f"expected token index {index}, got {token_index}")
            if token >= device_info.vocab:
                raise ProtocolError("device returned a token outside the model vocabulary")
            if index == 0:
                first_time = time.perf_counter() - start
            output.append(token)
            if on_byte is not None:
                on_byte(token)
        payload = self.receive(DONE)
        wall_time = time.perf_counter() - start
        if len(payload) != 98:
            raise ProtocolError("invalid DONE length")
        received, *counts = struct.unpack("<H12Q", payload)
        stats = dict(zip(COUNTERS, counts, strict=True))
        if (received != count or stats["transformer_steps"] != len(prompt) + count - 1
                or stats["output_projections"] != count
                or stats["first_token_cycles"] + stats["decode_cycles"] != stats["core_cycles"]):
            raise ProtocolError("inconsistent completion counters")
        if device_info.backend != "external" and any(counts[8:]):
            raise ProtocolError("unexpected off-chip traffic")
        if activity:
            stats.update(self.activity())
        return dict(info=asdict(device_info), prompt_hex=prompt.hex(), output_hex=bytes(output).hex(),
                    generated_count=count, counters=stats, wall_time_s=wall_time, first_token_wall_s=first_time)
