def fixed_tile(rows, input_width, name="fixed_tile"):
    """Rows map canonical scale-row IDs to complete bool sign vectors."""
    lines = [
        f"module {name}(",
        f"    input wire [{input_width * 8 - 1}:0] x,",
        "    input wire [15:0] row,",
        "    output reg hit,",
        "    output reg signed [31:0] sum",
        ");",
    ]
    if not rows:
        lines.extend(["    wire unused = &{1'b0, x, row};",
                      "    initial begin hit = 0; sum = 0; end", "endmodule"])
        return "\n".join(lines) + "\n"
    roots = {}
    for row_id, signs in sorted(rows.items()):
        nodes = []
        for i, bit in enumerate(signs):
            node = f"r{row_id}_l0_{i}"
            operand = f"$signed({{x[{i * 8 + 7}], x[{i * 8} +: 8]}})"
            lines.append(f"    wire signed [8:0] {node} = {' ' if bit else '-'}{operand};")
            nodes.append(node)
        width, level = 9, 1
        while len(nodes) > 1:
            width += 1
            parents = []
            for i in range(0, len(nodes), 2):
                node = f"r{row_id}_l{level}_{i // 2}"
                terms = [f"$signed({{{n}[{width - 2}], {n}}})" for n in nodes[i:i+2]]
                lines.append(f"    wire signed [{width - 1}:0] {node} = {' + '.join(terms)};")
                parents.append(node)
            nodes, level = parents, level + 1
        roots[row_id] = (nodes[0], width)
    lines += ["    always @* begin", "        hit = 1'b1;", "        case (row)"]
    for row, (root, width) in roots.items():
        lines.append(f"            16'd{row}: sum = {{{{{32 - width}{{{root}[{width - 1}]}}}}, {root}}};")
    lines += ["            default: begin hit = 1'b0; sum = '0; end",
              "        endcase", "    end", "endmodule"]
    return "\n".join(lines) + "\n"
