# gkapl performance notes

Re-measured 2026-12-31: Apple Silicon macOS, minimum of 5 runs per case.
"wall" is per-process wall-clock time including startup; "in-process" is
`\t .k.gkapl.runstr["EXPR"]` after loading `load.k` in one gk process.
Current core startup (default `std/` modules, no optional `lib/` packages) is
about 64 ms including gk itself (`1+1` script wall time; before the in-place
registry construction change it measured about 160–200 ms in this
environment).  gk alone is about 2.5 ms and GNU APL about 4 ms.  The numbers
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
  Current wall-clock values above are dominated by the ~64 ms loader
  startup; compare the in-process column for primitive throughput.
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
