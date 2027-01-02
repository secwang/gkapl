# gkapl benchmark

One snapshot of this tree on the host below. Every number here is measured
on this machine with the unmodified `bin/gk` 5.6.0 runtime.

## Method

Host: `Linux 6.12.122+deb13-amd64 x86_64`, 1 vCPU (Intel Core Processor
(Broadwell, no TSX, IBRS)), 961 MB RAM, 2.4 GB swap. Single-threaded; gkapl
1.0.0 on gk 5.6.0 (`\v` prints `gk-v5.6.0`).

| metric | definition |
|---|---|
| in-process ms | gk `\t` time of one `gkapl.runstr[EXPR]` call after `\l load.k`; minimum of 5 samples per process over 3-4 processes |
| wall ms | whole `./bin/gkapl <script>` process including startup; minimum of 3 runs (9 for the core table) |
| peak memory | `VmHWM` from `/proc/self/status` read inside the process, not `ru_maxrss` (which includes the parent's pages) |

Run commands from the repository root. Harnesses:

```sh
# in-process \t (ms): repeat the \t line 5x per case, take the minimum
printf '\\l load.k\n\\t r:.k.gkapl.runstr["z←+/⍳10000000"]\n' >/tmp/t.k
./bin/gk -q /tmp/t.k

# wall (ms): whole process, min of 3
printf 'z←+/⍳10000000\n' >/tmp/t.gkapl
python3 -c 'import subprocess as s,time;t=[]
for _ in range(3):
 a=time.perf_counter();s.run(["./bin/gkapl","/tmp/t.gkapl"],stdin=s.DEVNULL,stdout=s.DEVNULL);t.append((time.perf_counter()-a)*1e3)
print(min(t))'

# peak VmHWM (KB), in-process
printf '\\l load.k\npr:{[s] "" 0: s,"\\n"}\ni:0;s:0:"/proc/self/status";while[i<#s;l:s@i;if[(6#l)~"VmHWM:";pr[l]];i+:1]\n' >/tmp/m.k
./bin/gk -q /tmp/m.k
```

The 1-vCPU VM is noisy: repeated passes differ by up to ~1.6x on the
10M-element cases, so each column is a minimum and roughly ±30% is noise.

## Startup, load and compile

Empty `gkapl` startup is `./bin/gkapl </dev/null`; its peak is the `VmHWM` of
the idle REPL process. `\l load.k` is timed in fresh gk processes;
`loadlib["dfns"]` loads the optional dfns library on top of it.

| case | in-process ms | wall ms | peak VmHWM KB |
|---|---:|---:|---:|
| empty `bin/gkapl` | - | 97 | 55,132-57,228 |
| `\l load.k` | 75.5 | 91.0 | 55,008-57,144 |
| `.k.gkapl.loadlib["dfns"]` | 886 | 1000 | 64,108-67,896 |

Compiler phases (min of 5, ms). Generated dfn sources are
`F←{x0←⍵+0 ⋄ x1←⍵+1 ⋄ … ⋄ x159←⍵+159 ⋄ x0}` (N assignments plus trailing
`x0`); `days1` and `dsprenest` are `lib/dfns/dfns.gkapl:21-40` and
`lib/dfns/dfns.gkapl:607-649`.

| source | lex ms | compile ms |
|---|---:|---:|
| generated dfn, 10 lines | 1.2 | 9.5 |
| generated dfn, 40 lines | 5.0 | 33.9 |
| generated dfn, 80 lines | 10.6 | 71.3 |
| generated dfn, 160 lines | 21.3 | 152.5 |
| `days1` | 3.2 | 6.6 |
| `dsprenest` | 4.9 | 9.8 |

Recipe: `lex` is `.k.gkapl.lex[src]` on the whole `Name←{…}` source;
`compile` is `.k.gkapl.ct[((.k.gkapl.splitby[tokens;`diamond])@0;.())]`, the
`⋄` split itself taking ≤2.3 ms at 160 lines. The 160-line compile includes
the eagerly compiled monadic dfn body.

```sh
python3 - <<'PY' >/tmp/c.k
n=160
print(r'\l load.k')
print('src:"F←{'+" ⋄ ".join("x%d←⍵+%d"%(i,i) for i in range(n))+' ⋄ x0}"')
print(r'\t t:.k.gkapl.lex[src]')
print(r'\t st:.k.gkapl.splitby[t;`diamond]')
print(r'\t s:.k.gkapl.ct[((st@0);.())]')
PY
./bin/gk -q /tmp/c.k
# days1 / dsprenest: replace the src line with the extracted definition
{ echo '\l load.k'; printf 'src:"'; sed -n '21,40p' lib/dfns/dfns.gkapl | tr -d '\n'; printf '"\n'
  printf '\\t t:.k.gkapl.lex[src]\n\\t st:.k.gkapl.splitby[t;`diamond]\n\\t s:.k.gkapl.ct[((st@0);.())]\n'; } >/tmp/c.k
