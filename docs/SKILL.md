---
name: gkapl
description: Run, write, or test APL with gkapl — a GNU APL-compatible APL symbol layer implemented in K on gk. Use when the user mentions APL, GNU APL, Dyalog dfns, tacit trains, array programming in APL, gkapl, or asks to evaluate APL expressions/scripts with this project.
---

# gkapl — agent skill

gkapl is a lightweight APL implementation built on **gk (K)**.  It is an
independent MIT-licensed project; the implementation, loader, REPL and tests
are pure K, with only tiny `/bin/sh` launchers to locate `gk`.

Use this skill whenever you need to execute APL code, translate APL examples,
write tests for the language, or use APL's array notation for computation.

## 1. Where things are

- CLI: `gkapl` (if installed on `PATH`), or `./bin/gkapl` inside the repo.
- Direct K entry: `gk -q gkapl.k -- script.gkapl` with `GKPATH` pointing at
  the project's parent directory.
- Language reference: `docs/SPEC.md`.
- Settings / precision / gk basics: `docs/SETTINGS.md`.
- Benchmarks: `docs/BENCHMARK.md`.
- Tests: `./t/run_tests` (loads `t/cases.k`, `t/cases_tacit.k`,
  `t/cases_gkapldb.k` and `t/cases_new.k`, plus `examples/sql_cases.k`; 330 cases).
  Extra integration suites:
  `./examples/run_web_tests.sh` (httpbin.org + echo.websocket.org) and
  `./examples/run_hkex_tests.sh` (HKEX matching engine).  See `docs/GK.md` for gk
  runtime quirks.
- Requires `gk`; locate via `../gk/gk`, `gk` on `PATH`, or `GK=/path/to/gk`.

## 2. Agent invocation contract

Prefer non-interactive modes; they print clean output without prompts when
stdin is piped or a file argument is given.

```sh
# one expression per line, evaluated with shared session state
printf 'x←⍳5\n+/x\n' | gkapl

# run an APL script file
gkapl script.gkapl

# inside the repo without installing
printf '2 3⍴⍳6\n' | ./bin/gkapl
./t/run_tests
```

Important details for agents:

- **Errors are printed as APL error names** (`DOMAIN ERROR`, `RANK ERROR`,
  `LENGTH ERROR`, `INDEX ERROR`, `VALUE ERROR`, `SYNTAX ERROR`,
  `VALENCE ERROR`, `NYI`, `COMPLEX`, `LIMIT ERROR`, `WS FULL`).  The process
  exit code is currently 0 even when an error is printed, so check the output
  text for error names rather than relying on `$?`.
- **Assignments are quiet** (no display); expressions display their result.
  Keep outputs small when scripting (`⍴expr` to get a shape, `+/expr` to
  reduce to a scalar, `⊃` to take first) instead of printing huge vectors.
- **Newlines and `⋄` separate statements**; each line/file is one session;
  global APL variables persist across lines and dfn calls within it.
