# Project layout and K / gkapl conventions

gkapl is an APL implementation hosted on gk (K).  Source files use two
languages deliberately: **`.k` is the host/runtime layer**, and **`.gkapl` is
the APL user layer**.  The extension of a file tells which layer it belongs to;
directories tell when it is loaded.

```
gkapl.k, load.k      K bootstrap/loader
std/*.k             K kernel (default loaded; includes gk.k and assert.k)
lib/*.k             optional K backends
apl/lib/*.gkapl     optional APL libraries
examples/gkapl/*.gkapl  APL demos and standalone APL tests
examples/k/*.k      K benchmarks, case runner/fixtures (plus shell runners)
examples/data/*     data and benchmark assets
t/                  core K test runner and fixtures
```

## Where `.k` (gk/K) is used

Use `.k` only for code that must run before the APL runtime exists, talks to
gk directly, or is host-side tooling:

| Area | Files |
|---|---|
| Bootstrap / REPL / loader | `gkapl.k`, `load.k` |
| Default-loaded APL runtime kernel | `std/tab.k`, `std/lex.k`, `std/prim.k`, `std/gk.k`, `std/ops.k`, `std/comp.k`, `std/run.k`, `std/ws.k`, `std/script.k` |
| Core gk bridge (`⎕0`–`⎕6`, `⎕8`, `⎕gk`, `cvec`, `shq`, `jl`) | `std/gk.k` |
| Default system layers | `std/builtins.k`, `std/crypto.k`, `std/re.k`, `std/sys.k` |
| Optional K backends | `lib/gkapldb.k`, `lib/sql.k` |
| K benchmarks / K test harnesses | `examples/k/*_bench.k`, `examples/k/exampletests*`, `examples/k/*_cases.k` |
| Host test runners and test fixture tables | `t/run_tests.k`, `t/cases*.k`, `t/lib/run_tests.k`, `t/lib/cases.k`, `examples/k/exampletests.k`, `examples/k/sql_cases.k`, `examples/k/gkapldb_cases.k` |

Rules for `.k`:

- Kernel files implement the APL language (`std/`) or expose gk facilities via
  `Q<name>` K function pairs / module namespaces (`lib/`).
- An optional module `foo` may have a K backend `lib/foo.k`; if it needs an
  APL-facing API, expose it through `apl/lib/foo.gkapl` instead of embedding APL
  source in the K file.
- Test fixture files (`*_cases.k`) contain K tables of APL snippets for the K
  test runner.  They are the only `.k` files that embed APL source strings; new
  standalone APL tests should be `.gkapl` scripts using `⎕assert`.
- Prefer gk builtins to shelling out; K files stay usable on their own.

## Where `.gkapl` (APL) is used

Use `.gkapl` for everything an APL user reads, imports, or runs:

| Area | Files |
|---|---|
| Native assertion system function | `std/assert.k` (`⎕assert` + `assert` alias) |
| Optional APL libraries | `apl/lib/dfns.gkapl`, `apl/lib/gkapldb.gkapl` |
| APL demos and standalone APL tests | `examples/gkapl/*.gkapl` (`hkex_matching`, `gkapldb`, `sql`, `web`, `cloc`, `aplutils`, `serialization`, `ipcdb_*`, ...) |

Rules for `.gkapl`:

- Write traditional APL: dfns/trains, `name←expr` for assignment, `⎕← expr`
  for explicit output (the display formatter prints APL values), `⍝` for
  comments, lowercase quad names (`⎕loadlib`, `⎕csv`, `⎕sql`, `⎕w`, ...).
  Do not use K syntax (`:`, `[a;b]` calls, `\n` statements, K `0:` verbs).
- Do not embed K programs.  Use the APL wrappers (`gdb_*`, `⎕csv`, `⎕http`,
  `⎕w`, ...) from `apl/lib/*.gkapl`/`std/gk.k`.  `⎕gk` is reserved for documented
  gk-interop bridge (`apl/lib/dfns.gkapl` newline constant) and interop demos
  (`examples/gkapl/serialization.gkapl`).
- Optional libraries pair with a same-stem K backend when needed:
  `lib/gkapldb.k` (K core/namespace) + `apl/lib/gkapldb.gkapl` (APL `gdb_*`
  wrappers).  A plain APL library such as `apl/lib/dfns.gkapl` needs no backend.
- `std/` is loaded by default and must not depend on optional `lib/` modules.
  `lib/` is loaded only via `⎕loadlib 'name'` (or `gkapl.loadlib["name"]`).

## Loading model

`load.k` is idempotent and defines the single search/resolve path:

1. `std/` files are loaded automatically: the K kernel (`std/*.k`, including
   the core bridge `std/gk.k` and native `std/assert.k`).
2. `lib/` K backends and `apl/lib/` APL libraries are optional and manual.
   Built-in optional module names are `gkapldb`, `sql`, `dfns`, plus
   `lib`/`all` to load every optional module.  `builtins`, `crypto`, `re`,
   `sys`, `std` and `utils` are already loaded and act as no-ops.
3. Custom library names resolve through: absolute path, current script
   directory, working directory, package `lib/`, then `GKAPLPATH`.
4. `.gkapl` scripts run through `runfile`/`⎕runfile`/`bin/gkapl`; `std/script.k`
   handles chunking and passes gk directives (`\p`, `\zc`, `\j`) through.

## Tests and examples

- `./t/run_tests` — core APL runtime cases (`t/cases*.k` fixtures).
- `./t/lib/run_tests` — optional lib cases (`t/lib/cases.k` fixtures).
- `./examples/k/exampletests` — example tests; K-driven SQL/gkapldb cases plus
  standalone `.gkapl` tests (`hkex_matching_cases.gkapl`, `web_cases.gkapl`)
  and example demos.
- New APL regression cases go into the appropriate `*_cases.k` fixture when
  they are literal APL snippets; new feature demos/examples go in
  `examples/gkapl/<name>.gkapl` and emit output with `⎕←`.  K-only benchmarks
  and the K example-case runner live in `examples/k/`; data assets live in
  `examples/data/`.

## Naming

- `.k`: implementation/module names are lowercase; optional backend stem
  matches the `⎕loadlib` module name; test fixtures end in `_cases.k` or
  `cases*.k`.
- `.gkapl`: library names and example names are lowercase; APL wrappers use
  module prefixes (`gdb_*`) as documented in `apl/lib/gkapldb.gkapl`.
- One module, one backend (`.k`) and one APL API (`.gkapl`) where applicable.
