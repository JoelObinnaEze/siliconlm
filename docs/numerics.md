# Integer arithmetic v1

The normative equations are in [creation.md §5](../creation.md#5-exact-fixed-point-arithmetic-contract).
Activations use signed Q4, norm gains signed Q8, scale factors unsigned Q16.
Signed division rounds to nearest with half ties away from zero. Saturate only at
the specified INT8 boundaries. The output head compares full raw signed
logits in byte order, retaining the first maximum.

The compiler uses decimal arithmetic for the exponential table and head-size
constant. The reference forward path uses integer arithmetic throughout.
