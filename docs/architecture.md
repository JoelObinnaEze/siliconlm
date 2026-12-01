# Architecture

Each request pre-fills causal K/V state, projects the final prompt token,
and feeds each resulting byte back into the token engine. Each request owns
its position space, so prior cache contents need no bulk reset. The LM
head shares the input token embedding table.

All model backends share the transformer schedule. The resident variant
reads on-chip signs. Hybrid replaces selected complete rows with generated
add/subtract circuits. The external experiment moves the packed sign data
to a separately provisioned backend.
