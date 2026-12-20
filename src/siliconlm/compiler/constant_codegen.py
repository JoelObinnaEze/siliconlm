LEARNED_TABLES = ("embedding", "position", "norm", "scales")


def boolean_selectors(words, width, address, prefix, lines):
    address_bits = (len(words) - 1).bit_length()
    words = [int(word) for word in words] + [0] * ((1 << address_bits) - len(words))
    cache = {}

    def selector(bits):
        if not any(bits):
            return "1'b0"
        if all(bits):
            return "1'b1"
        if bits not in cache:
            middle = len(bits) // 2
            low, high = selector(bits[:middle]), selector(bits[middle:])
            if low == high:
                return low
            node = f"{prefix}_bit_{len(cache)}"
            index = len(bits).bit_length() - 2
            lines.append(f"    wire {node} = {address}[{index}] ? {high} : {low};")
            cache[bits] = node
        return cache[bits]

    return [selector(tuple((word >> bit) & 1 for word in words))
            for bit in range(width - 1, -1, -1)]


def constant_parameters(memory):
    """Emit Boolean selectors and enabled output registers, with no memory declaration."""
    lines = ["module learned_constants(", "    input wire clk,"]
    for name in LEARNED_TABLES:
        values, width = memory[f"{name}.mem"]
        address_bits = (len(values) - 1).bit_length()
        lines.extend([
            f"    input wire {name}_enable,",
            f"    input wire [{address_bits - 1}:0] {name}_address,",
            f"    output reg [{width - 1}:0] {name}_data,",
        ])
    lines[-1] = lines[-1].rstrip(",")
    lines.append(");")

    for name in LEARNED_TABLES:
        values, width = memory[f"{name}.mem"]
        words = [int(value) for value in values]
        address_bits = (len(words) - 1).bit_length()
        words.extend([0] * ((1 << address_bits) - len(words)))
        cache = {}

        def selector(bits):
            if not any(bits):
                return "1'b0"
            if all(bits):
                return "1'b1"
            if bits not in cache:
                middle = len(bits) // 2
                low, high = selector(bits[:middle]), selector(bits[middle:])
                if low == high:
                    cache[bits] = low
                else:
                    node = f"{name}_bit_{len(cache)}"
                    address = len(bits).bit_length() - 2
                    lines.append(f"    wire {node} = {name}_address[{address}] ? {high} : {low};")
                    cache[bits] = node
            return cache[bits]

        selected = [selector(tuple((word >> bit) & 1 for word in words))
                    for bit in range(width - 1, -1, -1)]
        lines.append(f"    always @(posedge clk) if ({name}_enable) "
                     f"{name}_data <= {{{', '.join(selected)}}};")
    return "\n".join(lines + ["endmodule", ""])
