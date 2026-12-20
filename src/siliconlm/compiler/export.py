import json
import zlib
from hashlib import sha256
from pathlib import Path
from tempfile import NamedTemporaryFile

import numpy as np

from ..config import ARITHMETIC_VERSION, BACKENDS, PROFILES
from ..factors import validate_factors
from ..integer_ref import IntegerModel
from ..quantization import attention_multiplier, exp_lut, quantize
from .constant_codegen import LEARNED_TABLES, constant_parameters as render_constants
from .fixed_codegen import FIXED_STRATEGIES, compact_tile, fixed_tile, tiled_tile
from .factor_codegen import render_factors
from .manifest import canonical_json, digest
from .packing import DTYPES, LIMITS, mem_text, pack, unpack
from .projection_codegen import projection_sources

SCHEMA_VERSION = 1


def fixture(profile, seed):
    rng = np.random.Generator(np.random.PCG64(seed))
    ranges = {"sign": (0, 2), "u16": (512, 4096), "i8": (-24, 25), "i16": (160, 353)}
    return {
        name: rng.integers(*ranges[kind], size=shape, dtype=DTYPES[kind])
        for name, shape, kind in profile.tensors()
    }


def load_checkpoint(path, profile):
    import torch

    checkpoint = torch.load(path, map_location="cpu", weights_only=True)
    if (checkpoint.get("version") != SCHEMA_VERSION
            or checkpoint.get("architecture") != profile.architecture()
            or checkpoint.get("mode") != "binary"):
        raise ValueError("checkpoint version, architecture or mode is incompatible")
    raw = checkpoint["tensors"]
    if set(raw) != {name for name, _, _ in profile.tensors()}:
        raise ValueError("missing or unexpected checkpoint tensors")
    result = {}
    for name, shape, kind in profile.tensors():
        values = raw[name]
        if not isinstance(values, torch.Tensor) or values.shape != shape or not values.is_floating_point():
            raise ValueError(f"{name}: expected a floating tensor with shape {shape}")
        result[name] = quantize(values.detach().cpu().double().numpy(), kind)
    return result


