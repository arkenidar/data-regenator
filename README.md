# data-regenator

> Recover the program that generated the data — algorithmic (Kolmogorov)
> compression via program synthesis.

## The idea

A file isn't just bytes — it's the *output* of some process. Recover the
(short) program that generated it, and you can compress the file by keeping the
generator instead of the output:

```
data  -->  find the generator program  -->  compressed form = the program
```

- `0, 1, 2, ..., 99`  ->  the generator is a loop (not 100 emissions)
- an xor-shift stream  ->  the generator is a ~50-byte PRNG + seed (not gigabytes)
- `1, 3, 6, 10, ...`  ->  the generator is `n*(n+1)/2` (not a table)

This is **Kolmogorov complexity** `K(x)` — the shortest program that outputs
`x` — made concrete (as an *approximation*: `K` is uncomputable).

## Shannon vs Kolmogorov

| | Exploits | Compresses |
|---|---|---|
| **Shannon** (gzip, RLE, Huffman, Re-Pair) | statistical redundancy (frequencies) | ordinary data |
| **Kolmogorov** (this project) | algorithmic structure (generators) | structured data |

xor-shift output is the sharpest case: **statistically random** (gzip finds
nothing) yet **algorithmically tiny** (a ~50-byte generator reproduces it).

## The approach: general, not ad-hoc

One synthesis engine, no per-case recognizers:

```
synthesize(machine, x, sizeBound)  ->  smallest P such that run(P) == x
```

`machine` is a pluggable, uniform language; loop, xor-shift, and Gauss are
*instances* (different `machine` + `x`), not modules. See
[DESIGN.md](DESIGN.md).

## Status

Research-exploration — WIP. General and sound (same output, lossless), but
non-optimal and feasible only on small inputs (synthesis is superexponential).

## Related

- [lua-cpu](https://github.com/arkenidar/lua-cpu) — a four-layer computer model
- [unicomp](https://github.com/arkenidar/unicomp) — uniform computation + compression (FlipJump)

## License

MIT — see [LICENSE](LICENSE).
