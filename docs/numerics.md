# Integer arithmetic v1

The [integer reference](../src/siliconlm/integer_ref.py) defines the
public arithmetic contract. See [verification](verification.md) for
the checks against the RTL.
Activations use signed Q4, norm gains signed Q8, scale factors unsigned Q16.
Signed division rounds to nearest with half ties away from zero. Saturate only at
the specified INT8 boundaries. The output head compares full raw signed
logits in byte order, retaining the first maximum.

The compiler uses decimal arithmetic for the exponential table and head-size
constant. The reference forward path uses integer arithmetic throughout.

The RTL norm square accumulation covers 1,048,576 plus the epsilon
term. Since D is a power of two, the radicand is evaluated as
`(S + D) << (16 - log2(D))`, avoiding a narrow intermediate left shift
before division. A signed 16-bit binary row accumulator covers the largest
128-input row, including 128 copies of `+128`. The 20-bit signed attention
dot holds the largest 16-channel raw magnitude of 262,144. A 27-bit signed
value accumulator covers the 33,554,432 maximum absolute weighted sum.
Both use widened operands before final scaling or division.
