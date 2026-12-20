import numpy as np

from .constant_codegen import boolean_selectors
from .fixed_codegen import tiled_tile


def projection_sources(q, scales, factor=None):
    scale_in = None
    if factor:
        rows = dict(enumerate(np.asarray(factor["v"]).T))
        rows.update({64+i: row for i, row in enumerate(factor["u"])})
        sign_table = np.zeros((128, 64), dtype=np.uint8)
        for i, row in rows.items():
            sign_table[i, :len(row)] = row
        coefficients = tiled_tile(rows, width=24)
        scale_in = [v << (16-factor["scale_bits"]) for v in factor["s_in"]]
        scales = [v << (16-factor["scale_bits"]) for v in factor["s_out"]]
    else:
        coefficients = tiled_tile(dict(enumerate(q)))
        sign_table = q
    lines = ["module q_sign(input wire [6:0] row, input wire [5:0] k, output wire positive);",
             "    wire [12:0] address = {row, k};"]
    node, = boolean_selectors(sign_table.ravel(), 1, "address", "q_sign", lines)
    lines.extend((f"    assign positive = {node};", "endmodule"))
    for name, values in (("q_scale", scales), ("q_in_scale", scale_in)):
        if values is not None:
            lines.append(f"module {name}(input wire [5:0] channel, output wire [15:0] scale);")
            nodes = boolean_selectors(values, 16, "channel", name, lines)
            lines.extend((f"    assign scale = {{{', '.join(nodes)}}};", "endmodule"))
    return coefficients.replace("module fixed_tile(", "module prefill_fixed_tile(", 1) + "\n".join(lines) + "\n"
