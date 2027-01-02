# Project layout and K / gkapl conventions

gkapl is an APL implementation hosted on gk (K).  Source files use two
languages deliberately: **`.k` is the host/runtime layer**, and **`.gkapl` is
the APL user layer**.  The extension of a file tells which layer it belongs to;
directories tell when it is loaded.

```
gkapl.k, load.k         K bootstrap/loader
Makefile, install.sh    BSD/GNU make install/uninstall/dist and CLI wrapper
VERSION                 gkapl version (1.0.0)
GK_VERSION, GK_SHA256   pinned upstream gk version/checksum (make install stamps COMMIT)
scripts/                bootstrap-gk.sh (pinned gk source/binary cache), commit.sh (7-char hash), make-dist.sh
std/*.k                 K kernel (default loaded; includes gk.k and assert.k)
lib/<pkg>/              optional APL packages (manual ⎕loadlib, not default)
  dfns/dfns.gkapl       pure APL package
  gkapldb/
    gkapldb.gkapl       APL package entry (gdb_* surface)
    gkapldb.k           K backend, auto-loaded with the package
  sql/
    sql.gkapl           package entry (documents public ⎕sql API)
    sql.k               K backend, auto-loaded with the package
examples/gkapl/*.gkapl  APL demos and standalone APL tests
examples/k/*.k          K benchmarks, case runner/fixtures, nsl f.k/tick.k/r.k/h.k
examples/data/*         data and benchmark assets
examples/ffi/           C extension loaded from APL (⎕ffi)
examples/python/        Python embed (libgkapl.so), raw gk binary IPC (kipc.py), tick.py
examples/db/            gkapl rewrite of the nsl tick replica
contrib/espanso/gkapl.yaml  espanso input config (see docs/KEYBOARD.md)
t/                      core K test runner and fixtures
```

Every library under `lib/` is an **APL package**: the public entry is
`lib/<name>/<name>.gkapl`.  If a sibling `lib/<name>/<name>.k` exists, the
loader runs it automatically after the APL entry, so a package can be pure
APL (`dfns`) or APL+K (`gkapldb`, `sql`).  K-only infrastructure still ships a
`.gkapl` entry (possibly just comments documenting the public system
functions), keeping the external interface uniform.

## Where `.k` (gk/K) is used

Use `.k` only for code that must run before the APL runtime exists, talks to
gk directly, or is host-side tooling:

| Area | Files |
|---|---|
| Bootstrap / REPL / loader | `gkapl.k`, `load.k` |
| Default-loaded APL runtime kernel | `std/prim.k`, `std/ops.k`, `std/ix.k`, `std/lex.k`, `std/registry.k`, `std/gk.k`, `std/comp.k`, `std/run.k` |
| Core gk bridge (`⎕0`–`⎕6`, `⎕8`, `⎕gk`, `cvec`, `shq`, `jl`) | `std/gk.k` |
| Default system layers | `std/builtins.k`, `std/crypto.k`, `std/re.k`, `std/sys.k` |
| Optional K backends | `lib/gkapldb/gkapldb.k`, `lib/sql/sql.k` |
| K benchmarks / K test harnesses | `examples/k/*_bench.k`, `examples/k/exampletests*`, `examples/k/*_cases.k`, `examples/k/f.k`, `examples/k/tick.k`, `examples/k/r.k`, `examples/k/h.k` |
| Host test runners and test fixture tables | `t/harness.k`, `t/run_tests.k`, `t/cases*.k`, `t/run_lib_tests.k`, `t/cases_lib.k`, `examples/k/exampletests.k`, `examples/k/sql_cases.k`, `examples/k/gkapldb_cases.k` |

Rules for `.k`:

- Kernel files implement the APL language (`std/`) or expose gk facilities via
  `Q<name>` K function pairs / module namespaces (`lib/`).
- Optional packages pair `<name>.k` with `<name>.gkapl` in the same folder.
  The K backend uses top-level `::` definitions so it persists when loaded
  from APL/loader function frames.  Avoid `\d` directives inside K backends:
  dot-eval inside a loader function breaks lambda namespace capture.  Backends
  that own a namespace are loaded by a namespace-local loader stub in
  `load.k` (`.k.crypto.libk`, `.k.gkapldb.libk`); default backends load
  through `.k.gkapl.gkloadk`.
