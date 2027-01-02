# gkapl performance notes

## 2027-01-02 Round 4 compiler cleanup (Linux x86-64, unmodified gk 5.6.0)

Baseline is the 569-line K-interpreted compiler tree (`/tmp/gkapl_base`, same
host and gk binary) before the direct-emitter rewrite; alternating isolated
runs, times in ms.  `std/comp.k` went 569 -> 274 lines and 235 -> 180 static
lambdas; `gkapldb.k` went 383 -> 291 lines and 314 -> 248 static lambdas;
static top-level `{[` lambdas across `std/` + `lib/` + loaders went
1500 -> 1377, and resident function values after loading all packages went
1616 -> 1505 (gkapl 1259 -> 1213, gkapldb 313 -> 247, crypto 44 -> 43).

| compile / load | baseline | after | speedup |
|---|---:|---:|---:|
| 10 / 40 / 80 / 160-line dfn (`ct`) | 15.0 / 56.9 / 109.0 / 248.9 | 11.3 / 37.9 / 70.7 / 178.4 | 1.3–1.5× |
| runstr 160-line dfn | 243.8 | 149.7 | 1.63× |
| lex 160-line source | 37.1 | 18.7 | 1.98× |
| compile `days1` / `dsprenest` | 14.9 / 40.4 | 8.9 / 14.4 | 1.7× / 2.8× |
| `dfns.gkapl` load | 2014.1 | 848.7–923.9 | 2.2–2.4× |
| `load.k` in-process | 110.6 | 95.8–119.4 | noise |
| `gkapl` script startup wall / RSS | ~100–230 ms / ~57 MB | ~104 ms / 57,160 KB | same floor |

`gkapldb` 100k-row hot paths, in-process `\t` minimum of repeated runs, old
383-line `gkapldb.k` vs shortened current tree (ms):

| operation | old | new | speedup |
|---|---:|---:|---:|
| filter + project | 0.77 | 0.67 | 1.16× |
| group by | 6.85 | 6.79 | 1.01× |
| sort desc | 2.71 | 2.72 | 1.00× |
| left join | 1.83 | 1.55–2.15 | noise (~1×) |
| fby broadcast | 4.53 | 4.60 | 0.99× |
| asof join | 10.31 | 10.76 | 0.96× |
| multi-key left join | 9.85 | 10.02–10.8 | noise (~1×) |
| window join | 25.73 | 24.61 | 1.05× |

Retained changes: recursive-descent parser/direct single-pass gk emitter with
no node columns or multi-pass lowering; one runtime class dispatcher
(`isfn`/`isopv`/`gcls`) for class-unknown globals instead of whole variant
source generation; in-place scope-dict mutation (no per-assignment scope
copies); removed dead dynamic-variant machinery (`pedyn`/`dyncall`/`dynck`/
`dyncv`, `isopent`/`iscloset`), duplicate `gkapldb`/`crypto` helpers and dead
`sys.k` definitions; local-free continuation helpers and balanced bracket
calls kept in `gkapldb` hot paths.


## 2027-01-02 terse style and vectorization pass (Linux x86-64)

Baseline `0f0ae6f` vs the terse/vectorization pass, one 1-vCPU host,
unmodified gk 5.6.0, alternating runs.  Code style first: `std/` + `lib/` +
`load.k` + `gkapl.k` went 3846 -> 1939 lines (252756 -> 241287 bytes,
1902 -> 9 indented continuation lines, all inside loader chunks); every
`std/` and `lib/` lambda body is one horizontal line.

| compile / load | baseline ms | after ms | speedup |
|---|---:|---:|---:|
| lex `days` / `dsprenest` | 28.9 / 34.2 | 17.8 / 20.7 | 1.62× |
| compile 160-line dfn | 223.9 / 231.7 | 182.2 / 187.6 | 1.23× |
| `dfns.gkapl` load | 1834.9 / 1871.7 | 1604.1 / 1719.6 | 1.14× |
| empty startup wall | 100.5 / 105.4 | 100.9 / 102.2 | noise |
| peak in-process VmHWM | ~57.1 MB | 55.1–57.2 MB | same |

| runtime case (50k unless noted) | baseline ms | after ms | speedup |
|---|---:|---:|---:|
| `⎕base64url` | 1679.94 | 4.26 | 395× |
| `⎕urlencode` | 1744.06 | 4.97 | 351× |
| `⎕trim` | 55.42 | 6.65 | 8.34× |
| `⎕wcwidth` | 813.21 | 98.53 | 8.25× |
| `⎕width` | 834.29 | 100.05 | 8.34× |
| rank-3 transpose | 961.04 | 8.94 | 107× |
| rank-3 index | 15.20 | 7.17 | 2.12× |
| `stencil` 1 20k | 1030.69 | 867.41 | 1.19× |
| drop | 26.38 | 24.93 | 1.06× |
| `⎕ucs` decode | — | 1.63 | — |

