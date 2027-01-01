# gkapl — an APL symbol layer on gk (K)

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[github.com/secwang/gkapl](https://github.com/secwang/gkapl)

**Current version: 1.0.0** (main/trunk; no tagged release).  `gkapl --version`
reads the version from `VERSION` and also reports the pinned gk version.

gkapl is a lightweight APL implementation built **entirely on top of
[gk](https://github.com/cmh25/gk) (K)**.  The loader, REPL, lexer,
parser, compiler, primitives, operators, dfns, tacit trains and tests are
all written in **K (gk)**.  Small POSIX `sh` launchers/tests (`bin/gkapl`,
`t/run_tests`, `t/run_lib_tests`, `examples/k/exampletests`) and
`examples/k/bench_compare.sh` support the K implementation; gk itself stays
completely exposed and usable as K.

The goal is a pragmatic, **MIT-licensed** compatibility layer:

- **GNU APL** is the semantic baseline for symbols, primitives, operators,
  axis rules, high minus `¯`, numeric vectors and output formatting.
  GNU APL alternative spellings are accepted (`⍴`/`ρ`, `⍳`/`ι`, `⋄`/`◊`,
  `∊`/`ϵ`, `∼`/`~`, `|`/`∣`).  **Index origin is always 0, following
  gk; `⎕IO` is not supported.**  There is no 1-based mode and `⎕IO←0` is
  not a supported setting (a bare `⎕IO` read only returns `0`; any `⎕IO`
  assignment is a syntax error).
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
  gkapl's language core needs only gk and POSIX `/bin/sh`, and is trivial
  to install on Unix-like systems (macOS, Linux, FreeBSD and OpenBSD).
  The only external utility used by the default runtime is `curl`, for
  `⎕http`/`⎕curl`/`⎕ws`; time and workspace bytes use gk's own values.
  Optional persistence packages still use POSIX `mkdir` to create
  directories; file traversal and cleanup use gk directory enumeration and
  `⎕frm`; build/test scripts use make and standard POSIX utilities.
- Classic APL interaction such as tradfns, the full `)`-command zoo,
  `⎕`-family bloat, and a line-edited REPL is deliberately out of scope.
  Classic workspace `)save`/`)load` were removed as well (see
  `docs/DESIGN.md`, performance over completeness).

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
| [`contrib/skills/gkapl/SKILL.md`](contrib/skills/gkapl/SKILL.md) | **agent-first skill**: how an AI coding agent should invoke gkapl, write/run APL, interpret errors, and add tests |
| [`contrib/skills/gk/SKILL.md`](contrib/skills/gk/SKILL.md) | **gk agent skill**: cmh25/gk (K interpreter) build, REPL, language syntax, primitives, I/O/IPC/timers |
| [`docs/BENCHMARK.md`](docs/BENCHMARK.md) | benchmark method and results vs gk, GNU APL and DuckDB |
| [`docs/SETTINGS.md`](docs/SETTINGS.md) | display precision (`\p`), gk print settings, environment/paths, gk command line, namespaces and system dictionaries |
| [`docs/KEYBOARD.md`](docs/KEYBOARD.md) | `⎕kb` keyboard chart, espanso snippet configuration (`contrib/espanso/gkapl.yaml`), installation |
| [`docs/GK.md`](docs/GK.md) | gk K runtime notes, quirks and system facilities used by gkapl |
| [`docs/CONVENTIONS.md`](docs/CONVENTIONS.md) | `.k` vs `.gkapl` language boundary, module layout, loading and test conventions |
| [`README.md`](README.md) | this file: overview, install, usage, status, license |

> **Index origin: gkapl is always 0-based, following gk.**  `⎕IO` is
> **not supported**: do not write `⎕IO←0` (any `⎕IO` assignment is a syntax
> error).  Indexing, iota, grade, where, interval, encode/decode, axis
> numbers, rotate and transpose permutations all use 0.

## Requirements

- **gk** — the K interpreter this project is built on.  Every gkapl runtime
  bundles its own pinned gk binary at `<runtime>/bin/gk`, and the launcher runs
  only that binary.  A source checkout obtains the pinned `bin/gk` with
  `make gk`.
- A POSIX `/bin/sh` for the launcher shims.  To embed gkapl in an existing
  gk process, load `\l /path/to/gkapl/load.k` at any time (reloads are
  no-ops), then run scripts with `gkapl.runfile[path]` / `⎕runfile 'path'`.
  From Python, `examples/python` builds the pinned gk sources (shared from
  the `scripts/bootstrap-gk.sh` cache) as gitignored `libgkapl.so`
  (`make -C examples/python`). `gkapl_init` in that library
  loads `load.k` from the library's own location. Python follows J's
  client: `do`/`dor` run one sentence, `script` runs a file, `getr` is
  the last display, and `get`/`set` move a rectangular array through
  numpy. gkapl has no separate binary; that load is the standard
  library only.

All APL logic is K.  The core language and optional packages need only gk
and `/bin/sh`; the default runtime's only external utility is `curl`, used
by `⎕http`, `⎕curl` and `⎕ws`.  `⎕ts` and `⎕ai` use gk clocks.  `⎕w`
counts bytes of the gk values in the workspace (type and element count,
as in `\V`).  It does not read process memory.

## Quick start

```sh
git clone https://github.com/secwang/gkapl.git
cd gkapl

make gk                      # fetch/build the pinned gk as bin/gk
./bin/gkapl                  # interactive APL REPL
./bin/gkapl script.gkapl     # run an APL file
printf '2 3⍴⍳6\n' | ./bin/gkapl   # pipe mode (auto-quiet, no prompts)
./t/run_tests                # run core APL language tests (747 cases)
./t/run_lib_tests            # run optional package tests (63 cases)
```

APL source files use the default extension `.gkapl`.  A leading `#!` line is
ignored, so scripts can start with `#!/usr/bin/env gkapl` and run directly
after `chmod +x`; line numbers in error messages still count that first line.

Classic APL workspace `)save`/`)load` are not supported.  They were removed
for performance and memory rather than retained for feature completeness;
see `docs/DESIGN.md` ("Performance over completeness").
`)`-prefixed input other than `)off` is not a workspace command and is
parsed as APL, so it fails without reading or writing `.gkws` files.

## Installation

`gkapl` installs as a single command on `PATH` plus an internal runtime
directory (BSD/GNU `make` compatible; macOS and OpenBSD supported).

On macOS, Homebrew can install it from this repository's formula (gk is
built from the pinned source as a resource, and everything stays inside
Homebrew's Cellar):

```sh
brew tap secwang/gkapl https://github.com/secwang/gkapl
brew install gkapl                    # or ./install.sh --brew
brew uninstall gkapl                  # remove; brew untap secwang/gkapl to drop the tap
```

Plain `make` installation:

```sh
make install                          # default PREFIX=$HOME/.local
make install PREFIX="$HOME"           # command at ~/bin/gkapl, runtime ~/libexec/gkapl
make install PREFIX=/usr/local        # system install (needs write access)
make install PREFIX=/usr/local DESTDIR=/tmp/stage   # package staging
make uninstall PREFIX="$HOME/.local"

./install.sh --prefix "$HOME/.local" # equivalent wrapper with flags
# On OpenBSD and FreeBSD, ./install.sh defaults to PREFIX=/usr/local
```

Default layout (`PREFIX=$HOME/.local`):

```text
PREFIX/bin/gkapl              # the only command on PATH
PREFIX/libexec/gkapl/gkapl.k  # gkapl runtime + load.k + std/ + lib/
PREFIX/libexec/gkapl/contrib/skills/gkapl/SKILL.md  # installed agent skill
PREFIX/libexec/gkapl/bin/gk   # bundled gk binary
```

Every installation bundles the pinned gk binary.  `GK_VERSION` records the
upstream gk version (`v5.6.0`) and `GK_SHA256` its source tarball checksum.

`make install` copies the runtime files and always bundles the pinned gk:
it fetches and builds the upstream version pinned in `GK_VERSION`
(checksummed by `GK_SHA256`), caches the binary and pinned source tree under
`${XDG_CACHE_HOME:-$HOME/.cache}/gkapl/`, and installs that binary as
`<runtime>/bin/gk`.  It never uses a sibling gk checkout.  The launcher requires
`<runtime>/bin/gk`.  `make install` never requires root with the default user
prefix.  Add `$HOME/.local/bin` (or `$HOME/bin` when using `PREFIX=$HOME`)
to `PATH` once, then run `gkapl` from any directory.

`make gk` is the source-checkout step: it fetches/builds the same pinned gk
and places it at `bin/gk` in the project directory, where `./bin/gkapl` and
the tests run it.

```sh
make gk                              # fetch/build pinned gk as bin/gk
make gk GK_TARBALL=/path/gk.tar.gz   # build from a local source tarball
make dist                            # dist/gkapl-<ver>-<os>-<arch>.tar.gz
```

`make dist` creates a self-contained per-platform tarball with `bin/gkapl`,
`libexec/gkapl/` and the bundled `libexec/gkapl/bin/gk` (and upstream LICENSE); extract it
anywhere and run `bin/gkapl`.  Set `GK_TARBALL`/`GK_URL` for offline or
mirror builds and `GK_CACHE` to relocate the build cache.

Command-line interface:

```sh
gkapl                    # interactive APL REPL
gkapl script.gkapl       # run an APL script
gkapl -                  # read APL from stdin
printf '1+2\n' | gkapl  # pipe mode (auto-quiet)
gkapl --help
gkapl --version
gkapl --where            # print the resolved runtime directory
```

The launcher uses the runtime beside the command and `<runtime>/bin/gk`.
It resolves symlinks, so `ln -s .../bin/gkapl ~/bin/gkapl` also works.
`gkapl --version` prints the gkapl version (`VERSION`) and the pinned gk
version (`GK_VERSION`).

## Standard library (`std/`) and optional `lib/`

The directory layout separates the default **standard library** from optional
libraries:

- `std/` — loaded automatically by `load.k`: the APL kernel
  (`prim.k`, `ops.k`, `ix.k`, `lex.k`, `registry.k`, `gk.k`, `assert.k`, `comp.k`,
  `run.k`), script engine (`script.k`), and the default system
  layers `builtins.k`, `crypto.k`, `re.k`, `sys.k`.
- `lib/` — **not loaded by default**: optional APL packages loaded
  explicitly: `dfns` (`lib/dfns/dfns.gkapl`, pure APL), `gkapldb`
  (`lib/gkapldb/gkapldb.gkapl` + auto-loaded `gkapldb.k`), `sql`
  (`lib/sql/sql.gkapl` + auto-loaded `sql.k`), plus user packages.

Every library is loaded through its APL package entry: `lib/<name>/<name>.gkapl`
(or a single `<name>.gkapl`).  If a sibling `<name>.k` exists beside it, the
loader runs the K backend automatically after the APL entry, so packages can
be pure APL or APL+K while callers always use `⎕loadlib 'name'`.

```apl
⍝ std/ is already loaded (builtins, crypto, sys, re, assert).
⎕loadlib 'dfns'       ⍝ dates/cal/cmpx + boxed display/displays/displayr
⎕loadlib 'gkapldb'    ⍝ gkapldb core + snake_case gdb_* wrappers
⎕loadlib 'sql'        ⍝ ⎕sql/⎕sqlsave/⎕sqlload/⎕sqlpart/⎕sqltabs
⎕loadlib 'lib'        ⍝ all optional packages
⎕loadlib 'all'        ⍝ same as 'lib' (std is already loaded)
```

`std`, `utils`, `sys`, `builtins`, `crypto` and `re` are already loaded and
are compatibility no-ops for `⎕loadlib`.  In K mode the same loader is
`gkapl.loadlib["gkapldb"]` (or `.k.gkapl.loadlib`).  Example scripts call
`⎕loadlib` themselves when they use optional packages.

### Loading paths and embedding

- The loader derives its root directory from `load.k`'s own path
  (`.z.filepath`); `std/` and `lib/` are resolved relative to that root, so
  the project directory can have any name and the current directory does not
  matter.
- `load.k` is safe to load repeatedly (`\l /path/to/gkapl/load.k` or
  `. "\\l ..."`): after the first load subsequent loads are no-ops and
  preserve APL state, allowing a K script or another gkapl script to load
  gkapl at any time and run additional `.gkapl` scripts via
  `gkapl.runfile[path]` (K) or `⎕runfile 'path'` (APL).
- `examples/python/call.py` follows J's `api_python3` client. `do` runs
  one sentence and returns 0 or 1, `dor` returns that sentence's display,
  `script` runs a `.gkapl` file, `getr` is the last display, and
  `get`/`set` convert a rectangular i64, f64, f32, or character array
  with numpy. It
  dlopens gitignored `libgkapl.so` (gk's sources built as a shared
  library; the upstream makefile ships an executable). `gkapl_init`
  loads `load.k` from that library's own location, standard library only,
  and does not search `PATH`.
  `make -C examples/python && python3 examples/python/call.py`.
- Script paths in `runfile` resolve as: absolute path as-is; otherwise
  relative to the current script directory first (when inside a script),
  then the working directory.
- Packages load with `⎕loadlib 'name'` / `gkapl.loadlib["name"]`.
  Resolution checks the standard `lib/` package directory first, then custom
  search directories: current script directory (skipping the currently
  running script itself), working directory, and colon-separated
  `GKAPLPATH`, trying `<dir>/<name>/<name>.gkapl` first and then
  `<dir>/<name>.gkapl`.  A `<name>` ending in `.gkapl` is treated as an
  explicit absolute or script/CWD-relative file path.  The sibling
  `<base>.k` backend, when present, loads automatically after the `.gkapl`
  entry.

## Usage and REPL behaviour

- Prompt is six spaces (`␣␣␣␣␣␣`, where `␣` marks a space); a multi-line
  dfn continues with `␣␣␣␣␣␣..` until braces balance.
- **Line editing**: set `GKAPL_RLWRAP=1` to run interactive sessions
  (`bin/gkapl` with a TTY and no script argument) under `rlwrap` when it is
  installed, giving arrow-key/history/cursor editing.  It is opt-in because
  some Linux rlwrap builds add ~0.7 s to PTY startup.  Without it gkapl uses
  raw input, like gk's own REPL.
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
x[0]  x[0 2]  x[2]←99         ⍝ indexing / indexed assignment (index origin 0, fixed)
2 3⍴⍳6                        ⍝ reshape
+/⍳5   +\⍳5   +⌿m   +/[1]m    ⍝ reduce / scan / axis
-¨1 2 3                       ⍝ each (primitive fast path)
{⍵+1}¨1 2 3                   ⍝ dfn each
2 {⍺+⍵} 3                     ⍝ dyadic dfn
{⍵≤1:1 ⋄ ⍵×∇⍵-1} 6            ⍝ guards + recursion → 720
+{⍺⍺/⍵}1 2 3                  ⍝ dfn operator → 6
mean←+/÷≢                     ⍝ tacit 3-train fork
mean 1 2 3 4                  ⍝ 2.5
2 (+-×) 3                     ⍝ dyadic fork → ¯1
{≢⍵}⌸'mississippi'            ⍝ Key groups → 1 4 4 2
{+/,⍵}⌺3 3⊢3 3⍴⍳9            ⍝ Stencil 3×3 moving window
(⎕csv⍠('Separator' ';')) 'a;b'  ⍝ Variant options on ⎕csv
('ISF' ',') ⎕csv 'data.csv'     ⍝ Schema form: gk native typed CSV (one column: ('I' ',') ...)
(+\⍣¯1) 1 3 6 10              ⍝ Power inverse of scan → 1 2 3 4
f←{⍵>0:→0 ⋄ ⍵+10}             ⍝ branch arrow early return
```

See [`docs/SPEC.md`](docs/SPEC.md) for the complete language reference and
[`contrib/skills/gkapl/SKILL.md`](contrib/skills/gkapl/SKILL.md) for the agent-oriented usage guide.

## Database (gkapldb) and SQL example

Tables are ordinary gk dictionaries mapping column names to typed column
vectors.  The database module is split into its own namespace and APL layer:

- `lib/gkapldb/gkapldb.k` — pure-K core in the `.k.gkapldb` namespace,
  auto-loaded with the package: table registry,
  functional query/update/insert/delete, joins, sorting, metadata,
  persistence and partitioning.  Expressions are **functions** over a table
  dictionary (K lambdas in K, dfns in APL with `⍵['col']` indexing).
- `lib/gkapldb/gkapldb.gkapl` — APL-facing `snake_case` wrappers (the
  package entry for `⎕loadlib 'gkapldb'`):
  `gdb_tabs`, `gdb_get`, `gdb_set`, `gdb_rm`, `gdb_save`, `gdb_load`,
  `gdb_mk`/`gdb_mkty`/`gdb_empty` (APL table constructors),
  `gdb_part`, `gdb_sel`, `gdb_exec`, `gdb_upd`, `gdb_dlt`, `gdb_ins`,
  `gdb_lj`/`gdb_ij`/`gdb_rj`/`gdb_aj`, `gdb_xasc`/`gdb_xdesc`/`gdb_xcols`,
  `gdb_meta`, `gdb_fby`, and the `gdb_where` predicate operator.

```apl
⍝ build a typed table: (columns types values)
g1←gdb_mkty (('s' 'city' 'qty' 'day') 'ssid' ((,¨'abcd') ('london' 'paris' 'london' 'paris') (10 20 30 40) ('2026-12-26' '2025-01-15' '2026-12-26' '2025-06-01')))
z←'g1' gdb_set g1
t←gdb_get 'g1'
u←{⍵['qty']>15} gdb_where t
(t gdb_xdesc 'qty')['s']
r←t gdb_sel (⍬ ⍬ ('s' 'qty'))
```

The standard SQL front end is the `sql` package: `lib/sql/sql.gkapl` is the
entry and `lib/sql/sql.k` is the auto-loaded K backend (`⎕loadlib 'sql'`;
`sys` is already loaded; `⎕sql`, `⎕sqlsave`, `⎕sqlload`, `⎕sqlpart`,
`⎕sqltabs` become available); `examples/` is split into `data/`, `gkapl/`, `db/`, `ffi/`, `python/` and `k/`:

```sh
./bin/gkapl examples/gkapl/sql.gkapl      # create/query/save/load/partition demo
./bin/gkapl examples/gkapl/gkapldb.gkapl # gkapldb core API + time types demo
make -C examples/ffi && ./bin/gkapl examples/ffi/ffi.gkapl  # C extension via ⎕ffi
make -C examples/python && python3 examples/python/call.py  # do/dor, script, get/set
./bin/gk -q examples/k/gkapldb_bench.k   # gkapldb 100k-row benchmark
./examples/k/bench_compare.sh             # gkapldb vs DuckDB (needs duckdb)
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
`./bin/gk -q examples/k/gkapldb_bench.k` for the 100k-row benchmark, or
`./examples/k/bench_compare.sh` to compare gkapldb with DuckDB on the same workload.

### IPC database (KDB-style client/server)

gk's IPC (`3:`/`4:`) already serializes K values on the wire, so SQL queries
and table dictionaries travel between client and server without extra
encoding.  The example server runs in service mode and answers SQL strings
(and `:tabs`, `:save`, `:load`, `:part`) over gk IPC:

```sh
sleep 120 | ./bin/gkapl examples/gkapl/ipcdb_server.gkapl   # terminal 1
./bin/gkapl examples/gkapl/ipcdb_client.gkapl               # terminal 2
```

The client connects with `'c' ⎕ipc ('127.0.0.1' 5612)`, sends SQL with
`'a' ⎕ipc h 'select ...'`, receives a table dictionary, and demonstrates
gk `1:` binary serialization (`:save`/`:load`) and partitioning (`:part`)
over the same IPC channel.  See [`docs/SPEC.md`](docs/SPEC.md) §9.1.

A Python process can use that same wire without embedding gk.
`examples/python/kipc.py` sends a sync char vector and decodes the bd
payload (strings, lists, table dicts). `examples/python/ipcbench.py`
starts `examples/gkapl/ipcbench_server.gkapl` (gkapldb loaded, 100k-row
table `t`, port from `GKAPL_IPCBENCH_PORT`). Each message is APL,
evaluated with `⍎`; a leading `k ` is K, via `⎕gk`. The bench times a
scalar, a row count, a filter, a group, and the table itself, in both languages:

```sh
python3 examples/python/ipcbench.py
```

`examples/python/gkaplipc.py` is the same wire as a database connection:
`db(apl)` evaluates on the remote process and returns Python values decoded
from the IPC payload. `examples/python/dbserver.gkapl` is the gkapldb
instance (port from `GKAPL_DBSERVER_PORT`, default 5614).
`examples/python/gkaplipc_crud.py` starts that instance and runs create,
insert, select, update, and delete:

```sh
sleep 120 | ./bin/gkapl examples/python/dbserver.gkapl
python3 examples/python/gkaplipc_crud.py --connect
python3 examples/python/gkaplipc_crud.py
```

`examples/k/f.k`, `tick.k`, `r.k` and `h.k` are the nsl tick layout in K:
clients send records to the feed, the ticker logs those records to
`GKAPL_TICK_DIR/tick.log` and publishes them, the rdb subscribes and
applies. A timer on the ticker closes the day even when the process is
idle. On `end`, or when the date changes, the rdb writes the day's
tables to `GKAPL_TICK_DIR/h/YYYYMMDD` and clears; `h.k` reloads `h/`
and answers historical queries. `examples/db` is the gkapl rewrite of
that set. `start.sh` starts the four gkapl servers together.

```sh
sleep 120 | ./bin/gk -q examples/k/h.k
sleep 120 | ./bin/gk -q examples/k/r.k
sleep 120 | ./bin/gk -q examples/k/tick.k
sleep 120 | ./bin/gk -q examples/k/f.k
python3 examples/python/tick.py --k
examples/db/start.sh
python3 examples/python/tick.py --gkapl
python3 examples/python/tick.py
```

## Agent skill

The repo ships one agent-first skill in standard skill-directory layout:

- [`contrib/skills/gkapl/SKILL.md`](contrib/skills/gkapl/SKILL.md) —
  `contrib/skills/<name>/SKILL.md` with YAML frontmatter (`name: gkapl`).
- The companion gk skill lives at [`contrib/skills/gk/SKILL.md`](contrib/skills/gk/SKILL.md).
- `make install` and the Homebrew formula install both skills under
  `$(gkapl --where)/contrib/skills/`.

It tells an agent how to invoke gkapl non-interactively, how to keep output
small, how to interpret APL error names (errors go to stderr; script and
piped runs stop on the first error and exit nonzero; script errors include
lightweight locations: `file:line:` and the failing top-level statement
`in: ...`, without dfn source or caret frames),

the REPL `\` APL↔K mode switch,
language quick card, pitfalls/limitations, and the workflow for adding test
cases to `t/cases.k` / `t/cases_tacit.k` / `t/cases_new.k` (core) or
`t/cases_lib.k` (optional packages); example tests use `examples/k/exampletests`.

## How it works

```
gkapl.k            pure-K loader / REPL:
                   - reads stdin one line at a time with gk's 0:""
                   - tracks quotes, ⍝ comments and brace depth to assemble
                     multi-line dfns
                   - default APL mode; `\` toggles K (gk) mode; blank lines
                     are skipped; three consecutive empty reads = EOF
                   - script mode reads the file named after `--` with 0:
bin/gkapl          /bin/sh shim: resolve symlinks/runtime root, handle
                   --help/--version/--where/-, run <runtime>/bin/gk gkapl.k,
                   set quiet flag for piped stdin
Makefile, install.sh, VERSION, GK_VERSION, GK_SHA256
                   BSD/GNU make install/uninstall/dist, gk version pin
scripts/bootstrap-gk.sh, scripts/make-dist.sh   gk fetch/build cache + dist
load.k             entry/loader: resolves std/ and lib/, loads std/ by default,
                   is idempotent, provides `⎕loadlib` / `gkapl.loadlib`,
                   path search and embedding helpers
std/               K kernel (always loaded by default):
  registry.k       single primitive/operator registry as flat data rows:
                   canonical names, glyphs and GNU APL aliases, direct
                   f<name> pair globals, inline names, reduce/scan handlers,
                   inverses and operator dispatch; derives the dense codepoint
                   glyph table gdt, dfnglyph and lookup tables
  lex.k            UTF-8 APL lexer: numbers (¯, .4, E, J-detection),
                   strings, names, quad names, glyphs, comments, newlines
  prim.k           runtime: function objects, array helpers, primitive impls
  gk.k             core gk bridge: raw 0:..8: verbs, ⎕gk, cvec, shq, jl
  ops.k            operators, rank, axis wrappers, inner/outer,
                   trains, dfn-operator runtime, fast reduce/scan/each paths
  ix.k             bracket indexing, indexed assignment, dict key encoding
  comp.k           parser + compiler: APL tokens -> gk source
                   - right-to-left evaluation, long left scope, strands
                   - runtime name resolution: dfns compile directly to gk
                     lambdas and emit runtime class checks; temporary
                     compiler tables drop after each top-level statement
                   - preallocated node table, single-join source emission
                   - assignment (name, indexed), bracket indexing
                   - dfn compilation (monadic/dyadic closures, guards, ∇,
                     locals, nested dfns, dfn operators with ⍺⍺/⍵⍵);
                     dyadic bodies compile lazily on first use and cache
                     their source/compiled lambda
                   - trains: 2-train atop, 3-train fork, longer nesting,
                     Agh-forks, inline leading trains
                   - branch arrows / labels inside dfns
                   - operators: ¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨ ⌸ ⌺ ⍠, user-defined
                     operators, axis brackets
                   - checked arithmetic/comparison shape conformance
  run.k            run chunks: split on ⋄/newline, compile, evaluate, format
  script.k         script chunking + runfile/⎕runfile
  assert.k         native ⎕assert and assert alias
  builtins.k       gk reserved builtins exposed as ⎕<name> via direct .r pairs
  crypto.k         pure-K Keccak-256 + secp256k1 + Hyperliquid signer (.k.crypto)
  re.k             pure-K regex NFA matcher exposed as ⎕re / ⎕regex
  sys.k            APL-callable system exposure (files, shell, lazy-resolved
                   curl HTTP/WS, timer, IPC, JSON, CSV, time/⎕TS/⎕AI, crypto,
                   ⎕w, ⎕kb)
contrib/espanso/gkapl.yaml   espanso input configuration (see docs/KEYBOARD.md)
                   ` prefix snippets for all non-ASCII APL glyphs
lib/               optional APL packages (manual ⎕loadlib, not loaded by default):
  dfns/dfns.gkapl        classic Dyalog dfns: birthday, days, date, easter,
                         timestamp, cal, cmpx, display/displays/displayr
  gkapldb/gkapldb.gkapl  APL-facing gkapldb layer (snake_case gdb_*)
  gkapldb/gkapldb.k      pure-K database core in namespace .k.gkapldb
  sql/sql.gkapl          SQL package entry (public ⎕sql API)
  sql/sql.k              SQL infrastructure: ⎕sql/⎕sqlsave/⎕sqlload/⎕sqlpart/⎕sqltabs
t/run_tests        sh shim: core tests + shell checks
t/run_tests.k      K test runner (newline-preserving comparison)
t/cases.k          core compatibility cases (156)
t/cases_tacit.k    dfn + dop + tacit/train cases (60)
t/cases_new.k      assignment/At/Over/partition/expand/format/grade/rank-N/stencil/key/variant/power/trains/n-wise/bug-regression cases (531)
t/cases_lib.k      optional package test cases (56)
t/run_lib_tests    optional package test runner (sh)
t/run_lib_tests.k  K runner for t/cases_lib.k
examples/data/     data and benchmark assets:
  duckdb_bench.sql   equivalent DuckDB single-thread benchmark SQL
  dummydata.csv      HKEX dummy order-flow CSV used by matching example/tests
  weather.dat        fixed-width temperatures for aplthink.gkapl
  football.dat       league table for aplthink.gkapl
examples/gkapl/    APL demos and executable APL tests:
  aplutils.gkapl         APLUtils utilities ported to dfns (runnable demo)
  sys.gkapl              system exposure demo (file / HTTP / JSON / sign)
  sys_service.gkapl      service-mode timer + IPC server demo
  gkapldb.gkapl          gkapldb core API + time types demo
  sql.gkapl              SQL demo: DDL/DML/save/load/partition
  ipcdb_server.gkapl     KDB-style IPC database server (service mode)
  ipcbench_server.gkapl  gkapldb process for the Python IPC bench (APL, and K with a k prefix)
  ipcdb_client.gkapl     IPC database client (SQL, :save/:load/:part)
  web.gkapl              hand-run HTTP/HTTPS/POST/WebSocket demo (httpbin.org)
  hkex_matching.gkapl    HKEX-style matching engine demo (gkapldb-backed)
  hkex_matching_cases.gkapl  HKEX matching engine tests
  serialization.gkapl    gk ⎕1 binary serialization round-trip tests
  cloc.gkapl             cloc-style summary of project .k and .gkapl files
  json.gkapl             JSON parse/build, null normalization and gk dict API cases
  yaml.gkapl             block-YAML tokenizer via whole-character mask pipeline (dayaml Y.apln port)
  ale.gkapl              ALE line editor port (~57 lines; arcfide/ALE build-workspace.apls)
  ale_cases.gkapl        ALE editing/regex/file/operator regression assertions
  jthink.gkapl           J wiki ideas in APL: nesting, diamond, axes, slope, the split break
  aplthink.gkapl         Dyalog ideas: suggestivity, tree and Key, brackets, one minimum gap
examples/ffi/      C extension example (⎕ffi):
  Makefile               build ffi.so against gk.h from the pinned gk sources
  ffi.c                  C extension: GK_FN entry points, gk values, gk_err
  ffi.gkapl              APL calls: lib ⎕ffi ('c_add' 2), strings, vectors
examples/python/   Python calls gkapl (stdlib only, no PATH lookup):
  Makefile               build gitignored libgkapl.so from the pinned gk sources
  embed.c                init gk and load load.k inside the library
  call.py                do/dor, script, getr, numpy get/set
  kipc.py                raw gk binary IPC client (no embed)
  ipcbench.py            times kipc.py against the gkapldb process (APL and K)
  gkaplipc.py            database connection: APL/K in, Python values out
  gkaplipc_crud.py       create/insert/select/update/delete over gkaplipc
  dbserver.gkapl         gkapldb instance for gkaplipc (APL, and K with a k prefix)
  tick.py                write records through feed, read replica and HDB (K and gkapl)
examples/db/       gkapl rewrite of the nsl tick replica
  feed.gkapl             feed: accept records, forward to tick (port 5618)
  tick.gkapl             ticker: log records, publish to rdb (port 5615)
  rdb.gkapl              replica: subscribe, apply (port 5616)
  hdb.gkapl              historical query process over h/ (port 5617)
  start.sh               start feed, tick, rdb and hdb together
examples/k/        K-only benchmarks and test harnesses:
  exampletests           shell runner for all example tests
  exampletests.k         K runner for SQL/gkapldb example cases
  sql_cases.k            SQL example cases
  gkapldb_cases.k        gkapldb core/APL API + time/typed-table/wj cases (25)
  gkapldb_bench.k        100k-row gkapldb benchmark (K script, gk \t)
  ipcbench_server.k      gkapldb process with no APL runtime (gk IPC, K only)
  f.k                    nsl feed: accept records, forward to tick (port 5618)
  tick.k                 nsl ticker: log records, publish to rdb (port 5615)
  r.k                    nsl rdb: subscribe, apply published records (port 5616)
  h.k                    nsl hdb: reload h/ and answer queries (port 5617)
  hkex_matching_bench.k  HKEX matching engine throughput benchmark (K script, gk \t)
  bench_compare.sh       runs both benchmarks and prints comparison table
docs/SPEC.md       language specification / reference
docs/CONVENTIONS.md  .k vs .gkapl layout and language conventions
docs/GK.md         gk runtime notes and quirks relevant to gkapl
docs/BENCHMARK.md  benchmark method and results
docs/SETTINGS.md   precision, gk settings, environment and namespaces
contrib/skills/gkapl/SKILL.md  agent-first usage skill
contrib/skills/gk/SKILL.md     cmh25/gk agent skill
LICENSE            MIT license
```

### Adding primitives, operators and ⎕ functions

Primitive and operator registration is data-driven from one place,
`std/registry.k`.  Adding a primitive means adding its implementation helpers
in `std/prim.k` (or reusing existing helpers), defining its `f<name>` pair
global, and adding one row to the flat `regr` table with its canonical name,
kind, glyph(s), optional aliases and optional properties (semantic
`inv`/`di`/`si`/`rid`, `rf`/`sf` reduce and scan handlers, `e` fast each,
`role` inner-product fast path).  The `inlr` rows map common primitives to
direct K implementation globals for compiler inlining (e.g. `+` → `add2`).
`regbuild[]` derives the dense codepoint glyph table `gdt`, display table
`dfnglyph`, inline lookup tables, reduce/scan/each tables, inverse registry
and operator dispatch directly from those rows.  Adding an operator means
implementing its constructor in `std/ops.k` and adding one `op` row
(`post`/`arg`/`jot` mode, optional value-left handler and bare pair).
System functions are `Q<lowercase-name>::pair` definitions (as in
`std/sys.k`); `⎕name` resolves case-insensitively to that global.  Reserved
gk builtins are exposed directly as `.r` verb pairs from the single name
list in `std/builtins.k`.

### Naming and namespaces

APL-facing source uses `snake_case` names and lowercase `⎕` system functions.
K source uses lowercase K-style names (gk identifiers cannot contain `_`).
`crypto` and `gkapldb` live in their own gk namespaces; uppercase `V...`/`Q...`
identifiers exist only as the compatibility bridge between the gkapl compiler
and the loaded namespaces (plus `sIO`/`sPP`/etc. system variables).

### Evaluation model

`gkapl.k` accumulates input, then `gkapl.run` lexes the chunk, splits
top-level statements at `⋄`/newline, compiles each statement to gk source
and evaluates it in gk's `gkapl` namespace via dot-eval.  This gives:

- **functions are values**: every APL function is a gk list of verbs
  `(monadic; dyadic)`; axis-capable functions carry extra hooks
  `(monadic; dyadic; axmon; axdyad)`.
- **APL variables** live as gk variables in the `gkapl` namespace (mangled
  names `V...`; system variables `sIO`, `sPP`, …); top-level assignments use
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
  nested display).  gk flattens a list of raw one-character strings into a
  character vector (`'a' 'b'` → `'ab'`); monadic `⊂` boxes a one-character
  scalar, so `⍬,⊂'n'` and `(⍬,⊂'a'),⊂'b'` build proper lists (`⊃⍬,⊂'n'` is
  a length-1 character vector matching JSON values).  Use `,¨'ab'` for a
  list of one-character strings.  This is the main known array-model
  divergence.
- Dfns commit on the first unguarded expression, including bare side-effect
  calls (`⎕sleep`, `⎕fdel`, `mkdir`, ...): assign them to a temporary
  (`z←⎕sleep 100`) to continue; unreachable clauses after a committing
  expression produce a compile-time warning (silence with
  `GKAPL_NOWARN_DFN=1`).
- **Names are resolved at execution time**: a name may hold a function,
  operator or array and its class is checked when evaluated.  Recursion via
  a name, mutual calls, forward references, and a global changing between
  array, function and operator are supported.  gkapl has one mode: each dfn is
  compiled directly to gk lambdas (the dyadic body lazily on first call),
  name-class changes are resolved with runtime checks, and the temporary dfn
  compiler tables (`dfninner`, `dfnctx`, `dfnval`) are dropped after each
  top-level statement.  Function display shows the compiled gk lambdas
  (compiling a lazy dyadic body on demand).  Errors always print lightweight locations
  (`file:line:` and `in: <top-level statement>` when a file location is known;
  no caret or dfn source frames).  gkapl has one mode: `--debug` is not a
  launcher option (it is passed on as an ordinary argument, treated as a
  script name) and `GKAPL_DEBUG` is not read.  See `docs/SETTINGS.md` §2.1.
- **Index origin is always 0, following gk.  `⎕IO` is not supported.**
  All indexing and axis numbers are 0-based; do not write `⎕IO←0` (any
  `⎕IO` assignment is a syntax error).  A bare `⎕IO` read is only a
  read-only compatibility stub returning `0`; there is no 1-based mode.
- Output uses APL high minus `¯`; negative zero prints as `0`.
- Trains: 2-train `(f g)`: monadic `f g ⍵`, dyadic `f (⍺ g ⍵)`.
  3-train fork `(f g h)`: monadic `(f ⍵) g (h ⍵)`, dyadic
  `(⍺ f ⍵) g (⍺ h ⍵)`.  Agh-forks `(A g h)` use an array left tine;
  leading function sequences in an expression form trains, so `f g h x`
  is `(f g h) x`.  After a value, parsing stays right-to-left: `x f g y`
  is `x f (g y)`.  Parenthesise nested leading compositions when needed
  (`⍕(⍴x)`).

## Status / known limitations

Implemented and covered by the core K test suite (747 core cases):

- core arithmetic, comparisons, match/tally/depth, residue/log/power/circle
  (including real-valued extended circle codes 9..12 and ¯9/¯10),
  factorial/binomial, lcm/gcd, nand/nor, nub sieve (`≠`), division-by-zero
  `DOMAIN ERROR` (with `0÷0=1`), vector-shape `⍳`, last-axis matrix
  partition, and parenthesised structural selective assignment;
- `⍴ ⍳ , ⍒ ⍋ ⌽ ⊖ ⍉ ↑ ↓ ⊂ ⊃ ∊ ⍷ ⍸ ⌷ ⍕ ⍎ ⊥ ⊤ ⍟ ⌹ ∪ ∩ ∼ ⊣ ⊢ ⎕←`
  (including monadic `∼`/`~` not, GNU APL/APL2 dyadic `⊂` partition,
  dyadic `\`/`⍀` expand, and dyadic `⊣`/`⊢`);
- operators `¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨ ⌸ ⌺ ⍠ @ ⍥` including At (`f@g Y`,
  array/function left and index/function-mask right operands, including
  rank > 1 masks/predicate masks/major-cell indices and nested arrays, plus
  dyadic and `⍣≡⍨` fixed-point composition), Over (`f⍥g`),
  rank 0/1/general,
  dyadic rank, active axis for reduce/scan/reverse/rotate, n-wise reduce
  (`n f/`, `n f⌿`, `n f/[k]`), inner/outer
  products (vectors and rank-2 matrices), Jot `∘` compose/Beside and
  left/right Bind (`2∘×`, `+∘1`), power with integer/function
  operands and inverses, Key grouping, Stencil moving windows, Variant
  options;
- bracket indexing (scalar/vector/elided axes), boxed squad indexing
  `(⊂i)⌷x`, indexed assignment (including nested whole-element replacement),
  nested item-wise dyadic `⍳`, `⎕←` display, `⎕p` print-and-pass, `⎕pp` print precision, `⎕`/`⍎` execute, `⎕UCS`;
- assignment: multiple/destructuring `(a b c)←...` / `(d k)(t q)←...`
  (scalar and single-item extension), modified assignment `x f←y`,
  `x f⍨←y`, indexed modified `x[i]f←y`, multi-target modified
  `(a b)f←...`/`d k c m⌿⍨←...`, Dyalog-style pass-through results, and a
  dfn modified assignment that updates the global when the name is not
  local here or in an enclosing dfn;
- Dyalog dfns: monadic/dyadic, multiline bodies using newlines/`⋄`/`◊`,
  guards, commit order, `⍺←` default left argument, `∇`, locals, nested
  dfns, local functions, dfn operators (monadic and dyadic dops), named
  dops, and `→label` / `→cond/label` branch arrows with `label:` targets;
- Dyalog trains: 2-train atop, 3-train fork, longer trains, Agh-forks,
  unparenthesised inline trains, parenthesised and assigned trains, a
  constant array between functions in a parenthesised train, trains
  mixed with dfns/operators;
- rectangular `⌹` least-squares / pseudo-inverse and scalar/vector solve;
- optional APL package (load with `⎕loadlib 'dfns'`): classic dfns utilities
  in `lib/dfns/dfns.gkapl` (`birthday`, `days`, `date`, `easter`, `timestamp`, `cal`,
  `cmpx`, and boxed display `display`, `displays`, `displayr`);
- default `std/` exposures: core gk bridge `std/gk.k` (`⎕0`–`⎕6`/`⎕8`,
  `⎕gk`); `std/sys.k` (`⎕TS`, `⎕AI`, file/shell/HTTP/WebSocket/JSON/
  CSV/timer/IPC/`⎕w`/`⎕kb`, plus `⎕arg`, `⎕shq`, `⎕base64url`, and
  `⎕urlencode`); `std/builtins.k` (all gk builtins as `⎕<name>`);
  `std/crypto.k` (pure-K Keccak-256 + secp256k1 + Hyperliquid signing in
  `.k.crypto`); `std/re.k` (`⎕re`/`⎕regex` NFA regex);
- REPL mode toggle between APL and K (gk), blank-line tolerant, file/pipe
  execution;
- optional `lib/` packages: the gkapldb functional database core
  (`lib/gkapldb/gkapldb.gkapl` + `gkapldb.k`, namespace `.k.gkapldb`) with
  joins/grouping/persistence/partitions and emulated q-style date/time/
  timestamp helpers, and the SQL package (`lib/sql/sql.gkapl` + `sql.k`).

Not implemented (some return `NYI` or `DOMAIN ERROR`):

- complex arithmetic, bignum/rational exact arithmetic;
- full nested-array/box semantics and built-in APL box-drawing `⎕←`
  display (boxed `display`/`displays`/`displayr` utilities live in
  `lib/dfns/dfns.gkapl` and return UTF-8 newline-separated box strings);
- **`⎕IO` support**: index origin is always 0 following gk; `⎕IO←0` and
  any other `⎕IO` setting are unsupported (bare `⎕IO` read returns 0);
- tradfns, namespaces, most classic `⎕` system functions
  (`⎕FIO`, `⎕CR`, `⎕FX`, …) — `⎕←`, `⎕`/`⍎`, `⎕TS`, `⎕AI`
  and the lowercase exposure in §9.1 / `lib/gkapldb/gkapldb.gkapl` and the SQL package
  (`⎕sql`, file/shell/JSON/CSV/crypto/...) are wired;
- GNU APL's 1-element `⊤`/`⊥` edge cases;
- exact APL display alignment (column rules beyond gk's `\p` / `⎕pp`);
- interactive line editing (arrows/history/cursor).

Known issues, accepted as gk limits:

- A modified assignment in a nested dfn does not update a local of an
  enclosing dfn. `d+←` writes a new inner local and leaves the outer
  value unchanged, so a depth scan written inside a nested dfn keeps the
  outer vector. The same assignment does update a true global. A gk
  closure does not share a mutable cell with the local it captured.
- A leading 0 axis is not stored. `0 3⍴x` collapses to an empty vector
  (`⍴0 3⍴5` is `,0`). A 0 that is not leading remains: `⍴2 0⍴5` is
  `2 0`, and `⍴3 0⍴5` is `3 0`.
- Vector-shape `⍳` and uniform matrix partition report gk's trailing shape
  axes (`⍴⍳2 3` is `2 3 2`; `⍴(1 0⊂3 2⍴⍳6)` is `3 1 1`) while values and
  indexing match GNU APL.

## Tests

```sh
./t/run_tests        # K runner plus shell checks (redirect, K-mode x, shebang, removed workspace commands, lib loading, embedding, renamed loader)
# => passed 747/747
# => PASS shell checks (redirect, K mode x, no workspace save/load, directives, )off, shebang, runfile, recursion, lib loading, package folders, GKAPLPATH, quad W, quad ffi, display trains, embedding, renamed loader, error location, debug flag not consumed, quad p, quad output, quad pp)
./t/run_lib_tests    # optional packages (loads 'all'): 63 cases
./examples/k/exampletests  # local: lib, SQL, gkapldb, HKEX, JSON, YAML, ALE, jthink, aplthink, serialization, python embed
```

- `t/cases.k` (156): core primitives, operators, axis, indexing,
  variables, comment handling, plus a small set of GNU APL compatibility
  examples (`tc:...`).
- `t/cases_tacit.k` (60): Dyalog dfn/dop examples (Mean, factorial,
  Fibonacci, GCD, sort, guards, commit order, recursion, operators, nesting,
  multiline dfns, `⋄`/`◊` separators, comments and default left arguments)
  and tacit
  train cases (2-train, 3-train, dyadic forks, atops, dfn+train pipelines).
- `t/cases_new.k` (531): `⌸` key, `⌺` stencil, `⍠` variant, `⍣` function
  operand/inverse, monadic not, multiple/modified/destructuring assignment,
  n-wise reduce, At/Over (including rank > 1 and nested arrays), GNU partition, expand, Jot
  `∘` compose/Bind, Agh-forks/inline trains, rectangular `⌹`, `→` branch,
  nested indexed assignment and item-wise `⍳`, runtime name-resolution and
  bug regressions
  (dfn locals, ragged display, checked i64 overflow and exact boundary
  arithmetic, unclosed strings, dfn syntax checks, lazy dyadic compilation,
  local and mutual function recursion, compiled gk function display, parenthesized function
  application, conformability rank/length errors, axis bounds, rank-2
  indexed assignment, scalar membership, factorial overflow, singular `⌹`,
  numeric `≡`, `⎕p` print-and-pass, `⎕←` returning its value, `⎕pp` print precision).
- `t/cases_lib.k` (56, run by `./t/run_lib_tests`): system exposure
  (`⎕md5`/`⎕sha2`/`⎕json`), CSV variant, dates/`dfns`, `cmpx`, boxed display,
  regex and `⎕assert`; `t/run_lib_tests.k` loads `'all'` first.
- The K runner normalises `¯` to `-` and collapses horizontal whitespace
  runs to one space (so `1 2` and `12` differ) before comparing expected and
  actual output.  Newlines remain significant (spaces adjacent to newlines
  are trimmed), so multiline output must match its line structure.  `t/run_tests` also checks stdout
  redirection to a regular file, K-mode variable `x`, removed workspace
  `)save`/`)load` commands (no `.gkws` file written), optional package loading (`'all'`,
  `GKAPLPATH`, absolute suffixless paths), `gkapl.runfile`/`⎕runfile`
  embedding, reload and recursion rejection, `⎕w`, and
  loading after renaming the project directory.
- `examples/gkapl/json.gkapl` demonstrates JSON null normalization and the gk
  dict API (`⎕json`/`0 ⎕json`, `⎕dict`/`⎕keys`/`⎕values`, indexed amend and
  deep paths); it prints `PASS json parse/build`.
- `examples/gkapl/ale.gkapl` ports arcfide's ALE line editor from its Dyalog
  `build-workspace.apls` to gkapl dfns in ~57 dense lines (original: 68 lines
  including header/workspace-save footer; file I/O via `⎕fl`/`⎕fwl`, regex
  helpers over `⎕re`, scripted input queue `∆inq` with gk stdin `0:""`
  fallback); `examples/gkapl/ale_cases.gkapl` holds the assertions/demo and
  prints `PASS ale line editor` when concatenated with `ale.gkapl` (also run
  by `examples/k/exampletests`).
- `examples/gkapl/yaml.gkapl` is a dense APL block-YAML tokenizer adapted
  from xelxebar/dayaml's Dyalog `Y.apln` using a whole-character mask
  pipeline; it runs its own Y.apln-derived regression suite and prints
  `PASS yaml tokenizer`.
- Example tests live in `examples/` and run with `./examples/k/exampletests`,
  which also runs `t/run_lib_tests`. The suite is local: SQL (14 cases),
  gkapldb (25), HKEX matching, JSON, YAML, ALE, `jthink.gkapl`,
  `aplthink.gkapl`, the serialization round-trip, and the Python embed
  (skipped when `python3` or numpy is absent). It does not call the
  network. `web.gkapl` is a hand-run demo.

## Benchmarks

See [`docs/BENCHMARK.md`](docs/BENCHMARK.md) for the current table and exact
commands.  Re-measured 2026-12-31 (in-process minimum of 5 runs; core gkapl
startup is about 64 ms including gk): `+/⍳10000000` 30.7 ms, scan 1M 1.0 ms,
grade 1M 4.4 ms, where 10M bits 20.7 ms, transpose 1000×1000 15.1 ms, each
over 10M 16.4 ms, dfn each 1M 5.3 ms, matmul 300×300 17.9 ms, axis sum
1000×1000 4.5 ms, and index-of 10M 357.7 ms (gk `?/`-bound).  The HKEX
matching engine benchmark (100–1600 orders) runs
at roughly 720–780 order inserts/s and 370–395 matches/s after the gkapl /
gkapldb fast-path fixes (about 2.3–2.7× faster than the initial APL
baseline); see the HKEX matching engine section in `docs/BENCHMARK.md`.

## Relationship to gk

Everything APL-specific here is ordinary K loaded into gk; you can read and
call the helpers directly (e.g. `gkapl.lex`, `gkapl.pe`, `gkapl.oprank`,
`gkapl.tralist`).  The REPL itself is K: `gkapl.k` uses gk's `0:""` (read
one stdin line) and `.` (evaluate a K string) inside a K loop, so input,
parsing, evaluation, the APL↔K mode switch and output all stay inside gk.
gk is a separate project and dependency.  `make install` bundles it as
`<runtime>/bin/gk`.  A source checkout runs `./bin/gk` in the project directory.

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