- Test fixture files (`*_cases.k`) contain K tables of APL snippets for the K
  test runner.  They are the only `.k` files that embed APL source strings; new
  standalone APL tests should be `.gkapl` scripts using `⎕assert`.
- Prefer gk builtins to shelling out; K files stay usable on their own.
- Keep K bodies terse and horizontal: one line per definition where possible,
  no throwaway temporaries, no boilerplate.  Hot helpers taking large
  vectors/table dicts stay local-free; the first local assignment in a K
  function copies the borrowed argument in gk.  Use bracket-called helpers
  and vector/scatter expressions instead of loops.

## Where `.gkapl` (APL) is used

Use `.gkapl` for everything an APL user reads, imports, or runs:

| Area | Files |
|---|---|
| Native assertion system function | `std/assert.k` (`⎕assert` + `assert` alias) |
| Optional APL packages | `lib/dfns/dfns.gkapl`, `lib/gkapldb/gkapldb.gkapl`, `lib/sql/sql.gkapl` |
| APL demos and standalone APL tests | `examples/gkapl/*.gkapl` (`hkex_matching`, `gkapldb`, `sql`, `web`, `cloc`, `aplutils`, `serialization`, `yaml`, `ipcdb_*`, ...) |

Rules for `.gkapl`:

- Write traditional APL: dfns/trains, `name←expr` for assignment, `⎕← expr`
  for explicit output (the display formatter prints APL values), `⍝` for
  comments, lowercase quad names (`⎕loadlib`, `⎕csv`, `⎕sql`, `⎕kb`, ...).
  Do not use K syntax (`:`, `[a;b]` calls, `\n` statements, K `0:` verbs).
- Do not embed K programs.  Use the APL wrappers (`gdb_*`, `⎕csv`, `⎕http`,
  `⎕kb`, ...) from `lib/*/*.gkapl`/`std/gk.k`.  `⎕gk` is reserved for
  documented gk-interop bridge (`lib/dfns/dfns.gkapl` newline constant) and
  interop demos (`examples/gkapl/serialization.gkapl`).
- Every optional package exposes an APL entry `<name>/<name>.gkapl`; a pure
  APL package such as `dfns` needs no backend.  An APL+K package keeps its
  public API in `<name>.gkapl` and implementation internals in the sibling
  `<name>.k` (for example `gkapldb.gkapl` defines `gdb_*` over `.k.gkapldb`).
- `std/` is loaded by default and must not depend on optional `lib/` packages.
  `lib/` packages load only via `⎕loadlib 'name'` (or `gkapl.loadlib["name"]`).

## Loading model

`load.k` is idempotent and defines the single search/resolve path:

1. `std/` files are loaded automatically: the K kernel (`std/*.k`, including
   the core bridge `std/gk.k` and native `std/assert.k`).
2. `lib/` packages are optional and manual, loaded through their APL entry.
   Built-in package names are `dfns`, `gkapldb`, `sql`, plus `lib`/`all` to
   load every optional package.  `builtins`, `crypto`, `re`, `sys`, `std`,
   `utils` is already loaded and acts as a no-op.
3. Package resolution tries each search directory for
   `<dir>/<name>/<name>.gkapl` (package folder) first, then
   `<dir>/<name>.gkapl` (single-file package).  Search order: package `lib/`
   first (standard packages take precedence over same-named loose files),
   current script directory (skipping the currently running script itself),
   working directory, then colon-separated `GKAPLPATH`.  A name ending in
   `.gkapl` is treated as an explicit absolute or script/CWD relative file
   path and used directly.
4. After loading `<base>.gkapl`, the loader auto-loads the sibling
   `<base>.k` when it exists.  APL+K packages rely on this: the APL wrapper
   entry runs first, then the K backend defines its namespace and glue
   (e.g. `gkapldb.gkapl` defines `gdb_*`; `gkapldb.k` defines `.k.gkapldb`
   and its formatting hook `.k.gkapl.dstrip`).
5. `.gkapl` scripts run through `runfile`/`⎕runfile`/`bin/gkapl`; `std/script.k`
   handles chunking and passes gk directives (`\p`, `\zc`, `\j`) through.

## Tests and examples

- `./t/run_tests` — core APL runtime cases (`t/cases*.k` fixtures, 747 cases
  plus shell checks).