`gkapldb` 100k rows, minimum of 4 alternating runs (ms):

| operation | baseline | after | speedup |
|---|---:|---:|---:|
| left join (10-row dim) | 2.87 | 2.59 | 1.11× |
| multi-key left join | 12.61 | 12.23 | 1.03× |
| asof join | 14.26 | 13.77 | 1.04× |
| window join | 30.74 | 27.28 | 1.13× |
| xcols | 0.08 | 0.07 | 1.24× |
| build table | 5.19 | 4.88 | 1.06× |
| filter/group/sort/fby | — | — | 0.98–1.03× (noise) |

Retained changes: one-byte-class lexer dispatch and direct token checks in
`comp.k`; vectorized `strd`/prefix-offset scatter for indexing, take/drop,
transpose and stencils; preallocated output buffers for UTF-8/base64/URL and
CSV/JSON builders; `sjoin` replaces repeated append loops.  Memory stays flat:
no cache layer or per-statement retained globals; peak VmHWM is still the gk
floor.  Hot K helpers that receive large vectors or table dicts remain
local-free (no local assignment, which makes gk deep-copy the borrowed
argument).

## 2027-01-02 hot-path pass (Linux x86-64)

Measured on one 1-vCPU Broadwell host with unmodified gk 5.6.0; baseline
commit `6b688c7` and the current tree used the same gk binary, alternating
runs, minimum of 3 per case.  Core numbers are in-process
`\t do[N; gkapl.runstr["EXPR"]]` divided by N; table numbers are from
`examples/k/gkapldb_bench.k`; HKEX numbers are 100-order workloads in the
same engine.

Hardware floor measured in raw gk on the same host: 10M i64 elements
(80 MB) take ~8.7–9.7 ms per `+/`/`|/`/`&/` pass (about 8.7 GB/s), ~27.4 ms
for `!`, and ~51 ms for `-`; i64 1000×1000 transpose takes ~72 ms and
300×300 `mul` ~44 ms.

| core expression | baseline ms | after ms | speedup |
|---|---:|---:|---:|
| `z←+/⍳10000000` | 477.65 | 56.64 | 8.43× |
| `z←+/1+⍳10000000` | 779.56 | 112.69 | 6.92× |
| `A←⍳1000000 ⋄ z←+/A×A` | 41.15 | 12.64 | 3.25× |
| `z←⍴(+\⍳1000000)` | 28.44 | 10.36 | 2.75× |
| `z←⍴(⍋(⌽⍳1000000))` | 19.99 | 16.55 | 1.21× |
| `z←⍴⍸10000000⍴1 0` | 137.75 | 61.67 | 2.23× |
| `z←⍉1000 1000⍴⍳1000000` | 105.18 | 102.49 | 1.03× |
| `z←⍴(-¨⍳10000000)` | 297.68 | 69.14 | 4.31× |
| `z←+/ {⍵+1}¨⍳1000000` | 19.00 | 11.40 | 1.67× |
| `A←300 300⍴⍳90000 ⋄ B←300 300⍴⌽⍳90000 ⋄ z←A+.×B` | 63.99 | 62.81 | 1.02× |
| `z←⍴(+/[1]1000 1000⍴⍳1000000)` | 21.92 | 10.73 | 2.04× |
| `z←+/1000 1000⍴⍳1000000` | 15.30 | 7.71 | 1.99× |

Transpose and matrix multiply are now at the raw gk `+`/`mul` floor;
`+/⍳10000000` is at the measured iota + min/max/sum scan floor.  The
`gkapldb_bench.k` 100k-row results (ms):

| operation | baseline | after | speedup |
|---|---:|---:|---:|
| filter + project | 5.40 | 1.08 | 5.0× |
| group by (sum, avg, count) | 48.02 | 7.95 | 6.0× |
| sort desc | 5.33 | 3.41 | 1.56× |
| left join (10-row dim) | 10.53 | 2.61 | 4.0× |
| fby broadcast | 22.00 | 4.77 | 4.6× |
| asof join 100k×1k | 15.73 | 13.16 | 1.2× |
| multi-key left join | 53.33 | 11.61 | 4.6× |
| window join 100k×10k | 122.19 | 28.56 | 4.3× |
| xcols | 0.09 | 0.08 | 1.1× |

