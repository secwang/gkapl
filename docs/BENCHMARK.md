# gkapl performance notes

> Historical measurements: these numbers were recorded before later changes
> and have not been re-measured.  Re-run the commands in this document for
> current figures.

Measurements: Apple Silicon macOS, wall-clock time per process invocation,
minimum of 3 runs, including process/loader startup.  Default core startup
(language core only; optional `lib/` modules are not loaded) is about
15-20 ms; `⎕loadlib 'all'` adds the lib load cost; gk alone about 2.5 ms;
GNU APL about 4 ms.  Times below include startup, so small cases are
startup-dominated.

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

- Results agree with GNU APL where compared, with gkapl/gk always using
  index origin 0 (gkapl does not support `⎕IO`; do not write `⎕IO←0`), so
  raw sums/axis shapes differ from 1-based GNU APL by construction.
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

## gkapldb vs DuckDB

Workload: same 100k- and 1M-row synthetic table (`sym`, `grp`, `qty`, `px`,
`tm`), in-memory, single-threaded (`SET threads=1` for DuckDB).  gkapldb
timings come from gk `\t` in `examples/k/gkapldb_bench.k`; DuckDB timings come from
`examples/data/duckdb_bench.sql` (CTAS result materialization, `.timer on`).  Reproduce
the 100k comparison with `./examples/k/bench_compare.sh` (requires `duckdb` on PATH).
The 1M DuckDB 8-thread column is included for context; gkapldb is single
threaded.

| operation (100k rows) | gkapldb | DuckDB 1 thread |
|---|---:|---:|
| filter + projection | 1.6–2.0 ms | 1 ms |
| group by (sum/avg/count) | 6–10 ms | 2 ms |
| sort desc | 1.0–1.3 ms | 6 ms |
| left join (10-row dim) | 3.0–3.2 ms | 4 ms |
| `fby` / window partition sum | 3.7 ms | 4 ms |
| asof join (x1k quotes) | 3.3 ms | 15 ms |
| multi-key left join (1k unique dim) | 23–25 ms | 27–29 ms |
| window join `wj` (range join + group in DuckDB) | 27–29 ms | 22–25 ms |

| operation (1M rows) | gkapldb | DuckDB 1 thread | DuckDB 8 threads |
|---|---:|---:|---:|
| filter + projection | 34 ms | 12 ms | 11 ms |
| group by (sum/avg/count) | 163 ms | 9 ms | 4 ms |
| sort desc | 19.5 ms | 56 ms | 22 ms |
| left join (10-row dim) | 40.5 ms | 35 ms | 11 ms |
| `fby` / window partition sum | 64 ms | 33 ms | 12 ms |
| asof join (x1k quotes) | 37.4 ms | 179 ms | 71 ms |
| window join `wj` (range join + group in DuckDB) | 385 ms | 180 ms | 79 ms |

Notes:

- At 100k rows gkapldb is competitive on sort, asof join and keyed joins;
  DuckDB is faster on filtering and especially group-by.
- At 1M rows DuckDB's C++ vectorized/multi-threaded engine pulls ahead on
  aggregation, filtering and window joins; gkapldb remains faster on sort
  and asof join at this size.
- `wj` is a native operator in gkapldb; DuckDB has no window-join operator,
  so the comparison uses an equivalent range join + GROUP BY.

## HKEX matching engine

The HKEX-style matching engine in `examples/gkapl/hkex_matching.gkapl` (ported to
APL/gkapldb) is benchmarked with `examples/k/hkex_matching_bench.k` on the same
Apple Silicon machine, single-threaded, in-process timing via gk `\t`
(minimum of 3 runs per row).  Timing covers the whole per-run workload
including `InitBooks` and book seeding (about 1 ms), and excludes gkapl and
engine load time.

Workloads (one huge resting ask at 100 is seeded at the start of each run;
the bid book starts empty):

- **inserts**: limit bids at 99 below the best ask (`BidCond1` → `AddBid`);
  the bid book grows to N orders.