- **REPL mode toggle:** in an interactive/pipe session a line containing just
  `\` switches to **K (gk) mode** (prompt `k) `); another `\` returns to APL.
  In K mode the line is evaluated as K in the same gk process (output via
  `5:`), and simple leading assignments (`a:...`) are made global.  Use this
  when you need a gk builtin or missing feature, or to inspect `gkapl.V...`
  APL globals from K.
- **No line editing**; blank lines are ignored; EOF/Ctrl-D or `)OFF`/`\\`
  exits.
- **Display precision and gk settings:** in either mode, lines starting
  with `\p`, `\zc`, or `\j` are passed to gk.  `\p n` sets numeric print
  precision (default 7, range 0..17; `\p` prints the current value; `\p 4`
  makes `○1` print `3.142`, `\p 17` round-trips f64).  `⎕PP` is currently
  only a placeholder variable, so use `\p`, not `⎕PP`, for output
  precision.  `\zc n` zero-clamps near-zero floats; `\j n` sets gk JSON
  (`jk`) indentation.  Environment: `GK` picks the gk binary, `GKPATH` must
  point at the parent of this project for package loading, and the loader
  sets `GKAPL_QUIET` for piped stdin; `bin/gkapl` sets these
  automatically.  Full details in `docs/SETTINGS.md`.
- **Trains only in isolated function contexts**: assignment RHS or a fully
  parenthesised function sequence.  `f g h x` without parentheses is ordinary
  right-to-left application, not a fork; write `(f g h) x`.
- **Numeric array operands to `⍤` can be ambiguous** (`f⍤0 1 2` lexes the
  digits as one rank vector).  Prefer variables or parentheses:
  `r←0 ⋄ f⍤r y`, or `(f⍤0) (1 2 3)`.
- **System exposure (`sys.k`):** lowercase quad system functions wrap gk
  facilities; quad names are resolved case-insensitively:
  `⎕fr`/`path ⎕fw`/`path ⎕fa`/`⎕fl`/`path ⎕fwl`/`⎕fdel`/`⎕fren`/`⎕0`
  (files), `⎕sh`/`⎕curl`/`⎕http`/`⎕ws`/`⎕sleep`,
  `⎕json`/`⎕csv` (text or line list), `⎕timer`/`⎕timeroff`, `⎕ipc`, `⎕keccak`/`⎕md5`/`⎕sha1`/`⎕sha2`,
  `⎕enc`/`⎕dec`, and `⎕sign` (pure-K Hyperliquid EIP-712/secp256k1 signing). All gk
  reserved builtins are also exposed as `⎕<name>` via `builtins.k`, with raw
  colon verbs `⎕0`..`⎕8` and `⎕gk` for arbitrary gk expressions.
  `⎕service ⍬` returns a script to gk's REPL poll loop so timer and IPC
  server callbacks fire; keep stdin open for service scripts.  Client calls
  look like `h←'c' ⎕ipc ('127.0.0.1' 5612)` then
  `r←'a' ⎕ipc h 'select * from s'`; gk IPC serializes K values, so table
  dictionaries cross directly.  See `examples/ipcdb_server.gkapl`,
  `examples/ipcdb_client.gkapl` and `docs/SPEC.md` §9.1.
- **Utilities (`utils.gkapl`):** auto-loaded J-style `assert`
  (`assert cond`, `'msg' assert cond`, fails if any element is 0).
- **Database core (`gkapldb.k`, `gkapldb.gkapl`):** tables are gk
  dictionaries of column vectors; code lives in namespace `.k.gkapldb` with
  auto-loaded `snake_case` APL wrappers `gdb_*`: `gdb_get`/`gdb_set`/
  `gdb_rm`/`gdb_tabs`, functional queries `gdb_sel`/`gdb_exec` (expressions
  are dfns over the table, indexed with `⍵['col']`), `gdb_upd`/`gdb_dlt`/
  `gdb_ins`, joins `gdb_lj`/`gdb_ij`/`gdb_rj`/`gdb_aj`, `gdb_xasc`/
  `gdb_xdesc`/`gdb_xcols`, `gdb_meta`, `gdb_fby`, window join `gdb_wj`/`wj`,
  predicate operator `gdb_where`, and `gdb_save`/`gdb_load`/`gdb_part`.
  `d['col']` dict indexing works in APL dfns.  Multi-key joins are
  vectorized (composite keys + sorted binary search), `aj`/`wj` use grouped
  binary search/sparse tables, and pure projections/full slices share
  columns.
- **Time types (`gkapldb.gkapl`):** q-style i64 epoch values: `date` (days
  since 2000-01-01), `time` (ms since midnight), `timestamp` (ns since
  2000-01-01 UTC), with `gdb_date`/`gdb_dfmt`/`gdb_dparts`, `gdb_time`/
  `gdb_tfmt`/`gdb_tparts`, `gdb_ts`/`gdb_tsfmt`/`gdb_tsparts`, `gdb_mkts`,
  `gdb_tsfrom`, `gdb_addmonths`; native compare/arithmetic/sort/group work
  because they are i64 (numeric conversion/parts/range helpers vectorized).
  Typed table columns are created with
  `.k.gkapldb.mkty[names;types;values]` (`i f s d t p`), stored under the
  hidden `zzmeta` slot, reported by `gdb_meta`, and preserved through
  sel/upd/ins/joins/xcols/save/load/partition; typed upd/ins convert ISO
  strings to epoch values at ingestion, so query paths stay on i64.
- **SQL infrastructure (`sql.k`, auto-loaded):** exposes `⎕sql`,
  `⎕sqlsave`, `⎕sqlload`, `⎕sqlpart`, `⎕sqltabs`.  Supports
  create/drop/insert/update/delete/select, where/group by/having/order
  by/limit/distinct, comma/inner/left/right joins, aggregates,
  in/between/like.  `examples/` contains only `.gkapl` demos:
  `examples/sql.gkapl`, `examples/sql_queries.gkapl`,
  `examples/gkapldb.gkapl`, `examples/web.gkapl` (HTTP/HTTPS/WS via
  httpbin.org/echo.websocket.org), `examples/hkex_matching.gkapl` (HKEX
  matching engine ported in APL style over gkapldb, with `examples/dummydata.csv`).  q-style core query demo:
  `GKPATH=.. ../gk/gk -q t/gkapldb_queries.k`; benchmark:
  `GKPATH=.. ../gk/gk -q t/gkapldb_bench.k`, or `./t/bench_compare.sh`
  for gkapldb vs DuckDB (`t/duckdb_bench.sql`).  See `docs/SPEC.md` §9.2
  and `docs/BENCHMARK.md`.
- **No complex, bignum or rational arithmetic**; i64/f64 only.  `⊂`/`⊃` and
  nested arrays are approximations of gk lists; box drawing is not
  implemented.  Index origin is fixed at 0 (`⎕IO` is a read-only alias;
  configurable `⎕IO` is not planned).  `⎕←`, `⎕`/`⍎`, `⎕TS`, `⎕AI`,
  `⎕FRDCI` and the lowercase `sys.k`/`gkapldb.gkapl`/SQL-example exposures
  are implemented; most classic `⎕` system functions are not.  Classic
  dfns utilities (`birthday`, `days`, `date`, `easter`, `timestamp`, `cal`,
  `compidn`, `cmpx`, `display`, `displays`, `displayr`) are auto-loaded from
  `dfns.gkapl`.  See `docs/SPEC.md`
  §12 for the full list.

## 3. Language quick card

```apl
⍝ comment                    ⋄ / newline = statement separator
x←1 2 3                      ⍝ assignment (quiet)
x[0]  x[0 2]  x[2]←99        ⍝ indexing, indexed assignment (index origin 0)
2 3⍴⍳6                       ⍝ shape 2 3, values 0..5 row-major
+/⍳5   +\⍳5   +⌿m   +/[1]m   ⍝ reduce/scan/axis (0-based axes)
-¨1 2 3                      ⍝ each of primitive (fast path = whole-array -)
{⍵+1}¨1 2 3                  ⍝ dfn each
{⍺+⍵} 2 3                   ⍝ dfn (monadic call with ⍺ → VALUE ERROR)
2 {⍺+⍵} 3                    ⍝ dyadic dfn
{⍵≤1:1 ⋄ ⍵×∇⍵-1} 6           ⍝ guards + self recursion: 720
{⍵≤1:⍵ ⋄ (∇⍵-1)+∇⍵-2} 10     ⍝ Fibonacci: 55
+{⍺⍺/⍵}1 2 3                 ⍝ dfn operator (reduce): 6
mean←+/÷≢                    ⍝ tacit 3-train fork (atop/fork)
mean 1 2 3 4                 ⍝ 2
(+/÷≢) 1 2 3 4               ⍝ 2
{≢⍵}⌸'banana'                ⍝ Key: 1 3 2
display 'ABC'                ⍝ Boxed display
{+/,⍵}⌺3 3⊢3 3⍴⍳9           ⍝ Stencil 3×3 sums
(⎕csv⍠('Separator' ';')) 'a;b' ⍝ Variant option on ⎕csv
(+\⍣¯1) 1 3 6 10             ⍝ Power inverse: 1 2 3 4
2 (+-×) 3                    ⍝ dyadic fork: (2+3)-(2×3) = ¯5
2 (≢,) 3                     ⍝ dyadic 2-train atop: 2
⎕sql 'create table s(qty int)'
⎕sql 'insert into s values(10),(20)'
⎕sql 'select sum(qty) as total from s' ⍝ → {"total":[30]}
```

Primitive/operator coverage and exact meanings are in `docs/SPEC.md` §7–§8
(GNU APL glyph set, both `⍴`/`ρ` and `⍳`/`ι` spellings accepted; Dyalog-style
dfns/dops and trains; high-minus output `¯`).

## 4. Recommended agent workflow

1. Write the APL program to a file (one statement per line) rather than
   trying to escape glyphs in shell one-liners.
2. Run it with `gkapl file.gkapl` (or `./bin/gkapl file.gkapl` in the repo).
3. Inspect output: errors stop the chunk at the first bad statement; fix and
   rerun.  Use `⍴` or reduce to scalars for compact checks.
4. For language changes add a case to `t/cases.k` (core),
   `t/cases_tacit.k` (dfns + tacit), `examples/sql_cases.k` (SQL example),
   `t/cases_gkapldb.k` (gkapldb core/API) or `t/cases_new.k` (new features/
   dates/cmpx) or separate suites `examples/web_cases.gkapl` /
   `examples/hkex_matching_cases.gkapl` in the K format:
   `cs:cs,,("name";"APL source";"expected output")` (or `cs2`/`cs3`/`cs4`/`cs5`
   in the dedicated files), then run `./t/run_tests` — expected/actual are
   compared after removing whitespace and normalising `¯` to `-`.
5. For missing functionality, check `docs/SPEC.md` first; if a primitive is
   genuinely absent, it can be added in K under `prim.k`/`ops.k`, or a gk
   expression can be evaluated via K mode / helper with `gkapl.runstr`.

## 5. Examples with expected output

```text
2 3⍴⍳6            → 0 1 2 / 3 4 5
+/1 2 3 4 5       → 15
⌽2 3⍴⍳6           → 2 1 0 5 4 3
⍉2 3⍴⍳6           → 0 3 1 4 2 5
1 2 3+.×4 5 6     → 32
1 2 3∘.+4 5       → 5 6 6 7 7 8
⍋3 1 2            → 1 2 0
'abc'⍳'b'         → 1
mean←+/÷≢ ⋄ mean 1 2 3 4 → 2
+/÷≢ 1 2 3        → 2
{≢⍵}⌸'banana'     → 1 3 2
```

(Output lines from the CLI; matrices print one row per line.)