def compile_model(profile, tensors, backend, root, rows=None, provenance=None, *,
                  binary_lanes=8, dense_lanes=1, fixed_strategy="direct", constant_parameters=False,
                  key_bits=8, value_bits=8, factors=None, systolic_prefill=False):
    if backend not in BACKENDS:
        raise ValueError("unknown backend")
    if binary_lanes not in (1, 2, 4, 8, 16) or dense_lanes not in (1, 2, 4, 8):
        raise ValueError("unsupported binary or dense lane count")
    if binary_lanes > profile.dim:
        raise ValueError("binary lanes cannot exceed the shortest projection row")
    if key_bits not in (4, 8) or value_bits not in (4, 8):
        raise ValueError("key and value cache widths must be 4 or 8 bits")
    cache = {} if (key_bits, value_bits) == (8, 8) else {
        "kv_cache": dict(key_bits=key_bits, value_bits=value_bits),
    }
    if fixed_strategy not in FIXED_STRATEGIES:
        raise ValueError("unknown fixed-weight arithmetic strategy")
    if (fixed_strategy != "direct" or constant_parameters) and backend != "hardwired":
        raise ValueError("specialization options require the hardwired backend")
    if factors is not None:
        if not constant_parameters or fixed_strategy != "tiled2":
            raise ValueError("factors require the hardwired constant-parameter tiled2 backend")
        factors = validate_factors(profile, factors)
    if systolic_prefill and (not factors or "q" not in factors):
        raise ValueError("systolic prefill requires a factored hardwired64 Q projection")
    prefill = {"systolic_prefill": {"min_tokens": 2, "projection": "q"}} if systolic_prefill else {}
    factor_payload = bytearray()
    factor_entries = {}
    for name, spec in (factors or {}).items():
        start = len(factor_payload)
        factor_payload.extend(pack(np.asarray(spec["u"]), "sign"))
        factor_payload.extend(pack(np.asarray(spec["v"]), "sign"))
        bits = spec["scale_bits"]
        word = 0
        for i, value in enumerate(spec["s_in"] + spec["s_out"]):
            word |= value << (i * bits)
        size = (i + 1) * bits // 8
        factor_payload.extend(word.to_bytes(size, "little"))
        factor_entries[name] = dict(rank=spec["rank"], scale_bits=bits, offset=start,
                                    payload_bytes=len(factor_payload)-start)
    hardware = {} if (binary_lanes, dense_lanes) == (8, 1) else {
        "hardware": dict(binary_lanes=binary_lanes, dense_lanes=dense_lanes),
    }
    if fixed_strategy != "direct" or constant_parameters:
        hardware.setdefault("hardware", dict(binary_lanes=binary_lanes, dense_lanes=dense_lanes))
        hardware["hardware"].update(fixed_strategy=fixed_strategy, constant_parameters=constant_parameters)
    if backend != "hybrid" and rows is not None:
        raise ValueError("specialization requires the hybrid backend")
    default_selection = [(0, "q", r) for r in range(4)]
    if backend == "hardwired":
        selection = [(layer, matrix, row)
                     for layer in range(profile.layers)
                     for matrix, (count, _) in profile.shapes().items()
                     for row in range(count)]
    else:
        selection = default_selection if backend == "hybrid" and rows is None else list(rows or [])
    if len(set(selection)) != len(selection):
        raise ValueError("duplicate specialized rows")
    for layer, matrix, row in selection:
        if (not 0 <= layer < profile.layers or matrix not in profile.shapes()
                or not 0 <= row < profile.shapes()[matrix][0]):
            raise ValueError("specialized row outside the model")
    selection = sorted(selection)
    if set(tensors) != {name for name, _, _ in profile.tensors()}:
        raise ValueError("missing or unexpected model tensors")

    images = {name: bytearray() for name in ("signs", "scales", "embedding", "position", "norm")}
    entries, canonical = {}, []
    for name, shape, kind in profile.tensors():
        values = np.asarray(tensors[name])
        if values.shape != shape:
            raise ValueError(f"{name}: expected shape {shape}, got {values.shape}")
        lo, hi = LIMITS[kind]
        if values.dtype.kind not in "iu" or np.any(values < lo) or np.any(values > hi):
            raise ValueError(f"{name}: tensor outside {kind} range")
        image = "signs" if kind == "sign" else "scales" if kind == "u16" else name
        data = pack(values, kind)
        entries[name] = dict(shape=shape, kind=kind, image=image, offset=len(images[image]),
                             size=len(data), sha256=sha256(data).hexdigest())
        canonical.append(data)
        images[image].extend(data)

    identity = {"architecture": profile.architecture(), "arithmetic_version": ARITHMETIC_VERSION}
    if factors:
        identity["factor_layout"] = factor_entries
        canonical.append(bytes(factor_payload))
    model_id = digest(canonical_json(identity), *canonical)
    activity = {"activity_version": 1} if profile.alphabet else {}
    build_id = digest(bytes.fromhex(model_id), canonical_json({
        "backend": backend, "rows": selection, "schema_version": SCHEMA_VERSION,
    } | hardware | activity | cache | prefill))
    target = Path(root) / profile.name / model_id / backend
    if hardware or cache or (backend == "hybrid" and selection != default_selection):
        target /= build_id

    fixed_rows, selected, compact, row_map = {}, [], bytearray(), []
    for layer in range(profile.layers):
        for matrix, (nr, nc) in profile.shapes().items():
            name = f"layers.{layer}.{matrix}.weight"
            offset = entries[name]["offset"]
            stride = nc // 8
            for row in range(nr):
                if (layer, matrix, row) in selection:
                    if matrix not in (factors or {}):
                        fixed_rows[len(row_map)] = tensors[name][row]
                    selected.append(dict(layer=layer, matrix=matrix, row=row,
                                         scale_row=len(row_map),
                                         coefficients=factors[matrix]["rank"] if matrix in (factors or {}) else nc))
                    row_map.append(None)
                else:
                    row_map.append(len(compact))
                    compact.extend(images["signs"][offset + row * stride:offset + (row + 1) * stride])

    rom_signs = compact if backend in ("hybrid", "hardwired") else images["signs"]
    sign_bytes = 2 if binary_lanes == 16 and backend != "external" else 1
    memory = {
        "signs.mem": (np.frombuffer(rom_signs, dtype=f"<u{sign_bytes}"), 8 * sign_bytes),
        "scales.mem": (np.frombuffer(images["scales"], dtype="<u2"), 16),
        "embedding.mem": (np.frombuffer(images["embedding"], dtype=f"<u{dense_lanes}"), 8 * dense_lanes),
        "position.mem": (np.frombuffer(images["position"], dtype="i1"), 8),
        "norm.mem": (np.frombuffer(images["norm"], dtype="<i2"), 16),
        "exp_lut.mem": (exp_lut(), 13),
    }
    if backend == "hardwired":
        del memory["signs.mem"]
    if fixed_strategy == "tiled2":
        fixed_source = compact_tile(fixed_rows, profile.hidden)
    elif fixed_strategy == "tiled":
        fixed_source = tiled_tile(fixed_rows)
    else:
        fixed_source = fixed_tile(fixed_rows, profile.hidden, strategy=fixed_strategy)
    if constant_parameters:
        if factors:
            scale_words = memory["scales.mem"][0].copy()
            for row in selected:
                if row["matrix"] in factors:
                    scale_words[row["scale_row"]] = 0
            memory["scales.mem"] = scale_words, 16
        fixed_source += render_constants(memory)
        for name in LEARNED_TABLES:
            del memory[f"{name}.mem"]
    # Four uniform rows use arithmetic addressing. Arbitrary selections use an address map.
    default_hybrid = backend == "hybrid" and selection == default_selection
    if backend == "hybrid" and not default_hybrid:
        memory["row_map.mem"] = ([v if v is not None else 65535 for v in row_map], 16)
    crc32 = zlib.crc32(images["signs"])
    constants = {
        "MODEL_PROFILE": tuple(PROFILES).index(profile.name), "MODEL_BACKEND": BACKENDS.index(backend),
        "MODEL_LAYERS": profile.layers, "MODEL_DIM": profile.dim, "MODEL_HEADS": profile.heads,
        "MODEL_HEAD_DIM": profile.head_dim, "MODEL_HIDDEN": profile.hidden,
        "MODEL_CONTEXT": profile.context, "MODEL_VOCAB": profile.vocab,
        "MODEL_ROWS": profile.counts()["scale"], "MODEL_SIGN_BYTES": len(images["signs"]),
        "MODEL_ROM_BYTES": len(rom_signs), "MODEL_ATTN_MUL": attention_multiplier(profile.head_dim),
        "MODEL_FIXED_ROWS": len(selected), "MODEL_MAP": int("row_map.mem" in memory),
        "MODEL_ARITHMETIC": ARITHMETIC_VERSION,
    }
    if hardware:
        constants.update(MODEL_BINARY_LANES=binary_lanes, MODEL_DENSE_LANES=dense_lanes)
    if constant_parameters:
        constants["MODEL_PARAMETER_LOGIC"] = 1
    if fixed_strategy in ("tiled", "tiled2"):
        constants["MODEL_FIXED_TILED"] = 1
    if fixed_strategy == "tiled2":
        constants["MODEL_FIXED_TILE_LANES"] = 2
    if activity:
        constants["MODEL_ACTIVITY"] = 1
    if cache:
        constants.update(MODEL_KV_KEY_BITS=key_bits, MODEL_KV_VALUE_BITS=value_bits)
    if factors:
        constants["MODEL_FACTORS"] = max(spec["rank"] for spec in factors.values())
        fixed_source += render_factors(factors, profile.hidden)
    if systolic_prefill:
        constants.update(MODEL_SYSTOLIC_PREFILL=2, MODEL_PREFILL_RANK=factors["q"]["rank"])
        fixed_source += projection_sources(tensors["layers.0.q.weight"], tensors["layers.0.q.scale"], factors["q"])
    header = "".join(f"`define {name} {value}\n" for name, value in constants.items())
    header += (f"`define MODEL_ID 64'h{model_id[:16]}\n"
               f"`define MODEL_BUILD_ID 64'h{build_id[:16]}\n"
               f"`define MODEL_SIGN_CRC 32'h{crc32:08x}\n")
    trace = []
    prompt = bytes((0, 65 % profile.vocab, profile.vocab - 1))
    output = IntegerModel(profile, tensors, factors=factors, key_bits=key_bits, value_bits=value_bits).generate(
        prompt, 3, trace)
    golden = dict(arithmetic_version=ARITHMETIC_VERSION, prompt=prompt.hex(), count=3,
                  output=output.hex(), steps=trace, model_id=model_id)
    payloads = {
        "model_params.svh": header.encode(), "signs.bin": bytes(images["signs"]),
        "fixed_tile.sv": fixed_source.encode(),
        "golden_vectors.jsonl": canonical_json(golden) + b"\n",
    }
    for name, (values, bits) in memory.items():
        payloads[name] = mem_text(values, bits).encode()
    for name in ("embedding", "position", "norm", "scales"):
        payloads[f"{name}.bin"] = bytes(images[name])
    coverage = sum(row["coefficients"] for row in selected)
    if factors:
        payloads["factors.bin"] = bytes(factor_payload)
        coverage += sum(profile.shapes()[m][1] * spec["rank"] for m, spec in factors.items())
    manifest = identity | hardware | activity | cache | prefill | {
        "schema_version": SCHEMA_VERSION, "model_id": model_id, "build_id": build_id,
        "backend": backend, "provenance": provenance or {"kind": "test-fixture"},
        "counts": profile.counts(), "tensors": entries, "sign_crc32": crc32,
        "quantization": {"activations": "signed Q4", "norm": "signed Q8", "scales": "unsigned Q16",
                         "sign": "0=-1, 1=+1; LSB first", "rounding": "nearest ties away from zero"},
        "attention_multiplier": constants["MODEL_ATTN_MUL"],
        "specialized_rows": selected, "specialized_signs": coverage,
        "specialization_coverage": 1.0 if factors else coverage / profile.counts()["binary"],
        "physical_sign_offsets": row_map if backend == "hybrid" else None,
        "memories": {name: {"word_bits": bits, "depth": len(values), "banks": 1}
                     for name, (values, bits) in memory.items()},
        "payload_sha256": {name: sha256(data).hexdigest() for name, data in payloads.items()},
    }
    if factors:
        manifest["factor_arithmetic"] = dict(input_scale="unsigned Q8, Q12 or Q16", scaled_input="signed Q12",
                                             scaled_input_bits=16, intermediate_bits=24,
                                             accumulator_bits=32, output="signed Q4")
        manifest["factor_scale_issues"] = sum(profile.shapes()[m][1] for m in factors)
    if backend == "hardwired":
        nonbinary = sum(count for kind, count in profile.counts().items() if kind != "binary")
        manifest["parameter_storage"] = {
            "fixed_binary": coverage, "rom_binary": 0,
            "rom_nonbinary": 0 if constant_parameters else nonbinary,
            "constant_nonbinary": nonbinary if constant_parameters else 0,
        }
        manifest["fixed_strategy"] = fixed_strategy
    payloads["model_manifest.json"] = canonical_json(manifest) + b"\n"
    target.mkdir(parents=True, exist_ok=True)
    # Publish the manifest last so a partially copied image fails verification.
    for name, data in payloads.items():
        path = target / name
        if not path.exists() or path.read_bytes() != data:
            with NamedTemporaryFile(dir=target, delete=False) as stream:
                stream.write(data)
                temp = Path(stream.name)
            try:
                temp.replace(path)
            finally:
                temp.unlink(missing_ok=True)
    return target


