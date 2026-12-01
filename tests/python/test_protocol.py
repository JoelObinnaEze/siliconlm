import io

import pytest

from siliconlm.host.protocol import INFO_LAYOUT, DeviceInfo, Frame, ProtocolError, crc16, read_frame


def test_crc_and_frame_wire_format():
    assert crc16(b"123456789") == 0x29B1
    encoded = Frame(1, 0x1234).encode()
    assert encoded[:8] == b"SL\x01\x01\x34\x12\x00\x00"
    assert read_frame(io.BytesIO(b"noiseS" + encoded), 0.1) == Frame(1, 0x1234)
    with pytest.raises(ProtocolError, match="CRC"):
        read_frame(io.BytesIO(encoded[:-1] + bytes([encoded[-1] ^ 1])), 0.1)


def test_info_wire_format_and_dimensions():
    info = bytes.fromhex("01014000020440000001c0fc9b01" "0123456789abcdef" "1234567890abcfde" "01")
    assert DeviceInfo.decode(info).model_id_prefix == "0123456789abcdef"
    assert DeviceInfo.decode(info).clock_hz == 27000000
    with pytest.raises(ProtocolError, match="dimensions"):
        DeviceInfo.decode(info[:2] + b"\0" + info[3:])


def test_hardwired_profile_preserves_info_frame_layout():
    wire = INFO_LAYOUT.pack(2, 3, 8, 1, 1, 16, 32, 27000000, b"12345678", b"87654321", 1)
    info = DeviceInfo.decode(wire)
    assert (info.profile, info.backend, info.vocab) == ("hardwired8", "hardwired", 32)
