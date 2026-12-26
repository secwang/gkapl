# gkapl performance notes

Measurements: Apple Silicon macOS, wall-clock time per process invocation,
minimum of 3 runs, including process/loader startup.  gkapl startup (loading
the K package) is about 15 ms; gk alone about 2.5 ms; GNU APL about 4 ms.
Times below include that startup, so small cases are startup-dominated.

| case | gkapl | gk (K) | GNU APL |
|---|---:|---:|---:|
| iota+sum 10M (`+/⍳10000000`) | 35.5 ms | 12.3 ms | 74.2 ms |
| add+sum 10M (`+/1+⍳10000000`) | 37.9 ms | 19.1 ms | 152.0 ms |
| mul+sum 1M (`+/A×A`) | 17.8 ms | 3.9 ms | 18.4 ms |
| scan 1M (`⍴+\⍳1000000`) | 16.9 ms | 4.1 ms | 89.5 ms |
| grade 1M reverse (`⍴⍋⌽⍳1000000`) | 18.2 ms | 5.2 ms | 268.8 ms |
| where 10M bits (`⍴⍸10000000⍴1 0`) | 37.1 ms | 22.4 ms | 96.2 ms |
| transpose 1000×1000 | 35.7 ms | 20.8 ms | 9.8 ms |
| index-of 10M (`A⍳B`) | 28.9 ms | 15.1 ms | 364.1 ms |
| each − over 10M (`⍴-¨⍳10000000`) | 33.5 ms | 282.3 ms | 661.1 ms |
| dfn each 1M (`+/ {⍵+1}¨⍳1000000`) | 132.4 ms | 86.8 ms | TIMEOUT (>25 s) |
| matmul 300×300 (`A+.×B`) | 54.4 ms | 25.6 ms | 220.3 ms |
| axis sum 1000×1000 (`⍴+/[1]`) | 24.0 ms | 7.2 ms | 14.0 ms |

Notes:

- Results agree with GNU APL where compared (gk uses 0-based iota so its raw
  sums/axis shapes differ by construction).
- Optimisations added after the first measurement pass:
  - reduce/scan fast paths for associative primitives using gk's C-level
    reduce/scan (`+/`, `*/`, `&/`, `|/`, `lcm/`, `gcd/`, `+\`, `*\`, ...),
    iterative fold fallback for arbitrary functions (avoids recursion-limit
    errors on large vectors);
  - monadic each fast paths for primitive scalar functions (`-¨x` becomes
    gk `-x`, etc.), direct verb invocation for user dfns (`fv' x`), no
    per-item wrapper;
  - compiler inlines simple arithmetic/comparison glyph applications into
    direct gk expressions inside compiled dfn bodies;
  - matrix inner product fast path via gk `mul` for `+.×`;
  - rank-2 transpose via gk `+x`, simple reshape via gk `#`, rank-2 axis
    reduce/scan/reverse/rotate avoid general transpose loops;
  - fast vector formatting (single gk `,/` join).
- gkapl is generally 1.2–2× gk on bulk primitives (wrapper/compile/startup
  overhead) and much faster than GNU APL on scan, grade, index-of, each,
  and dfn-per-element workloads; GNU APL remains faster on transpose and
  axis sum, which are dominated by its tighter C array loops vs gkapl's
  wrapper layer.