HKEX 100-order benchmark (including its fixed engine load outside the timed
run): inserts 707→251 ms (2.8×), matches 1310→590 ms (2.2×).  The first
timed table build varies 3.70→4.86 ms due to cold first large allocation in
the larger loaded runtime; a second identical build is ~3.1 ms in both trees.
Startup remained within noise (empty `gkapl` wall minimum 97.9 ms in both;
in-process `load.k` minimum 85.8→83.5 ms).  See `docs/DESIGN.md` for the root
causes and retained code changes.

Re-measured 2026-12-31: Apple Silicon macOS, minimum of 5 runs per case.
"wall" is per-process wall-clock time including startup; "in-process" is
`\t .k.gkapl.runstr["EXPR"]` after loading `load.k` in one gk process.
Earlier Apple Silicon core startup (default `std/` modules, no optional
`lib/` packages) was about 64 ms including gk itself (`1+1` script wall time;
before the in-place registry construction change it measured about 160–200 ms
in that environment); current Linux reference-host startup is recorded in the
Round 4 section above.  gk alone is about 2.5 ms and GNU APL about 4 ms.  The numbers
below use explicit parentheses where leading trains would change parsing
(`z←⍴(⍋(⌽⍳1000000))` and `z←⍴(+\⍳1000000)`); `A⍳B` uses a 10M reversed
permutation against `⍳10000000`.

| case | exact expression | wall (ms) | in-process (ms) |
|---|---|---:|---:|
| iota+sum 10M | `z←+/⍳10000000` | 106.0 | 30.7 |
| add+sum 10M | `z←+/1+⍳10000000` | 125.7 | 53.1 |
| mul+sum 1M | `A←⍳1000000 ⋄ z←+/A×A` | 71.4 | 8.9 |
| scan 1M | `z←⍴(+\⍳1000000)` | 69.8 | 1.0 |
| grade 1M reverse | `z←⍴(⍋(⌽⍳1000000))` | 69.6 | 4.4 |
| where 10M bits | `z←⍴⍸10000000⍴1 0` | 90.1 | 20.7 |
| transpose 1000×1000 | `z←⍉1000 1000⍴⍳1000000` | 83.2 | 15.1 |
| index-of 10M | `A←⌽⍳10000000 ⋄ B←⍳10000000 ⋄ z←A⍳B` | 459.5 | 357.7 |
| each − over 10M | `z←⍴(-¨⍳10000000)` | 88.3 | 16.4 |
| dfn each 1M | `z←+/ {⍵+1}¨⍳1000000` | 71.0 | 5.3 |
| matmul 300×300 | `A←300 300⍴⍳90000 ⋄ B←300 300⍴⌽⍳90000 ⋄ z←A+.×B` | 86.3 | 17.9 |
| axis sum 1000×1000 | `z←⍴(+/[1]1000 1000⍴⍳1000000)` | 71.6 | 4.5 |

Notes:

- Compared with the pre-change same-machine in-process measurements, the
  retained wins are matrix row reduce (`+/[1]` 9.8 ms → 4.5 ms via
  registry-generated gk row handlers) and startup (in-place registry dict
  construction); most other cases are unchanged within run noise.
- Index-of is bound by gk's `?/` (about 320–350 ms for this 10M lookup
  workload in gk itself) and transpose by gk `+` on i64 matrices; gkapl's
  wrapper overhead is small for both, so no extra runtime machinery is kept.
- Historical measurements (2026-12-27, prior gk/gkapl code, wall-clock
  including startup) were: iota+sum 35.5 ms, add+sum 37.9 ms, mul+sum
  17.8 ms, scan 16.9 ms, grade 18.2 ms, where 37.1 ms, transpose 35.7 ms,
  index-of 28.9 ms, each 33.5 ms, dfn each 132.4 ms, matmul 54.4 ms, axis
  sum 24.0 ms (gk 12.3–282.3 ms, GNU APL 9.8 ms–timeout on the same cases).
  Wall-clock values above are dominated by loader startup (earlier Apple
  Silicon ~64 ms; current Linux reference startup is recorded in the Round 4
  section above); compare the in-process column for primitive throughput.
- Results agree with GNU APL where compared, with gkapl/gk always using
  index origin 0 (gkapl does not support `⎕IO`; do not write `⎕IO←0`), so
  raw sums/axis shapes differ from 1-based GNU APL by construction.
- Retained optimisations include gk C-level reduce/scan and primitive wrappers,
  compiler lowering of simple arithmetic, direct primitive forms and scalar
  dfn each, gk `mul` for `+.×`, rank-2 transpose via gk `+x`, mixed radix
  display `5:`, native schema CSV, gk set/member/interval/decode wrappers,
  and gk row-reduce handlers for rank-2 numeric `+ × ⌈ ⌊`.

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
- Reproduce: `./bin/gk -q examples/k/hkex_matching_bench.k` from the
  repository root.