- `./t/run_lib_tests` — optional package cases (`t/cases_lib.k`, 63 cases).
- All runners share `t/harness.k`: it normalizes `¯` and horizontal
  whitespace, keeps newlines significant, reports failures and returns the bad
  count as the exit status.
- `./examples/k/exampletests` — local example tests: SQL/gkapldb cases,
  HKEX, JSON, YAML, ALE, `jthink.gkapl`, `aplthink.gkapl`, serialization,
  and the Python embed (skipped when `python3` or numpy is absent).
  No outbound HTTP or WebSocket. `web.gkapl` is not in this runner.
- New APL regression cases go into the appropriate `*_cases.k` fixture when
  they are literal APL snippets; new feature demos/examples go in
  `examples/gkapl/<name>.gkapl` and emit output with `⎕←`.  K-only benchmarks
  and the K example-case runner live in `examples/k/`; data assets live in
  `examples/data/`.

## Adding primitives, operators and system functions

- **Primitive**: implement the monadic/dyadic K helpers in `std/prim.k` (or
  reuse existing ones) and add one row to the single `regr` table in
  `std/registry.k` with the shape
  `(name; `fn; glyph; aliases; (monadic;dyadic[;axis-mon;axis-dy]); props)`.
  The implementation list contains helper names (symbols), which become the
  `f<name>` global and, when allowed by the `il` mask (`1` monadic, `2`
  dyadic, `3` both), the compiler's direct `inlm`/`inld` calls.  Optional
  props are `inv` self-inverse, `di` dyadic power-inverse, `si` scan
  inverse, `rid` reduce identity, `rf`/`rr`/`sf` fast reduce/row-reduce/scan
  handlers, `e` fast elementwise each, and `role` `plus`/`times` native
  matrix-product path.  `regbuild[]` derives `gdt` (dense codepoint glyph
  table), `dfnglyph`, `f<name>` globals, `inlm`/`inld`, operator dispatch
  and reduce/scan/each lookups directly from those rows.
- **Operator**: implement its constructor `op<name>` in `std/ops.k` and add
  one row to `regr` with the shape `(name; `op; glyph; aliases; constructor;
  mode; properties)` (constructor name, mode `post` for `c[base]`, `arg` for
  `c[base;operand]`, or `jot`, plus optional `dy` value-left handler and
  `bare` bare-operator pair name).  The compiler dispatches from `opreg`,
  `opdy`, `opbare` and `oplead`.
- **System function**: define `Q<lowercase-name>::pair` in `std/sys.k` (or a
  package backend); `⎕name` resolves case-insensitively to that global.  The
  gk reserved builtins in `std/builtins.k` are exposed directly as `.r`
  verb pairs generated from their single `brl` name list.
- Keep `docs/SPEC.md` and tests in step with new language surface.

## Design principle

Symbol first; short first (terse, ATW: performance, simplicity and
correctness are byproducts); fixed boundaries -- GNU APL plus dfns for the
language, unmodified gk for the runtime.  Performance work belongs in
compilation/lowering toward gk and in thin calls to gk builtins; aggressive
compile-time lowering and simple JIT-style staging are fine, and the runtime
carries no cache layer or mutable dispatch state.  gkapl has one mode: dfns
compile directly to gk lambdas on first call per valence and the temporary compiler tables are dropped
after each top-level statement; errors always print lightweight locations
(`file:line:` and the top-level `in: <statement>`, no dfn frames of its own;
unmodified gk prints its own source line/caret for gk diagnostics); `--debug` is passed on as an ordinary argument and `GKAPL_DEBUG` is
not read; `)save`/`)load` stay removed (short over complete).  See
[`docs/DESIGN.md`](DESIGN.md) for the full statement and the decision rule
for runtime fast paths.

## Naming

- `.k`: implementation/module names are lowercase; optional backend stem
  matches the package name (`lib/gkapldb/gkapldb.k`); test fixtures end in
  `_cases.k` or `cases*.k`.
- `.gkapl`: package and example names are lowercase; APL wrappers use module
  prefixes (`gdb_*`) as documented in `lib/gkapldb/gkapldb.gkapl`.
- One package folder per optional module: `<name>/<name>.gkapl` plus optional
  `<name>/<name>.k`.
