import argparse
import json
import random
from pathlib import Path

from siliconlm.compiler.export import load_artifacts
from siliconlm.compiler.fixed_codegen import fixed_tile

ROOT = Path(__file__).resolve().parents[1]
MODES = ("runtime", "direct", "shared")

WRAPPER = """module siliconlm_dot (
    input wire clk,
    input wire [63:0] x,
    input wire [63:0] signs,
    input wire [2:0] row,
    output reg [11:0] result
);
    reg [63:0] x_q, signs_q;
    reg [2:0] row_q;
    wire [31:0] sum;
    always @(posedge clk) begin
        x_q <= x;
        signs_q <= signs;
        row_q <= row;
        result <= sum[11:0];
    end
    COMPUTATION
endmodule
"""

CONFIG = """export DESIGN_NAME = siliconlm_dot
export DESIGN_NICKNAME = siliconlm_MODE
export PLATFORM = sky130hd
export VERILOG_FILES = $(dir $(DESIGN_CONFIG))kernel.sv BINARY_DOT
export SDC_FILE = $(dir $(DESIGN_CONFIG))timing.sdc
export DIE_AREA = 0 0 150 150
export CORE_AREA = 5 5 145 145
export PLACE_DENSITY = 0.42
"""

SDC = """create_clock -name clk -period 20 [get_ports clk]
set_input_delay 2 -clock clk [get_ports {x* signs* row*}]
set_output_delay 2 -clock clk [get_ports {result*}]
"""

TESTBENCH = """`timescale 1ns/1ps
module tb;
    reg clk = 0;
    always #10 clk = !clk;
    reg [63:0] x, signs = 64'hSIGNS;
    reg [2:0] row;
    wire signed [11:0] result;
    siliconlm_dot dut (.*);
    integer file, status, expected, count = 0;
    initial begin
        $dumpfile("kernel.vcd");
        $dumpvars(1, tb.dut);
        file = $fopen("../vectors.txt", "r");
        while (1) begin
            @(negedge clk);
            status = $fscanf(file, "%h %h %d", x, row, expected);
            if (status != 3) break;
            repeat (2) @(posedge clk);
            #1;
            if (int'(result) != expected) $fatal(1, "row %0d expected %0d got %0d", row, expected, result);
            count++;
        end
        if (count != 512) $fatal(1, "expected 512 vectors");
        $display("Verified %0d exact registered dot products", count);
        $finish;
    end
endmodule
"""


def prepare(model, out):
    manifest, tensors = load_artifacts(model)
    signs = tensors["layers.0.q.weight"][:8, :8]
    if signs.shape != (8, 8):
        raise ValueError("ASIC experiment requires at least an 8 by 8 Q projection")
    encoded = sum(int(sign) << index for index, sign in enumerate(signs.flat))
    rng = random.Random(42)
    vectors = []
    for index in range(64):
        activation = ([-128] * 8 if index == 0 else [127] * 8 if index == 1
                      else [rng.randrange(-128, 128) for _ in range(8)])
        word = sum((value & 255) << (8*i) for i, value in enumerate(activation))
        for row, bits in enumerate(signs):
            expected = sum(value if bit else -value for value, bit in zip(activation, bits, strict=True))
            vectors.append(f"{word:016x} {row:x} {expected}")
    out.mkdir(parents=True, exist_ok=True)
    (out / "vectors.txt").write_text("\n".join(vectors) + "\n")
    (out / "experiment.json").write_text(json.dumps(
        dict(model_id=manifest["model_id"], matrix="layers.0.q.weight[0:8,0:8]", signs=f"{encoded:016x}",
             vector_count=len(vectors), clock_ns=20, platform="sky130hd"), sort_keys=True, indent=2) + "\n")
    proof = f"""module kernel_equivalence(input wire [63:0] x, input wire [2:0] row, output wire good);
    wire [63:0] weights = 64'h{encoded:016x};
    wire signed [31:0] runtime_sum, direct_sum, shared_sum;
    binary_dot #(.LANES(8)) reference (
        .activations(x), .signs(weights[8*row+:8]), .mask(8'hff), .sum(runtime_sum)
    );
    fixed_direct direct (.x(x), .row({{13'b0,row}}), .hit(), .sum(direct_sum));
    fixed_shared shared (.x(x), .row({{13'b0,row}}), .hit(), .sum(shared_sum));
    assign good = runtime_sum == direct_sum && direct_sum == shared_sum;
endmodule
"""
    for strategy in ("direct", "shared"):
        proof += fixed_tile(dict(enumerate(signs)), 8, f"fixed_{strategy}", strategy=strategy)
    (out / "equivalence.sv").write_text(proof, newline="\n")
    binary_dot = (ROOT / "rtl/compute/binary_dot.sv").as_posix()
    for mode in MODES:
        path = out / mode
        path.mkdir(exist_ok=True)
        if mode == "runtime":
            code = WRAPPER.replace("COMPUTATION", """binary_dot #(.LANES(8)) dot (
        .activations(x_q), .signs(signs_q[8*row_q+:8]), .mask(8'hff), .sum(sum)
    );""")
        else:
            code = WRAPPER.replace("COMPUTATION", """fixed_tile dot (
        .x(x_q), .row({13'b0, row_q}), .hit(), .sum(sum)
    );""")
            code += fixed_tile(dict(enumerate(signs)), 8, strategy=mode)
        (path / "kernel.sv").write_text(code, newline="\n")
        (path / "config.mk").write_text(CONFIG.replace("MODE", mode).replace(
            "BINARY_DOT", binary_dot if mode == "runtime" else ""), newline="\n")
        (path / "timing.sdc").write_text(SDC, newline="\n")
        (path / "tb.sv").write_text(TESTBENCH.replace("SIGNS", f"{encoded:016x}"), newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Prepare matched SKY130 binary projection kernels")
    parser.add_argument("--model-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    prepare(args.model_dir, args.output.resolve())
