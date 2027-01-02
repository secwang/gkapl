# gkapl — an APL symbol layer on gk (K)

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[github.com/secwang/gkapl](https://github.com/secwang/gkapl)

**Version 1.0.0** (main/trunk; no tagged releases).  `gkapl --version` prints
`gkapl 1.0.0` and the pinned gk version (`GK_VERSION`, v5.6.0); `gkapl --rev`
prints the 7-char GitHub-style commit hash (git in a checkout, else the
`COMMIT` stamp written at install time).

gkapl is a small APL implementation written in K
([gk](https://github.com/cmh25/gk)).  Loader, REPL, lexer,
compiler, primitives, operators, dfns, trains and tests are all K; the
POSIX `/bin/sh` launchers (`bin/gkapl`, `t/run_tests`, `t/run_lib_tests`,
`examples/k/exampletests`) are only shims around the bundled `bin/gk`.
gk itself stays completely exposed as K.

Design: **symbol first** (APL glyphs are the surface), **short first**
(terse, horizontal code; performance, simplicity and correctness are
byproducts), and fixed boundaries: GNU APL plus Dyalog-style dfns for the
language, unmodified gk for the runtime.  See
[`docs/DESIGN.md`](docs/DESIGN.md).

- GNU APL is the semantic baseline for glyphs, primitives, operators, axis
  rules, high minus `¯`, numeric vectors and output format.  Index origin is
  always 0; `⎕IO` is read-only (`0`) and `⎕IO←...` is a syntax error.
- Dyalog-style dfns (`{⍺ ⍵}`, guards, `∇`, `⍺⍺`/`⍵⍵`, nested/local dfns,
  branch arrows), tacit trains and a pragmatic scalar/array model are
  supported.  Classic tradfns, namespaces and workspace `)save`/`)load` are
  deliberately out of scope.
- The language core needs only gk and `/bin/sh`.  The default runtime's only
  external utility is `curl`, for `⎕http`/`⎕curl`/`⎕ws`; time and workspace
  bytes use gk's own values.  Optional persistence packages use POSIX `mkdir`.

## Documentation

| document | contents |
|---|---|
| [`docs/SPEC.md`](docs/SPEC.md) | full language reference: syntax, types, dfns, trains, primitives, system functions, errors, differences from GNU APL / Dyalog |
| [`docs/DESIGN.md`](docs/DESIGN.md) | design principles, positioning, performance principles, boundaries and module map |
| [`docs/CONVENTIONS.md`](docs/CONVENTIONS.md) | `.k` vs `.gkapl` boundary, module layout, registry, loading and test conventions |
| [`docs/GK.md`](docs/GK.md) | gk runtime notes and quirks |
| [`docs/SETTINGS.md`](docs/SETTINGS.md) | display precision (`\p`/`⎕pp`), environment, paths, namespaces |
| [`docs/KEYBOARD.md`](docs/KEYBOARD.md) | `⎕kb` keyboard chart and espanso input snippets |
| [`docs/BENCHMARK.md`](docs/BENCHMARK.md) | benchmark method and current-host results: startup, primitives, gkapldb, HKEX, DuckDB |
| [`contrib/skills/gkapl/SKILL.md`](contrib/skills/gkapl/SKILL.md) | agent-first usage guide for writing/running/testing APL |
| [`contrib/skills/gk/SKILL.md`](contrib/skills/gk/SKILL.md) | gk language/build/I/O notes |

## Requirements and installation

- **gk** — `make gk` fetches the pinned upstream source tarball from
  [github.com/cmh25/gk](https://github.com/cmh25/gk), builds and
  installs `bin/gk` (ignored by git).  A
  checkout runs that binary; `make install` bundles it in the runtime.
- A POSIX `/bin/sh`.

```sh
make gk                              # pinned gk -> bin/gk
./bin/gkapl                          # interactive APL REPL
./bin/gkapl script.gkapl             # run a script
printf '2 3⍴⍳6\n' | ./bin/gkapl      # pipe mode (auto-quiet)
./t/run_tests                        # 747 core cases + shell checks
./t/run_lib_tests                    # 63 optional-package cases
./examples/k/exampletests            # library, SQL, DB, examples, IPC tests
```

Installation is a single command plus a private runtime tree:

```sh
make install                         # default PREFIX=$HOME/.local
make install PREFIX="$HOME"          # ~/bin/gkapl, ~/libexec/gkapl
make install PREFIX=/usr/local       # or PREFIX=/usr/local DESTDIR=/tmp/stage
make uninstall PREFIX="$HOME/.local"
```

Layout: `$PREFIX/bin/gkapl` is the only command on `PATH`;
`$PREFIX/libexec/gkapl/` holds `gkapl.k`, `load.k`, `VERSION`, `COMMIT`
(7-char git hash), `GK_VERSION`, `GK_SHA256`, `std/`, `lib/`,
`contrib/skills/` and the bundled `bin/gk`.  `make install` stamps `COMMIT`
from git, or fetches the latest commit once from GitHub when the source tree
has no `.git`; `make install COMMIT=<hash>` overrides it.  On macOS the
repository's
Homebrew formula (`Formula/gkapl.rb`) builds gk from the pinned resource.
`make dist` makes a self-contained `dist/gkapl-<commit>-<os>-<arch>.tar.gz`.
`GK_TARBALL`/`GK_URL`/`GK_CACHE` override the source fetch and cache.

Command line:

```sh
gkapl                    # interactive APL REPL
gkapl script.gkapl       # run an APL script
gkapl -                  # read APL from stdin
gkapl --help | --version | --rev | --where
```

`bin/gkapl` resolves symlinks and locates the runtime beside itself
(`<runtime>/gkapl.k` or an installed `libexec/gkapl/`) and requires its
`<runtime>/bin/gk`.  It never selects a different gk or gkapl through an
environment variable.  `--debug` is not a launcher option; it is passed to
the script as an ordinary argument.

## REPL, scripts and embedding

- Prompt is six spaces; a multi-line dfn continues with six spaces plus
  `..` until quotes/braces balance.  Blank lines are ignored, three
  consecutive empty reads act as EOF, and `)off`/`)OFF`/`\\` exit.
  Prompts are suppressed automatically for pipes and scripts.
- A line containing only `\` toggles to **K mode** (`k) `); another `\`
  returns.  K lines evaluate in the same gk process and print with gk `5:`;
  a leading `name:...` assignment is made global.  APL globals are in the
  `gkapl` namespace (`gkapl.V<name>` from K).
- Error messages go to stderr as APL error names; script/pipe runs stop on
  first error and exit nonzero.  Script diagnostics include `file:line:` and
  `  in: <top-level statement>` at the APL layer (unmodified gk prints its own
  source line and caret for gk diagnostics).  `⎕exit n`
  controls the exit status.
- A leading `#!` line is skipped while line numbers still count it, so
  `#!/usr/bin/env gkapl` scripts work directly.  `\p n`, `\zc n` and `\j n`
  are passed to gk; `⎕pp` is the same precision setting.
- `load.k` is idempotent and location independent: embed with
  `\l /path/to/load.k`, then `gkapl.runfile[path]` / `⎕runfile 'path'` or
  `gkapl.runstr[source]`.  Reloading preserves APL state.
- Optional packages load with `⎕loadlib 'name'` (K:
  `gkapl.loadlib["name"]`).  Built-ins are `dfns`, `gkapldb`, `sql`;
  `lib`/`all` load all; `std`/`utils`/`sys`/`builtins`/`crypto`/`re` are
  loaded no-ops.  Resolution tries `lib/<name>/<name>.gkapl`, script
  directory, CWD and colon-separated `GKAPLPATH`, with
  `<dir>/<name>/<name>.gkapl` before `<dir>/<name>.gkapl`; a sibling
  `<base>.k` backend loads automatically after `<base>.gkapl`.
- Python embedding: `examples/python` builds gitignored `libgkapl.so` from
  the pinned gk sources (`make -C examples/python`); `call.py` implements
  J-style `do`/`dor`/`script`/`getr`/`get`/`set` (numpy arrays).  Other
  examples speak gk's binary IPC directly (`kipc.py`, `gkaplipc.py`).

## Standard library and optional packages

`std/` is the APL runtime loaded by default:

| file | role |
|---|---|
| `prim.k` | primitive helpers, array/math/format/display/enclose/take/drop/decode/encode |
| `ops.k` | operators, reduce/scan/each, rank, inner/outer, trains, At, Key, Stencil |
| `ix.k` | bracket indexing, indexed/modified assignment, dict key encoding |
| `lex.k` | UTF-8 APL lexer and literal scanning |
| `registry.k` | one declaration table per primitive/operator; `regbuild` derives glyph tables, dispatch, fast handlers and `f<name>` pair globals |
| `gk.k` | gk `0:`..`8:` bridge, `⎕ffi`, `⎕gk`, UTF-8 conversion, shell quote/join helpers |
| `assert.k` | `⎕assert` and `assert` |
| `comp.k` | recursive-descent parser and direct gk emitter: expressions, assignments, dfns, trains, operators, runtime class checks |
| `run.k` | statement runner, error formatting, APL display |
| `script.k` | script chunking, `runfile`/`⎕runfile`, gk directives and minilanguage lines |
| `builtins.k` | direct `.r` verb pairs for reserved gk builtins as `⎕<name>` |
| `crypto.k` | pure-K Keccak-256, secp256k1, ECDSA, Hyperliquid EIP-712 signing |
| `re.k` | pure-K regex NFA matcher (`⎕re`/`⎕regex`) |
| `sys.k` | files, shell, lazy curl HTTP/WS, JSON/CSV, time, keyboard chart, strings, timer, IPC, crypto wrappers |

Optional `lib/` packages (not loaded by default):

- `dfns` — classic Dyalog dfns: `birthday`, `days`, `date`, `easter`,
  `timestamp`, `cal`, `cmpx`, and boxed `display`/`displays`/`displayr`.
- `gkapldb` — `.k.gkapldb` table engine and APL `gdb_*` wrappers: typed
  tables, select/exec/update/delete/insert, joins, as-of and window joins,
  persistence and partitions, q-style date/time/timestamp helpers.
- `sql` — SQL parser/executor over typed gk tables, with `⎕sql`,
  `⎕sqlsave`, `⎕sqlload`, `⎕sqlpart`, `⎕sqltabs`.

See `docs/SPEC.md` and `docs/CONVENTIONS.md` for the full language and
repository conventions.

## Language at a glance

```apl
x←1 2 3                       ⍝ assignment (quiet)
2 3⍴⍳6  x[0 2]  x[2]←99      ⍝ reshape, indexing (origin 0), indexed assign
+/⍳5  +\⍳5  +⌿m  +/[1]m       ⍝ reduce, scan, axis
-¨1 2 3  {⍵+1}¨1 2 3         ⍝ each
2 {⍺+⍵} 3                     ⍝ dyadic dfn
{⍵≤1:1 ⋄ ⍵×∇⍵-1} 6            ⍝ guards and recursion
+{⍺⍺/⍵}1 2 3  mean←+/÷≢      ⍝ dfn operator and tacit fork
{≢⍵}⌸'mississippi'            ⍝ Key
{+/,⍵}⌺3 3⊢3 3⍴⍳9            ⍝ Stencil
(+\⍣¯1) 1 3 6 10              ⍝ Power inverse
N←⎕json 'null'                ⍝ JSON null ≡ ⍬; N differs from ⍬ at output
d←⎕dict ⍬ ⋄ d['a']←1          ⍝ gk dict
```

Numbers are i64 integers and f64 reals; complex (`J`), bignums and rationals
are rejected/not implemented.  Nested arrays use gk's native lists; `⊂`/`⊃`
are box approximations (documented in `docs/SPEC.md`).  See the agent skill
for pitfalls, error behavior, display rules and testing workflow.

## Tests and benchmarks

```sh
./t/run_tests          # core: passed 747/747 + shell checks
./t/run_lib_tests      # optional packages: 63/63
./examples/k/exampletests  # SQL/gkapldb cases, HKEX, JSON, YAML, ALE, IPC, ...
```

Core cases are in `t/cases.k`, `t/cases_tacit.k`, `t/cases_new.k`; optional
package cases in `t/cases_lib.k`; SQL/gkapldb example cases in
`examples/k/sql_cases.k` and `examples/k/gkapldb_cases.k`.  All runners share
`t/harness.k`, which normalizes `¯` to `-` and collapses horizontal
whitespace while keeping newlines significant.  `exampletests` does not make
outbound requests; `examples/gkapl/web.gkapl` is a hand-run demo.

Performance is measured on demand and recorded in `docs/BENCHMARK.md` (design
rationale lives in `docs/DESIGN.md`): `./bin/gk -q examples/k/gkapldb_bench.k`,
`./examples/k/bench_compare.sh` (needs DuckDB), `./examples/k/hkex_matching_bench.k`.

## Relationship to gk and license

Everything APL-specific is K loaded into gk; helpers such as `gkapl.lex`,
`gkapl.pe`, `gkapl.runstr`, `gkapl.oprank` and `gkapl.tralist` are ordinary
readable K.  [gk](https://github.com/cmh25/gk) is a separate MIT-licensed
project by CMH25 (Charles Hall) and is pinned in `GK_VERSION`/`GK_SHA256`
and built unmodified by `scripts/bootstrap-gk.sh` and the Homebrew formula.

gkapl is released under the **MIT License** (`LICENSE`, Copyright (c) 2026
Sec Wang).  It is an independent implementation of APL notation and a subset
of GNU APL / Dyalog APL semantics from scratch in K; no GNU APL or Dyalog
source is included.  APL glyphs, syntax and documented primitive behavior are
treated as a language interface.
