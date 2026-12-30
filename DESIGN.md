# data-regenator — Design

> **Status: WORK IN PROGRESS.**

## Goal

Recover the program that generated a given output file, and use the (smaller)
program as the compressed form. Equivalent-behavior program reduction, where the
only behavior that matters is: **produce the same output file**.

## The engine (general, not ad-hoc)

```
synthesize(machine, x, sizeBound)  ->  smallest P such that run(P) == x
```

- **machine** — a small, uniform, pluggable instruction set (the "language").
  e.g. arithmetic + control-flow + emit; or shifts + xors + emit.
- **x** — the target output (the data to "explain").
- **search** — programs in increasing size; run each (bounded); keep the first
  that reproduces `x` exactly.

No case logic: loop, xor-shift, and Gauss are *instances* (different
`machine` + `x`), not special-cased modules.

### General guidance (uniform, not case-specific)

1. size-ordering — shortest first
2. output-prefix pruning — discard programs that stop matching `x` early
3. length pruning — `|out| > |x|` -> discard
4. bounded execution — discard non-terminating programs

### Soundness

Every accepted program is *run* and verified to output `x` exactly, so the
result is lossless and "same output" is guaranteed by construction.

## Cases (instances, not modules)

| data | generator | machine |
|---|---|---|
| `0..99` | a loop | arithmetic + control + emit |
| xor-shift stream | the PRNG + seed | shifts + xors + emit |
| `1,3,6,10,...` | `n(n+1)/2` | expressions |

## Honest limits

- **superexponential** — feasible only for small `x` / small generators.
- **non-optimal** — shortest *up to a size bound*, not the global minimum
  (`K(x)` is uncomputable).
- **no early feedback hurts** — xor-shift data looks random, so prefix-pruning
  is useless (harder than loop data, which gives early feedback).

## Open questions

- machine DSL: what is the minimal uniform instruction set?
- smarter search: SAT/SMT encoding (needs a solver), grammar-guided synthesis,
  or term-rewriting (confluence / normal form) instead of enumeration?
- SSA-style value graph to make verification/equivalence structural?

## Related work

- Kolmogorov complexity / algorithmic information theory (Solomonoff, Chaitin)
- Hutter Prize — compressed size = |decompressor| + |archive|
- program synthesis, superoptimization (STOKE), Berlekamp-Massey (minimal LFSR)