def load_artifacts(path):
    path = Path(path)
    manifest = json.loads((path / "model_manifest.json").read_bytes())
    profile = PROFILES[manifest["architecture"]["name"]]
    if (manifest["schema_version"] != SCHEMA_VERSION
            or manifest["arithmetic_version"] != ARITHMETIC_VERSION
            or manifest["architecture"] != profile.architecture()):
        raise ValueError("incompatible model manifest")
    payloads = {}
    for name, expected in manifest["payload_sha256"].items():
        if Path(name).name != name:
            raise ValueError("invalid payload name")
        payload = (path / name).read_bytes()
        if sha256(payload).hexdigest() != expected:
            raise ValueError(f"payload hash mismatch: {name}")
        payloads[name] = payload
    tensors, parts = {}, []
    for name, shape, kind in profile.tensors():
        entry = manifest["tensors"][name]
        offset, size = entry["offset"], entry["size"]
        data = payloads[entry["image"] + ".bin"][offset:offset + size]
        if sha256(data).hexdigest() != entry["sha256"]:
            raise ValueError(f"tensor hash mismatch: {name}")
        tensors[name] = unpack(data, shape, kind)
        parts.append(data)
    identity = {key: manifest[key] for key in ("architecture", "arithmetic_version")}
    if "factor_layout" in manifest:
        identity["factor_layout"] = manifest["factor_layout"]
        packed = payloads["factors.bin"]
        parts.append(packed)
        factors = {}
        for matrix, entry in manifest["factor_layout"].items():
            out, n_in = profile.shapes()[matrix]
            rank, bits, offset, size = (entry[key] for key in ("rank", "scale_bits", "offset", "payload_bytes"))
            if (rank not in (8, 16, 24, 32) or bits not in (8, 12, 16)
                    or type(offset) is not int or not 0 <= offset <= len(packed)
                    or size != (out+n_in)*(rank+bits)//8 or offset+size > len(packed)):
                raise ValueError(f"invalid packed factor layout: {matrix}")
            u_size, v_size = out*rank//8, n_in*rank//8
            data = packed[offset:offset+size]
            scales = int.from_bytes(data[u_size+v_size:], "little")
            values = [scales >> (i*bits) & ((1 << bits)-1) for i in range(n_in+out)]
            factors[matrix] = dict(rank=rank, scale_bits=bits,
                                   u=unpack(data[:u_size], (out, rank), "sign").tolist(),
                                   v=unpack(data[u_size:u_size+v_size], (n_in, rank), "sign").tolist(),
                                   s_in=values[:n_in], s_out=values[n_in:])
        tensors["factors"] = validate_factors(profile, factors)
    if digest(canonical_json(identity), *parts) != manifest["model_id"]:
        raise ValueError("model ID hash mismatch")
    if ("factor_layout" in manifest or "kv_cache" in manifest or "systolic_prefill" in manifest
            or manifest.get("fixed_strategy") == "tiled2"):
        selection = sorted((r["layer"], r["matrix"], r["row"]) for r in manifest["specialized_rows"])
        settings = {key: manifest[key] for key in ("backend", "schema_version", "hardware",
                    "activity_version", "kv_cache", "systolic_prefill") if key in manifest}
        expected = digest(bytes.fromhex(manifest["model_id"]), canonical_json(settings | {"rows": selection}))
        if expected != manifest["build_id"]:
            raise ValueError("build ID hash mismatch")
    return manifest, tensors