- **matches**: crossing bids at 100 for 20 qty (`BidCond2` →
  `MatchBidAtAsk` → `AddTradeRow` + `ReduceBook`); every order produces a
  trade and reduces the resting ask qty, so the trade book grows to N rows.
  Because each bid fills completely, the bid book stays empty and later
  orders also exercise the empty-counterparty `NominalPrice` path.

| orders | inserts total | inserts orders/s | inserts ms/order | matches total | matches orders/s | matches ms/order |
|---:|---:|---:|---:|---:|---:|---:|
| 100 | 127.7 ms | 783 | 1.28 | 254.3 ms | 393 | 2.54 |
| 400 | 513.1 ms | 780 | 1.28 | 1017.6 ms | 393 | 2.54 |
| 800 | 1053.0 ms | 760 | 1.32 | 2071.4 ms | 386 | 2.59 |
| 1600 | 2210.6 ms | 724 | 1.38 | 4295.5 ms | 372 | 2.69 |

Insert throughput is roughly 720–780 orders/s and match throughput roughly
370–395 matches/s.  Per-order latency stays nearly flat over 100 → 1600
orders.  Matching costs about 2.0× an insert because it creates a trade
row, updates the trade book, and updates the resting order qty.

Compared with the initial APL port (same workloads and hardware), the
gkapl/gkapldb fast-path work gives a **2.3–2.7× speedup**:

| orders | initial inserts | now inserts | speedup | initial matches | now matches | speedup |
|---:|---:|---:|---:|---:|---:|---:|
| 100 | 293.2 ms | 127.7 ms | 2.30× | 689.4 ms | 254.3 ms | 2.71× |
| 400 | 1223.9 ms | 513.1 ms | 2.39× | 2789.5 ms | 1017.6 ms | 2.74× |
| 800 | 2616.2 ms | 1053.0 ms | 2.48× | 5597.4 ms | 2071.4 ms | 2.70× |
| 1600 | 5492.2 ms | 2210.6 ms | 2.48× | 11500.2 ms | 4295.5 ms | 2.68× |

The matching engine stays written in APL; these numbers include the gkapl
and gkapldb performance fixes made alongside the benchmark:

- lexical dfn locals and direct local-function recursion in compiled APL
- fast scalar/dict indexing and direct comparison codegen
- cached encoded names, fast plain-column selection, single-row insert /
  scalar update / sorted-sort fast paths in gkapldb
- direct gk bindings for the hot gkapldb wrappers

Remaining gap to raw K:

- APL compiled code still goes through the gkapl runtime for user-function
  calls (`ap1`/`ap2`), guards (`gcond`), and generic indexing (`ix`), plus
  temporary APL values for rows/specs; raw K calls native verbs directly.
  A trivial APL recursion measured about 1.6 µs/call versus about 0.2 µs
  for local K recursion.  A direct K `get` is about 3 µs versus roughly
  14 µs when called from APL; `xasc` is about 8 µs versus roughly 30 µs
  through the APL wrapper; `firstrow` is about 9 µs versus roughly 30 µs.
- The remaining gap is mostly this per-call runtime/wrapper cost plus the
  repeated table scans/projections/sorts and column-vector appends in
  gkapldb; the engine intentionally stays in APL.  Roughly another 2–4×
  is available by going to direct K paths for the same gkapldb operations,
  and closing the gap to C/Rust-style matching needs incremental mutable
  order books rather than full-table queries.

Notes:

- In the current engine `TopRow` still scans/sorts the book through
  gkapldb and write operations still append to column vectors, so each
  order is O(book size).  The benchmark is dominated by the per-order APL
  calls and gkapldb table/select machinery rather than the growth term at
  these sizes.
- The benchmark loops are chunked (20 orders per chunk) to stay below gk's
  recursion limit.
- Reproduce: `../gk/gk -q examples/k/hkex_matching_bench.k` from the
  repository root.
