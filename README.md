# gkapl — an APL symbol layer on gk (K)

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[github.com/secwang/gkapl](https://github.com/secwang/gkapl)

gkapl is a lightweight APL implementation built **entirely on top of
[gk](https://github.com/cmh25/gk) (K)**.  The loader, REPL, lexer,
parser, compiler, primitives, operators, dfns, tacit trains and tests are
all written in **K (gk)**; the only non-K files are two tiny POSIX `sh` shims
(`bin/gkapl`, `t/run_tests`) that locate the `gk` binary and `exec` it, plus
gk itself stays completely exposed and usable as K.

The goal is a pragmatic, **MIT-licensed** compatibility layer:

- **GNU APL** is the semantic baseline for symbols, primitives, operators,
  axis rules, high minus `¯`, numeric vectors and output formatting.
  GNU APL alternative spellings are accepted (`⍴`/`ρ`, `⍳`/`ι`, `⋄`/`◊`,
  `∊`/`ϵ`, `∼`/`~`, `|`/`∣`).  Index origin is fixed at **0**, following
  gk; a configurable Dyalog `⎕IO` is not planned.
- **Dyalog-style dfns** are the function model: `{⍺ ⍵}`, guards
  `cond:expr`, `∇`, `⍺⍺`/`⍵⍵` dfn operators (dops), lexical locals, nested
  dfns, local functions, and `→label` / `→cond/label` branch arrows with
  `label:` targets.
- **Dyalog tacit programming** (trains): 2-trains (atops), 3-trains
  (forks), longer trains nested as forks/atops from the right, Agh-forks
  with array left tines (`(A g h)`), and unparenthesised inline leading
  trains (`f g h x`).
- **Lightweight and Unix-friendly**: we do not need the whole classic APL
  ecosystem — we want APL symbols and semantics on a tiny, embeddable engine.
  gkapl has no dependency beyond gk and POSIX `/bin/sh`, is trivial to install
  on Unix-like systems, and aims to run cleanly on macOS, Linux and BSD
  systems such as FreeBSD and OpenBSD as well.
- Classic APL interaction (tradfns, `)`-command zoo, `⎕`-family bloat,
  line-edited REPL) is deliberately out of scope.

## About gk

gkapl stands on **[gk](https://github.com/cmh25/gk)** — a remarkably good
K3-style implementation by [CMH25 (Charles Hall)](https://github.com/cmh25/gk).
gk is a fast, compact C interpreter for an array language in the K tradition:
its design is inspired by k3 with additional ideas from Stevan Apter, its
primitives are excellent, and the whole engine — closures, namespaces,
package loading, IPC, WASM build, FFI — is packaged cleanly under the MIT
license, with a tutorial, a complete reference manual, and even a
[WebAssembly browser REPL](https://cmh25.github.io/gk/).  It is one of the
nicest K3 implementations around to read, embed, and build on.  gkapl's
whole approach — writing a complete APL layer in K instead of C — exists
because gk is such a capable and pleasant engine to work with.  Hats off to
CMH25 for a superb implementation.

## Documentation

| document | contents |
|---|---|
| [`docs/SPEC.md`](docs/SPEC.md) | full language reference: syntax, types, dfns, trains, primitive & operator tables, system variables, errors, differences from GNU APL / Dyalog |
| [`docs/SKILL.md`](docs/SKILL.md) (copy: [`skills/gkapl/SKILL.md`](skills/gkapl/SKILL.md)) | **agent-first skill**: how an AI coding agent should invoke gkapl, write/run APL, interpret errors, and add tests |
| [`docs/BENCHMARK.md`](docs/BENCHMARK.md) | benchmark method and results vs gk, GNU APL and DuckDB |
| [`docs/SETTINGS.md`](docs/SETTINGS.md) | display precision (`\p`), gk print settings, environment/paths, gk command line, namespaces and system dictionaries |
| [`README.md`](README.md) | this file: overview, install, usage, status, license |

## Requirements

- **gk** — the K interpreter this project is built on.  `bin/gkapl` looks for
  `../gk/gk`, then `gk` on `PATH`; override with `GK=/path/to/gk`.
- A POSIX `/bin/sh` for the two launcher shims.  You can bypass them:
  `GKPATH=.. gk -q gkapl.k -- script.gkapl` from the project directory.

There is no other runtime dependency; all APL logic is K.

## Quick start

```sh
git clone https://github.com/secwang/gkapl.git
cd gkapl

./bin/gkapl                  # interactive APL REPL
./bin/gkapl script.gkapl     # run an APL file
printf '2 3⍴⍳6\n' | ./bin/gkapl   # pipe mode (auto-quiet, no prompts)
./t/run_tests                # run the test suite (330 cases)
```

APL source files use the default extension `.gkapl`.

Install the command globally (make `gkapl` available from any directory):

```sh
ln -sf "$PWD/bin/gkapl" ~/bin/gkapl     # ensure ~/bin is on PATH
cd /tmp && gkapl
```

The launcher resolves symlinks, so a symlink anywhere on `PATH` works.

## Usage and REPL behaviour

- Prompt is six spaces (`␣␣␣␣␣␣`, where `␣` marks a space); a multi-line
  dfn continues with `␣␣␣␣␣␣..` until braces balance.
- **No line editing** (arrows/history/cursor editing) is provided; wrap
  with an external `rlwrap` if desired.  gk's own REPL is also raw-input
  based.
- **Blank lines are ignored** and do not exit.  **EOF (Ctrl-D)** exits; the
  loader treats consecutive empty reads as EOF (typing three empty lines in
  a row also exits).  `)OFF`, `)off` or `\\` quits.
- **Mode toggle (like q / k):** type a line containing just `\` to switch
  from APL mode to **K (gk) mode** (prompt `k) `); type `\` again to return
  to APL mode.  In K mode lines are evaluated as K in the same gk process
  and results are printed with K's printable form; a leading simple
  assignment `name:...` is rewritten to `name::...` so K variables persist
  across lines.  APL globals live in the `gkapl` namespace and can be read
  from K as `gkapl.V<name>` (e.g. APL `x` → `gkapl.Vx`).
- In script/pipe mode (`gkapl file.gkapl` or redirected stdin) prompts are
  suppressed automatically.
- APL variables are gk variables in the `gkapl` namespace; they are shared
  across all lines/calls of one gk session and vanish when the process
  exits.  Dfn locals are lexical gk lambda locals, fresh per call.

## Language at a glance

```apl
⍝ comment                     ⋄ / newline separates statements
x←1 2 3                       ⍝ assignment (quiet)
x[0]  x[0 2]  x[2]←99         ⍝ indexing / indexed assignment (index origin 0)
2 3⍴⍳6                        ⍝ reshape
+/⍳5   +\⍳5   +⌿m   +/[1]m    ⍝ reduce / scan / axis
-¨1 2 3                       ⍝ each (primitive fast path)
{⍵+1}¨1 2 3                   ⍝ dfn each
2 {⍺+⍵} 3                     ⍝ dyadic dfn
{⍵≤1:1 ⋄ ⍵×∇⍵-1} 6            ⍝ guards + recursion → 720
+{⍺⍺/⍵}1 2 3                  ⍝ dfn operator → 6
mean←+/÷≢                     ⍝ tacit 3-train fork
mean 1 2 3 4                  ⍝ 2.5
2 (+-×) 3                     ⍝ dyadic fork → ¯5
{≢⍵}⌸'mississippi'            ⍝ Key groups → 1 4 4 2
{+/,⍵}⌺3 3⊢3 3⍴⍳9            ⍝ Stencil 3×3 moving window
(⎕csv⍠('Separator' ';')) 'a;b'  ⍝ Variant options on ⎕csv
(+\⍣¯1) 1 3 6 10              ⍝ Power inverse of scan → 1 2 3 4
f←{⍵>0:→0 ⋄ ⍵+10}             ⍝ branch arrow early return
```

See [`docs/SPEC.md`](docs/SPEC.md) for the complete language reference and
[`docs/SKILL.md`](docs/SKILL.md) for the agent-oriented usage guide.

## Database (gkapldb) and SQL example

Tables are ordinary gk dictionaries mapping column names to typed column
vectors.  The database module is split into its own namespace and APL layer:

- `gkapldb.k` — pure-K core in the `.k.gkapldb` namespace: table registry,
  functional query/update/insert/delete, joins, sorting, metadata,
  persistence and partitioning.  Expressions are **functions** over a table
  dictionary (K lambdas in K, dfns in APL with `⍵['col']` indexing).
- `gkapldb.gkapl` — auto-loaded APL-facing `snake_case` wrappers:
  `gdb_tabs`, `gdb_get`, `gdb_set`, `gdb_rm`, `gdb_save`, `gdb_load`,
  `gdb_part`, `gdb_sel`, `gdb_exec`, `gdb_upd`, `gdb_dlt`, `gdb_ins`,
  `gdb_lj`/`gdb_ij`/`gdb_rj`/`gdb_aj`, `gdb_xasc`/`gdb_xdesc`/`gdb_xcols`,
  `gdb_meta`, `gdb_fby`, and the `gdb_where` predicate operator.

```apl
t←gdb_get 'g1'
u←{⍵['qty']>15} gdb_where t
(t gdb_xdesc 'qty')['s']
r←t gdb_sel (⍬ ⍬ ('s' 'qty'))
```

The standard SQL front end lives in source infrastructure `sql.k` (loaded by
`load.k`, so `⎕sql`, `⎕sqlsave`, `⎕sqlload`, `⎕sqlpart`, `⎕sqltabs` are
available by default); `examples/` contains only `.gkapl` demos:

```sh
./bin/gkapl examples/sql.gkapl            # create/query/save/load/partition demo
./bin/gkapl examples/sql_queries.gkapl    # classic SQL query patterns
./bin/gkapl examples/gkapldb.gkapl        # gkapldb core API + time types demo
GKPATH=.. ../gk/gk -q t/gkapldb_queries.k # q-style gkapldb functional queries
GKPATH=.. ../gk/gk -q t/gkapldb_bench.k   # gkapldb 100k-row benchmark
./t/bench_compare.sh                      # gkapldb vs DuckDB (needs duckdb)
```

**Time types / typed tables:** gk only has numeric/symbol/char atoms, so
gkapldb emulates q's time types with i64 epochs: `date` = days since
2000-01-01, `time` = milliseconds since midnight, `timestamp` = nanoseconds
since 2000-01-01 UTC.  Comparison, arithmetic, sorting, grouping and joins
work natively on these i64 values.  Typed table columns use `mkty`
(`mkty[names;types;values]` with types `i`/`f`/`s`/`d`/`t`/`p`), which
stores schema metadata under the reserved `zzmeta` dict key; APL display
strips it, `gdb_meta` reports `typ` as `s d t p`, and `sel`/`upd`/`ins`/
`xasc`/`xdesc`/`xcols`/joins/save/load/partition propagate the types.
Typed `upd`/`ins` accept ISO strings and convert them to epoch values.
Helpers (`gdb_date`, `gdb_dfmt`, `gdb_dparts`, `gdb_time`, `gdb_tfmt`,
`gdb_tparts`, `gdb_ts`, `gdb_tsfmt`, `gdb_tsparts`, `gdb_tsdate`,
`gdb_tstime`, `gdb_mkts`, `gdb_tsfrom`, `gdb_addmonths`) parse/format ISO
strings and do calendar arithmetic (including month-end clamping).

The SQL example supports `create/drop table`, `insert`, `update`, `delete`,
`select` with `distinct`/`where`/`group by`/`having`/`order by`/`limit`,
aliases, `count/sum/min/max/avg`, `in`/`between`/`like`, arithmetic/logical
expressions, comma joins and `join`/`left join`/`right join ... on`.
See [`docs/SPEC.md`](docs/SPEC.md) §9.2.

**Window join / performance:** `wj[w;t;q;tc;sc;aggs]` computes q-style
window joins with time windows `t.time + w[0..1]`, optional sym grouping and
aggregates `sum/avg/count/min/max/first/last` (output names via
`(name;op;col)` or `(op;col)`).  Hot paths are vectorized: single-key grouping
uses gk monadic `=`, key joins use adaptive lookup or coordinate-compressed
composite keys with sorted binary search (single and multi-key), `aj` uses
grouped binary search, `wj` uses prefix sums and sparse tables, and pure
projections/full slices share columns without copying.  Run
`GKPATH=.. ../gk/gk -q t/gkapldb_bench.k` for the 100k-row benchmark, or
`./t/bench_compare.sh` to compare gkapldb with DuckDB on the same workload.

### IPC database (KDB-style client/server)

gk's IPC (`3:`/`4:`) already serializes K values on the wire, so SQL queries
and table dictionaries travel between client and server without extra
encoding.  The example server runs in service mode and answers SQL strings
(and `:tabs`, `:save`, `:load`, `:part`) over gk IPC:

```sh
sleep 120 | ./bin/gkapl examples/ipcdb_server.gkapl   # terminal 1
./bin/gkapl examples/ipcdb_client.gkapl               # terminal 2
```

The client connects with `'c' ⎕ipc ('127.0.0.1' 5612)`, sends SQL with
`'a' ⎕ipc h 'select ...'`, receives a table dictionary, and demonstrates
gk `1:` binary serialization (`:save`/`:load`) and partitioning (`:part`)
over the same IPC channel.  See [`docs/SPEC.md`](docs/SPEC.md) §9.1.

## Agent skill

The repo ships an agent-first skill in two locations (same content):

- [`docs/SKILL.md`](docs/SKILL.md)
- [`skills/gkapl/SKILL.md`](skills/gkapl/SKILL.md) — standard skill-directory
  layout (`skills/<name>/SKILL.md`) with YAML frontmatter (`name: gkapl`).

It tells an agent how to invoke gkapl non-interactively, how to keep output
small, how to interpret APL error names (the CLI currently exits 0 while
printing errors, so inspect output), the REPL `\` APL↔K mode switch,
language quick card, pitfalls/limitations, and the workflow for adding test
cases to `t/cases.k` / `t/cases_tacit.k` / `examples/sql_cases.k` / `t/cases_gkapldb.k`.

## How it works

```
gkapl.k            pure-K loader / REPL:
                   - reads stdin one line at a time with gk's 0:""
                   - tracks quotes, ⍝ comments and brace depth to assemble
                     multi-line dfns
                   - default APL mode; `\` toggles K (gk) mode; blank lines
                     are skipped; three consecutive empty reads = EOF
                   - script mode reads the file named after `--` with 0:
bin/gkapl          17-line /bin/sh shim: resolve symlinks, locate gk, set
                   GKPATH, set quiet flag for piped stdin, exec gk gkapl.k
load.k             package entry, loads the K files below
tab.k              glyph -> token table (includes GNU APL aliases)
lex.k              UTF-8 APL lexer: numbers (¯, .4, E, J-detection),
                   strings, names, quad names, glyphs, comments, newlines
comp.k             parser + compiler: APL tokens -> gk source
                   - right-to-left evaluation, long left scope, strands
                   - assignment (name, indexed), bracket indexing
                   - dfn compilation (monadic/dyadic closures, guards, ∇,
                     locals, nested dfns, dfn operators with ⍺⍺/⍵⍵)
                   - trains: 2-train atop, 3-train fork, longer nesting,
                     Agh-forks, inline leading trains
                   - branch arrows / labels inside dfns
                   - operators: ¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨ ⌸ ⌺ ⍠, user-defined
                     operators, axis brackets
                   - arithmetic/comparison inline fast paths
prim.k             runtime: function objects, array helpers, primitive pairs
ops.k              operators, rank, axis wrappers, indexing, inner/outer,
                   trains, dfn-operator runtime, fast reduce/scan/each paths
run.k              run chunks: split on ⋄/newline, compile, evaluate, format
sys.k              light APL-callable system exposure (files, shell, curl
                   HTTP/WS, timer, IPC, JSON, CSV, time/⎕TS/⎕AI/⎕FRDCI,
                   crypto, Hyperliquid sign)
gkapldb.k          pure-K database core in namespace .k.gkapldb: tables,
                   functional sel/exec/upd/dlt/ins, lj/ij/rj/aj joins,
                   xasc/xdesc/xcols/meta/fby, persistence and partitions
gkapldb.gkapl      APL-facing gkapldb layer (auto-loaded, snake_case gdb_*)
utils.gkapl        APL utilities (auto-loaded): assert from J stdlib
dfns.gkapl         classic Dyalog dfns (auto-loaded): birthday, days, date,
                   easter, timestamp, cal, compidn, cmpx, display, displays, displayr
sql.k              SQL infrastructure (auto-loaded): ⎕sql/⎕sqlsave/⎕sqlload/
                   ⎕sqlpart/⎕sqltabs and classic SQL execution
builtins.k         auto-exposed gk reserved builtins as ⎕<name>
t/run_tests        sh shim: set GKPATH and run t/run_tests.k
t/run_tests.k      K test runner (whitespace-insensitive comparison)
t/cases.k          core compatibility cases (160)
t/cases_tacit.k    dfn + dop + tacit/train cases (60)
t/cases_gkapldb.k  gkapldb core/APL API + time/typed-table/wj cases (22)
t/cases_new.k      key/stencil/variant/power/trains/domino/branch/dates/cmpx cases (64)
t/gkapldb_queries.k   KDB/q-style gkapldb functional query demo (K script)
t/gkapldb_bench.k     100k-row gkapldb benchmark (K script, gk \t)
t/duckdb_bench.sql    equivalent DuckDB single-thread benchmark SQL
t/bench_compare.sh    runs both benchmarks and prints comparison table
examples/aplutils.gkapl  APLUtils utilities ported to dfns (runnable demo)
examples/sys.gkapl       system exposure demo (file / HTTP / JSON / sign)
examples/sys_service.gkapl  service-mode timer + IPC server demo
examples/gkapldb.gkapl   gkapldb core API + time types demo
examples/sql.gkapl       SQL demo: DDL/DML/save/load/partition
examples/sql_queries.gkapl  classic SQL query patterns
examples/ipcdb_server.gkapl  KDB-style IPC database server (service mode)
examples/ipcdb_client.gkapl  IPC database client (SQL, :save/:load/:part)
examples/web.gkapl       HTTP/HTTPS/POST/WebSocket demo (httpbin + echo.websocket.org)
examples/web_cases.gkapl     external HTTP/HTTPS/WebSocket tests
examples/run_web_tests.sh    runs web tests (httpbin.org, echo.websocket.org)
examples/hkex_matching.gkapl  HKEX-style matching engine demo (gkapldb-backed)
examples/hkex_matching_cases.gkapl  HKEX matching engine tests
examples/run_hkex_tests.sh   runs HKEX matching tests
examples/hkex_matching_bench.k  HKEX matching engine throughput benchmark (K script, gk \t)
examples/dummydata.csv       HKEX dummy order-flow CSV used by matching example/tests
examples/sql_cases.k         SQL example cases (loaded by t/run_tests.k)
crypto.k        pure-K Keccak-256 + secp256k1 + Hyperliquid signer
                   (its own .k.crypto namespace)
docs/SPEC.md       language specification / reference
docs/SKILL.md      agent-first usage skill
docs/BENCHMARK.md  benchmark method and results
docs/SETTINGS.md   precision, gk settings, environment and namespaces
skills/gkapl/SKILL.md  skill-directory copy of docs/SKILL.md
LICENSE            MIT license
```

### Naming and namespaces

APL-facing source uses `snake_case` names and lowercase `⎕` system functions.
K source uses lowercase K-style names (gk identifiers cannot contain `_`).
`crypto` and `gkapldb` live in their own gk namespaces; uppercase `V...`/`Q...`
identifiers exist only as the compatibility bridge between the gkapl compiler
and the loaded namespaces (plus `sIO`/`sCT`/etc. system variables).

### Evaluation model

`gkapl.k` accumulates input, then `gkapl.run` lexes the chunk, splits
top-level statements at `⋄`/newline, compiles each statement to gk source
and evaluates it in gk's `gkapl` namespace via dot-eval.  This gives:

- **functions are values**: every APL function is a gk list of verbs
  `(monadic; dyadic)`; axis-capable functions carry extra hooks
  `(monadic; dyadic; axmon; axdyad)`.
- **APL variables** live as gk variables in the `gkapl` namespace (mangled
  names `V...`; system variables `sIO`, `sCT`, …); top-level assignments use
  gk global assignment inside dot-eval, so they persist across lines.
- **dfn locals / ⍺ ⍵ ∇** compile to gk lambda parameters and lexical locals;
  recursion uses the self-binding frame pattern.
- **dfn operators** compile to tagged operator values
  a tagged 3-item list (first item is the symbol `dop`, then the lambda and arity); the lambda takes the two operand function pairs
  and returns a derived function pair.
- **trains** compile to `tralist[(f0;f1;…)]` (atop for 2, fork for 3, nested
  forks/atops from the right for longer trains), recognised only in isolated
  contexts (whole assignment RHS or fully parenthesised function expression).
- **parser-time name classification**: a name is a function when the local
  stack says so (dfn locals assigned function values, operands, `∇`) or
  when the gk global currently holds a function pair; otherwise it is a
  value.

## Semantics notes

- Numbers: i64 integers / f64 reals.  Complex (`J`) is recognised by the
  lexer and rejected with `COMPLEX`; bignums/rationals are not implemented.
- Arrays: gk's native arrays are used (vectors, nested lists, shape via `^`).
  gk automatically treats equal-length nested lists as rectangular arrays;
  APL's weaker nesting/boxing distinction is only approximated (`⊂`/`⊃`,
  nested display).  This is the main known array-model divergence.
- Axis indices and indexing use index origin **0**, following gk; `⎕IO` is
  a read-only alias returning `0` (assigning to it is a syntax error).
  A configurable Dyalog `⎕IO` is not planned.
- Output uses APL high minus `¯`; negative zero prints as `0`.
- Trains: 2-train `(f g)`: monadic `f g ⍵`, dyadic `f (⍺ g ⍵)`.
  3-train fork `(f g h)`: monadic `(f ⍵) g (h ⍵)`, dyadic
  `(⍺ f ⍵) g (⍺ h ⍵)`.  Agh-forks `(A g h)` use an array left tine;
  leading function sequences in an expression form trains, so `f g h x`
  is `(f g h) x`.  After a value, parsing stays right-to-left: `x f g y`
  is `x f (g y)`.  Parenthesise nested leading compositions when needed
  (`⍕(⍴x)`).

## Status / known limitations

Implemented and covered by the K test suite (330 cases):

- core arithmetic, comparisons, match/tally/depth, residue/log/power/circle,
  factorial/binomial, lcm/gcd, nand/nor, nub sieve (`≠`);
- `⍴ ⍳ , ⍒ ⍋ ⌽ ⊖ ⍉ ↑ ↓ ⊂ ⊃ ∊ ⍷ ⍸ ⌷ ⍕ ⍎ ⊥ ⊤ ⍟ ⌹ ∪ ∩ ∼ ⊣ ⊢ ⎕←`;
- operators `¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨ ⌸ ⌺ ⍠` including rank 0/1/general,
  dyadic rank, active axis for reduce/scan/reverse/rotate, inner/outer
  products (vectors and rank-2 matrices), power with integer/function
  operands and inverses, Key grouping, Stencil moving windows, Variant
  options;
- bracket indexing (scalar/vector/elided axes), indexed assignment, `⎕←`
  display, `⎕`/`⍎` execute;
- Dyalog dfns: monadic/dyadic, multiline bodies using newlines/`⋄`/`◊`,
  guards, commit order, `⍺←` default left argument, `∇`, locals, nested
  dfns, local functions, dfn operators (monadic and dyadic dops), named
  dops, and `→label` / `→cond/label` branch arrows with `label:` targets;
- Dyalog trains: 2-train atop, 3-train fork, longer trains, Agh-forks,
  unparenthesised inline trains, parenthesised and assigned trains, trains
  mixed with dfns/operators;
- rectangular `⌹` least-squares / pseudo-inverse and scalar/vector solve;
- classic dfns utilities in `dfns.gkapl` (auto-loaded): `birthday`, `days`,
  `date`, `easter`, `timestamp`, `cal`, `compidn`, `cmpx`, and boxed display
  `display`, `displays`, `displayr` (return newline-separated UTF-8 strings
  with Unicode box drawing);
- `⎕TS` (local timestamp), `⎕AI` (session times in ms), `⎕FRDCI` (file
  timestamp/size) system bridges;
- REPL mode toggle between APL and K (gk), blank-line tolerant, file/pipe
  execution;
- lowercase `⎕` system exposure (`sys.k`), automatic gk builtins (`builtins.k`),
  pure-K crypto/signing (`crypto.k`, namespace `.k.crypto`), the gkapldb
  functional database core (`gkapldb.k`, `gkapldb.gkapl`, namespace
  `.k.gkapldb`) with joins/grouping/persistence/partitions and emulated
  q-style date/time/timestamp helpers, plus the SQL infrastructure in
  `sql.k`.

Not implemented (some return `NYI` or `DOMAIN ERROR`):

- complex arithmetic, bignum/rational exact arithmetic;
- full nested-array/box semantics and built-in APL box-drawing `⎕←`
  display (boxed `display`/`displays`/`displayr` utilities live in
  `dfns.gkapl` and return UTF-8 newline-separated box strings);
- configurable `⎕IO` (index origin is fixed at 0 following gk);
- tradfns, namespaces, most classic `⎕` system functions
  (`⎕FIO`, `⎕CR`, `⎕FX`, …) — `⎕←`, `⎕`/`⍎`, `⎕TS`, `⎕AI`, `⎕FRDCI`
  and the lowercase exposure in §9.1 / `gkapldb.gkapl` and the SQL example
  (`⎕sql`, file/shell/JSON/CSV/crypto/...) are wired;
- GNU APL's 1-element `⊤`/`⊥` edge cases, collating-sequence grade, etc.;
- exact APL display alignment / `⎕PP` precision control;
- division by zero currently exposes gk's infinities instead of APL
  `DOMAIN ERROR`;
- interactive line editing (arrows/history/cursor).

## Tests

```sh
./t/run_tests        # sh shim + K runner: sets GKPATH, runs gk -q t/run_tests.k
# => passed 330/330
```

- `t/cases.k` (160): core primitives, operators, axis, indexing, system,
  `utils.gkapl` `assert`
  variables, comment handling, plus a small set of GNU APL compatibility
  examples (`tc:...`).
- `t/cases_tacit.k` (60): Dyalog dfn/dop examples (Mean, factorial,
  Fibonacci, GCD, sort, guards, commit order, recursion, operators, nesting,
  multiline dfns, `⋄`/`◊` separators, comments and default left arguments)
  and tacit
  train cases (2-train, 3-train, dyadic forks, atops, dfn+train pipelines).
- `examples/sql_cases.k` (14): SQL example through `⎕sql` (DDL/DML/select,
  grouping, joins incl. left/right outer, distinct, update/delete,
  `like`/`in`/`between`, case-insensitive SQL, underscore identifiers)
  plus `⎕sqlsave`/`⎕sqlload`/`⎕sqlpart` round trips.
- `t/cases_gkapldb.k` (22): gkapldb core/APL API (`gdb_*` registry,
  metadata, `gdb_where`, sorting, delete/update, selection, left join,
  fby, save/load and partition round trips).
- `t/cases_new.k` (74): `⌸` key, `⌺` stencil, `⍠` variant, `⍣` function
  operand/inverse, Agh-forks/inline trains, rectangular `⌹`, `→` branch,
  dates utilities, `cmpx` and boxed display utilities.
- The K runner normalises whitespace and `¯`/`-` before comparing expected
  and actual output.

## Benchmarks

See [`docs/BENCHMARK.md`](docs/BENCHMARK.md) for the full table.  Highlights
(wall-clock per process, 3-run minimum, includes ~15 ms gkapl startup):
`+/⍳10000000` 35.5 ms vs GNU APL 74.2 ms; scan 1M 16.9 ms vs 89.5 ms;
grade 1M 18.2 ms vs 268.8 ms; index-of 10M 28.9 ms vs 364.1 ms; `-¨` over
10M 33.5 ms vs 661.1 ms; dfn each 1M 132.4 ms vs GNU APL timeout; transpose
1000×1000 35.7 ms vs 9.8 ms and axis sum 24.0 ms vs 14.0 ms (GNU APL
faster there).  The HKEX matching engine benchmark (100–1600 orders) runs
at roughly 720–780 order inserts/s and 370–395 matches/s after the gkapl /
gkapldb fast-path fixes (about 2.3–2.7× faster than the initial APL
baseline); see the HKEX matching engine section in `docs/BENCHMARK.md`.

## Relationship to gk

Everything APL-specific here is ordinary K loaded into gk; you can read and
call the helpers directly (e.g. `gkapl.lex`, `gkapl.pe`, `gkapl.oprank`,
`gkapl.tralist`).  The REPL itself is K: `gkapl.k` uses gk's `0:""` (read
one stdin line) and `.` (evaluate a K string) inside a K loop, so input,
parsing, evaluation, the APL↔K mode switch and output all stay inside gk.
gk is a separate project and dependency; install it separately and point
`GK` at it if it is not at `../gk/gk` or on `PATH`.

## License

gkapl is released under the **MIT License** (see [`LICENSE`](LICENSE),
Copyright (c) 2026 Sec Wang).

This is an **independent implementation**.  It reimplements APL notation and
a subset of GNU APL / Dyalog APL language semantics from scratch in K; no
Dyalog APL or GNU APL source code is copied or included in this repository.
APL glyphs, basic syntax and the documented behavior of primitives, dfns and
tacit trains are treated as a language interface.  Small compatibility
examples in `t/` are behavioral test expressions written for this project.
gk itself is a separate third-party dependency with its own license; gkapl
communicates with it as an external interpreter, in the same way a shell
script invokes a command-line program.
