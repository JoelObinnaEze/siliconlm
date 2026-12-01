import subprocess
import time
from pathlib import Path


class SerialTransport:
    def __init__(self, port, baud, timeout):
        import serial

        self.port = serial.Serial(port, baud, timeout=0.05, write_timeout=timeout)
        self.port.reset_input_buffer()

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.port.close()

    def write(self, data):
        # The Tang Nano USB bridge dropped bytes on longer host writes in loopback.
        for offset in range(0, len(data), 32):
            chunk = data[offset:offset+32]
            if self.port.write(chunk) != len(chunk):
                raise OSError("short UART write")
            if offset + len(chunk) < len(data):
                time.sleep(20 * len(chunk) / self.port.baudrate + 0.002)

    def read(self, size):
        return self.port.read(size)


class SimTransport:
    """Exchange bytes with the Verilated protocol and inference engine."""

    def __init__(self, binary):
        binary = Path(binary).resolve()
        self.process = subprocess.Popen([str(binary)], cwd=binary.parent.parent,
                                        stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.pending = bytearray()

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.close()

    def close(self):
        self.process.stdin.close()
        try:
            self.process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait()
        self.process.stdout.close()

    def _command(self, data):
        self.process.stdin.write(data + b"\n")
        self.process.stdin.flush()
        line = self.process.stdout.readline()
        if not line:
            raise RuntimeError(f"RTL simulation terminated with status {self.process.poll()}")
        return line.decode("ascii")

    def write(self, data):
        self._receive_bytes(b"w " + data.hex().encode("ascii"))

    def advance(self, cycles):
        self._receive_bytes(f"r {cycles}".encode("ascii"))

    def _receive_bytes(self, command):
        result = self._command(command)
        try:
            self.pending.extend(bytes.fromhex(result))
        except ValueError as error:
            raise RuntimeError(f"RTL simulation reported: {result.strip()}") from error

    def reset(self):
        self._command(b"reset")
        self.pending.clear()

    def bus_stats(self):
        return tuple(map(int, self._command(b"stats").split()))

    def read(self, size):
        if not self.pending:
            self.advance(8_000_000)
        data = bytes(self.pending[:size])
        del self.pending[:size]
        return data