./bin/gk -q /tmp/c.k
```

## Core runtime primitives

In-process is `\t r:.k.gkapl.runstr["EXPR"]`, minimum of 20 samples (4
processes x 5); wall is `./bin/gkapl` on a script holding `EXPR`, minimum of
9 runs. Both include gkapl's lex/compile of the single expression.

| case | expression | in-process ms | wall ms |
|---|---|---:|---:|
| iota+sum 10M | `z←+/⍳10000000` | 55.5 | 209 |
| add+sum 10M | `z←+/1+⍳10000000` | 116.8 | 273 |
| mul+sum 1M | `A←⍳1000000 ⋄ z←+/A×A` | 9.8 | 125 |
| scan 1M | `z←⍴(+\⍳1000000)` | 2.7 | 120 |
| grade 1M | `z←⍴(⍋(⌽⍳1000000))` | 14.9 | 132 |
| where 10M bits | `z←⍴⍸10000000⍴1 0` | 59.3 | 225 |
| transpose 1000x1000 | `z←⍉1000 1000⍴⍳1000000` | 57.6 | 218 |
| index-of 10M | `A←⌽⍳10000000 ⋄ B←⍳10000000 ⋄ z←A⍳B` | 5430 | 6000 |
| each − over 10M | `z←⍴(-¨⍳10000000)` | 118.9 | 228 |
| dfn each 1M | `z←+/ {⍵+1}¨⍳1000000` | 10.2 | 135 |
| matmul 300x300 | `A←300 300⍴⍳90000 ⋄ B←300 300⍴⌽⍳90000 ⋄ z←A+.×B` | 61.5 | 178 |
| axis sum 1000x1000 | `z←⍴(+/[1]1000 1000⍴⍳1000000)` | 10.2 | 143 |

Index-of is bound by gk `?/`: the same lookup in raw gk
(`A:|1+!10000000; B:1+!10000000; \t C:A?/B`) is 2.50-2.82 s at 664 MB VmHWM.
The gkapl run reaches 760 MB VmHWM and swaps ~250 MB on this 1 GB host, so it
spans 5.43-13.6 s; the table gives its minimum.

## gkapldb, 100k rows

`./bin/gk -q examples/k/gkapldb_bench.k`, minimum of 3 runs, gk `\t` ms:

| operation | ms |
|---|---:|
| build table | 5.02 |
| filter + project (`sel`) | 1.21 |
| group by sym (sum, avg, count) | 7.00 |
| sort desc (`xdesc`) | 3.41 |
| left join, 10-row dimension | 3.43 |
| fby broadcast (sum qty by sym) | 4.96 |
| asof join, 100k x 1k | 13.62 |
| multi-key left join, 100k x 1k | 11.57 |
| window join `wj`, 100k x 10k | 29.20 |
| row slice (`xcols`) | 0.07 |

## HKEX matching engine

`./bin/gk -q examples/k/hkex_matching_bench.k`. Each run resets the books and
seeds one huge resting ask at 100; the bid book starts empty. **inserts** add
limit bids at 99 below the best ask (`BidCond1` → `AddBid`); **matches** send
crossing bids at 100 for 20 qty (`BidCond2` → `MatchBidAtAsk` →
`AddTradeRow` + `ReduceBook`), so every order trades and the bid book stays
empty. Timing covers the whole per-run workload including `InitBooks` and
seeding; gkapl and engine load are excluded. The script prints 3 timed runs
per row; the table takes their minimum.

| orders | inserts ms | inserts orders/s | inserts ms/order | matches ms | matches orders/s | matches ms/order |
|---:|---:|---:|---:|---:|---:|---:|
| 100 | 214.6 | 466 | 2.15 | 472.3 | 212 | 4.72 |
| 400 | 885.3 | 452 | 2.21 | 2047.2 | 195 | 5.12 |
| 800 | 1924.7 | 416 | 2.41 | 4141.2 | 193 | 5.18 |
| 1600 | 3834.9 | 417 | 2.40 | 8410.2 | 190 | 5.26 |

Per-order cost stays flat over 100 → 1600 orders; a match costs about 2.2x an
insert because it writes a trade row, updates the trade book and reduces the
resting qty. `TopRow` still scans and sorts the book through gkapldb, so each
order is O(book size).

## DuckDB comparison

Workload: the same 100k-row synthetic table (`sym`, `grp`, `qty`, `px`, `tm`),
in memory. gkapldb numbers are the `gk \t` minima above;
`./examples/k/gkapldb_bench.k` runs the same eight queries. DuckDB numbers
are `examples/data/duckdb_bench.sql` (DuckDB v2.0.1 CLI, glibc amd64,
`SET threads=1`, CTAS result materialization, `.timer on` real time, printed
with 1 ms resolution), minimum of 5 runs:

| operation (100k rows) | gkapldb ms | DuckDB 1 thread ms |
|---|---:|---:|
| filter_project | 1.21 | 6.0 |
| group_by | 7.00 | 11.0 |
| sort | 3.41 | 24.0 |
| left_join | 3.43 | 17.0 |
| fby | 4.96 | 17.0 |
| asof_join | 13.62 | 60.0 |
| multikey_lj | 11.57 | 98.0 |
| wj | 29.20 | 72.0 |

Reproduce: with `duckdb` on `PATH`, `./examples/k/bench_compare.sh` runs both
sides single-threaded and prints one row per operation. `wj` is a native
gkapldb operator; DuckDB has no window-join operator, so the SQL side is an
equivalent range join plus `GROUP BY`.

## Notes

- Startup wall varies 97-118 ms run to run; empty `gk` alone is 5-9 ms
  (`./bin/gk -q /dev/null`), so the rest is loading `load.k` and gkapl's
  REPL setup.
- `dfns.gkapl` is the dominant load cost (886 ms, +10 MB VmHWM) and is loaded
  only on demand.
- Index-of memory: 10M-element `⌽⍳` and `⍳` plus gk's `?/` hash table exceed
  this host's RAM; the 5.43-13.6 s span is swap, not variance in gkapl.
