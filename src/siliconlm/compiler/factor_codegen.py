import numpy as np

from ..config import MATRICES
from .constant_codegen import boolean_selectors
from .fixed_codegen import compact_tile


def render_factors(factors, hidden):
    rows = {}
    scales = [0] * (len(MATRICES) * 2 * hidden)
    ranks = [0] * len(MATRICES)
    stride_bits = (hidden - 1).bit_length()
    for name, spec in factors.items():
        matrix = MATRICES.index(name)
        base = matrix * 2 * hidden
        ranks[matrix] = spec["rank"]
        for phase, (signs, values) in enumerate(((np.asarray(spec["v"]).T, spec["s_in"]),
                                                (spec["u"], spec["s_out"]))):
            start = base + phase * hidden
            rows.update({start + row: bits for row, bits in enumerate(signs)})
            scales[start:start+len(values)] = [v << (16 - spec["scale_bits"]) for v in values]
    lines = [
        "module factor_constants(input wire [2:0] matrix, input wire phase,",
        f"    input wire [{stride_bits-1}:0] index, output wire [5:0] rank, output wire [15:0] scale);",
        f"    wire [{stride_bits+3}:0] address = {{matrix, phase, index}};",
    ]
    rank = boolean_selectors(ranks, 6, "matrix", "factor_rank", lines)
    scale = boolean_selectors(scales, 16, "address", "factor_scale", lines)
    lines += [f"    assign rank = {{{', '.join(rank)}}};",
              f"    assign scale = {{{', '.join(scale)}}};", "endmodule", ""]
    return compact_tile(rows, hidden, width=24, name="factor_tile") + "\n".join(lines)
