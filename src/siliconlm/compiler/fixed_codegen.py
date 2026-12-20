from .constant_codegen import boolean_selectors


FIXED_STRATEGIES = ("direct", "shared", "partition", "tiled", "tiled2")
FIXED_TILE_LANES = 4


def compact_tile(rows, max_columns, *, width=8, name="fixed_tile"):
    """Two-lane arithmetic with Boolean enables for the precomputed sums."""
    if not rows:
        return "\n".join([f"module {name}(input wire [{2*width-1}:0] x, input wire [15:0] row,",
                          "    input wire [7:0] part, output wire hit, output wire signed [31:0] sum);",
                          "    assign hit = 0; assign sum = 0;", "endmodule", ""])
    row_bits = max(1, max(rows).bit_length())
    part_bits = (max_columns // 2 - 1).bit_length()
    lines = [f"module {name}(input wire [{2*width-1}:0] x, input wire [15:0] row,",
             "    input wire [7:0] part, output wire hit, output wire signed [31:0] sum);",
             f"    wire [{row_bits+part_bits-1}:0] address = "
             f"{{row[{row_bits-1}:0], part[{part_bits-1}:0]}};",
             f"    wire signed [{width+1}:0] a = {width+2}'($signed(x[0+:{width}]));",
             f"    wire signed [{width+1}:0] b = {width+2}'($signed(x[{width}+:{width}]));",
             f"    wire signed [{width+1}:0] plus = a + b, minus = a - b;"]
    words = [0] * ((max(rows) + 1) << part_bits)
    for row, signs in rows.items():
        for part in range(0, len(signs), 2):
            words[(row << part_bits) | (part // 2)] = 1 << (2 * int(signs[part]) + int(signs[part+1]))
    selected = boolean_selectors(words, 4, "address", name, lines)
    lines += [f"    wire [3:0] enable_sum = {{{', '.join(selected)}}};",
              "    assign hit = |enable_sum;",
              f"    wire signed [{width+1}:0] negative_plus = -plus, negative_minus = -minus;",
              f"    wire signed [{width+1}:0] selected_sum = (enable_sum[3] ? plus : '0) |",
              "        (enable_sum[2] ? minus : '0) | (enable_sum[1] ? negative_minus : '0) |",
              "        (enable_sum[0] ? negative_plus : '0);",
              "    assign sum = 32'(selected_sum);"]
    return "\n".join(lines + ["endmodule", ""])


def tiled_tile(rows, *, width=8):
    """Time multiplex computed four-lane signed sums. The selector never produces signs."""
    lines = [f"module fixed_tile(input wire [{4*width-1}:0] x, input wire [15:0] row,",
             "    input wire [7:0] part, output reg hit, output reg signed [31:0] sum);"]
    grouped = {}
    for row, signs in sorted(rows.items()):
        for part, offset in enumerate(range(0, len(signs), FIXED_TILE_LANES)):
            signs_slice = signs[offset:offset+FIXED_TILE_LANES]
            pattern = tuple(bool(sign) for sign in signs_slice)
            grouped.setdefault(pattern, []).append((row << 8) | part)
    patterns = dict(enumerate(sorted(grouped)))
    roots = _optimized_roots(patterns, lines, "shared", width=width)
    lines += ["    always @* begin", "        hit = 1'b1;", "        case ({row, part})"]
    for index, pattern in patterns.items():
        choices = grouped[pattern]
        for start in range(0, len(choices), 8):
            literals = ", ".join(f"24'h{address:06x}" for address in choices[start:start+8])
            lines.append(f"            {literals}: sum = {roots[index]};")
    return "\n".join(lines + ["            default: begin hit = 0; sum = 0; end",
                               "        endcase", "    end", "endmodule", ""])


def _optimized_roots(rows, lines, strategy, *, width=8):
    cache = {}

    def shared(start, signs):
        negative = not bool(signs[0])
        pattern = tuple(bool(sign) != negative for sign in signs)
        key = (start, pattern)
        if key not in cache:
            bits = width + len(pattern).bit_length()
            if len(pattern) == 1:
                expression = f"{bits}'($signed(x[{width*start}+:{width}]))"
            else:
                middle = len(pattern) // 2
                left, _ = shared(start, pattern[:middle])
                right, negate_right = shared(start + middle, pattern[middle:])
                operator = "-" if negate_right else "+"
                expression = f"{bits}'({left}) {operator} {bits}'({right})"
            node = f"shared_{len(cache)}"
            lines.append(f"    wire signed [{bits-1}:0] {node} = {expression};")
            cache[key] = node
        return cache[key], negative

    def subset(indices):
        if not indices:
            return "32'sd0"
        if indices not in cache:
            width = 8 + len(indices).bit_length()
            if len(indices) == 1:
                expression = f"{width}'($signed(x[{8*indices[0]}+:8]))"
            else:
                middle = len(indices) // 2
                left, right = subset(indices[:middle]), subset(indices[middle:])
                expression = f"{width}'({left}) + {width}'({right})"
            node = f"subset_{len(cache)}"
            lines.append(f"    wire signed [{width-1}:0] {node} = {expression};")
            cache[indices] = node
        return cache[indices]

    roots = {}
    for row, signs in sorted(rows.items()):
        if strategy == "shared":
            node, negative = shared(0, signs)
            roots[row] = f"{'-' if negative else ''}32'({node})"
        else:
            positive = subset(tuple(index for index, sign in enumerate(signs) if sign))
            all_terms = subset(tuple(range(len(signs))))
            roots[row] = f"(32'({positive}) <<< 1) - 32'({all_terms})"
    return roots


def fixed_tile(rows, input_width, name="fixed_tile", *, strategy="direct"):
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
    roots = _optimized_roots(rows, lines, strategy) if strategy != "direct" else {}
    for row_id, signs in (sorted(rows.items()) if strategy == "direct" else ()):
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
        root = nodes[0]
        roots[row_id] = f"{{{{{32-width}{{{root}[{width-1}]}}}}, {root}}}"
    lines += ["    always @* begin", "        hit = 1'b1;", "        case (row)"]
    for row, expression in roots.items():
        lines.append(f"            16'd{row}: sum = {expression};")
    lines += ["            default: begin hit = 1'b0; sum = '0; end",
              "        endcase", "    end", "endmodule"]
    return "\n".join(lines) + "\n"
