# gkapl settings, display precision and gk basics

This document collects the knobs that control gkapl's output and the
underlying gk interpreter, including how to change display precision.
It complements [`SPEC.md`](SPEC.md) (language) and [`SKILL.md`](../contrib/skills/gkapl/SKILL.md)
(agent usage).

## 1. Display precision (`\p`)

gkapl formats numbers through gk's own number/print formatter (`$` and
`5:`), so the gk **print precision** setting directly controls displayed
precision of APL results, `⍕`, and `⎕←`.

In the gkapl REPL (APL or K mode) the gk commands `\p`, `\zc` and `\j`
are passed through to gk:

```text
      ○1              ⍝ default precision (gk default: 7 significant digits)
3.141593
      \p 4
      ○1
3.142
      \p 17
      ○1
3.141592653589793
      \p
17
      \p 7
```

Details:

- `\p n` sets print precision, clamped to `0..17`.  `∘` real values
  round-trip at `\p 17` (f64; f32 at 9).  `\p` with no argument prints the
  current value (gk prints it directly to stdout).
- The default at gk startup is **7**.  gkapl does not change it on load.
- Precision affects scalar/vector/matrix output of reals, `⍕`, `⎕←`, and
  gk `$`/`5:` formatting.  Integers are unaffected.
- Inside a gkapl script (non-interactive file), put gk system commands on
  their own lines; the loader passes `\p ...` through the same way:

  ```text
  \p 4
  ○1
  ```

- In K mode (toggled with a line containing just `\`) the same commands
  work, and `."\\p 4"` sets the same precision from K code.
- `⎕pp` (`⎕PP`) is that setting.  `⎕pp←4` does what `\p 4` does, and a
  bare `⎕pp` reads the value back, including after a later `\p` line.
  Startup is 7.  `\p 0` and `⎕pp←0` both select 17 (full precision).
  Values above 17 clamp to 17.  A negative or non-integer `⎕pp←` is a
  `DOMAIN ERROR`; indexed `⎕pp[i]←` is a `SYNTAX ERROR`.  The value is
  process-wide.  `⎕p` is print-and-pass, not precision.
- `⎕PW`, `⎕ML`, `⎕RL` are placeholders and do not affect behaviour.
  `⎕CT` is not supported: comparison is exact, a read is a `VALUE ERROR`,
  and an assignment is a `SYNTAX ERROR`.
- **Index origin is always 0, following gk; `⎕IO` is not supported.**
  Do not write `⎕IO←0`: any assignment to `⎕IO` is a syntax error (a bare
  `⎕IO` read only returns the fixed value `0`).  There is no 1-based mode.

### Other gk print settings

| command | default | meaning |
|---|---:|---|
| `\p n` / `⎕pp←n` | 7 | number print precision (`0` and `>17` mean 17) |
| `\zc n` | 0 | zero-clamp: print near-zero floats as `0.0` (uses `\zc`; query `\zc`) |
| `\j n` | 0 | indentation for gk JSON (`jk`/`kj`) text: n spaces per level |

These are gk settings, not APL variables.  They affect all K code running in
the same gk process (including the gkapl helper runtime).

## 2. Environment and launching

| variable | used by | purpose |
|---|---|---|
| `GK_VERSION` / `GK_SHA256` | files `GK_VERSION`, `GK_SHA256`; `scripts/bootstrap-gk.sh`, `Formula/gkapl.rb` | pinned upstream gk tag/version and tarball checksum (`v5.6.0`) |
| `GK_TARBALL` / `GK_URL` / `GK_CACHE` | `scripts/bootstrap-gk.sh` (binary and `--sources`), `examples/ffi`, `examples/python`, `make gk`, `make install`, `make dist` | local source tarball, download URL override, and pinned source/binary cache dir (default `${XDG_CACHE_HOME:-$HOME/.cache}/gkapl`) |
| `GKPATH` | gk | colon-separated load path for gk `\l` packages; gkapl neither sets nor needs it (its loader resolves its own directory) |
| `GKAPLPATH` | `load.k` | colon-separated extra directories searched by `⎕loadlib` / `gkapl.loadlib` after current script dir, CWD and `lib/` |
| `GKAPL_QUIET` | `gkapl.k` | if set, suppresses the REPL prompts (the `bin/gkapl` shim sets it automatically when piped stdin is not a terminal) |
| `GKAPL_RLWRAP` | `bin/gkapl` | set to `1` to run interactive terminals under `rlwrap` line editing when installed; empty/other values use raw gk input |
| `PATH` | shell | where the `gkapl` command is found; `make install` defaults to `$HOME/.local/bin/gkapl`. It does not choose gk. |

The `bin/gkapl` launcher is only a `/bin/sh` shim.  It resolves symlinks and
finds the runtime root (repo/`/opt/gkapl` layout via
`<launcher>/../gkapl.k`, or installed prefix layout via
`<prefix>/libexec/gkapl/gkapl.k`).  It handles `--help`, `--version`,
`--where` and `-` (stdin), runs the bundled `<runtime>/bin/gk`, sets
`GKAPL_QUIET` for piped input, wraps interactive sessions with `rlwrap` only
when `GKAPL_RLWRAP=1`, and runs `<runtime>/bin/gk -q <runtime>/gkapl.k -- "$@"`.
gkapl has one mode: `--debug` is not a launcher option and is passed on as
an ordinary argument (treated as a script name), and `GKAPL_DEBUG` is not
read.  Arguments after the script name are passed to the script unchanged.

To embed gkapl inside an existing gk process, load `load.k` from its
absolute path (`\l /path/to/gkapl/load.k`); the loader derives its runtime
root from its own path, so no directory name or `GKPATH` requirement
applies.


## 2.1 Single mode (memory and diagnostics)

gkapl has one runtime mode: `--debug` is passed on as an ordinary argument
(treated as a script name) and `GKAPL_DEBUG` is not read.

- gk statement records omit source/debug slots (index, statement lines,
  line/file numbers), so gk error output is just the error name
  (`DOMAIN ERROR`, `VALUE ERROR`, `SYNTAX ERROR`, ...).  Trap values and
  program results are unchanged.
- gkapl always prints lightweight error locations when available:
  `file:line:` plus the failing top-level statement (`  in: ...`), with no
  dfn source or caret frames.  Each dfn compiles directly to gk lambdas
  (the dyadic body on first use) and name-class changes resolve at runtime
  (`isfn`/`isopv`/`gcls`), so forward calls and reassignments between
  arrays, functions and operators work without recompilation.  After
  compiling each top-level statement, the temporary dfn compiler tables
  (`dfninner`, `dfnctx`, `dfnval`) are empty; an unused dyadic body keeps
  only its compact APL source until first call.  Function display shows the
  compiled gk lambdas (compiling the dyadic body on demand).  Classic workspace
  `)save`/`)load` are removed; they fail as ordinary APL syntax errors and
  never read or write `.gkws` files (see `docs/DESIGN.md`, performance over
  completeness).

gk itself is lighter: statement debug slots are always omitted and
statement filenames are interned once per unique path instead of copied per
statement; dictionaries start empty and grow on demand; the parser's
argument-tuple pool (`params[]`) allocates slots only to the actual
evaluation depth (reused across calls); and the unused `locals[]` pool (about
4 MB) is not allocated.  These gk changes are in
`patches/gk-stmt-buffers.patch`, `patches/gk-memory-debug.patch`,
`patches/gk-pools.patch` and `patches/gk-stderr.patch` (applied by
`scripts/bootstrap-gk.sh` and the Homebrew formula).  The stderr patch makes
`"/dev/stderr" 0:` write through the existing stderr stream, so redirected
diagnostics are appended rather than truncated or overwritten.

## 3. gk basics relevant to gkapl

### 3.1 Loading and namespaces

- `gkapl.k` dynamically loads `load.k` from its own directory; the directory
  name does not have to be `gkapl`.  Embedding uses an absolute `\l` path
  to `load.k`.
- **Standard library `std/` loads by default** (`prim.k`, `ops.k`, `ix.k`, `lex.k`,
  `registry.k`, `gk.k`, `assert.k`, `comp.k`, `run.k`, `script.k`,
  `builtins.k`, `crypto.k`, `re.k`, `sys.k`) into the `.k.gkapl` namespace.
  Optional packages live in `lib/<name>/<name>.gkapl` (with optional
  auto-loaded sibling `<name>.k`) and load explicitly: `⎕loadlib 'gkapldb'`,
  `'sql'`, `'dfns'`; `'std'`, `'utils'`, `'sys'`, `'builtins'`, `'crypto'`,
  `'re'` are already-loaded no-ops; `'lib'`/`'all'` loads all optional
  packages.  K mode: `gkapl.loadlib["gkapldb"]`.  Custom packages search
  current script dir (skipping the running script itself), CWD, `lib/`, then
  colon-separated `GKAPLPATH`, trying `<dir>/<name>/<name>.gkapl` then
  `<dir>/<name>.gkapl`.  `load.k` is
  idempotent and can be loaded at any time from a K process; run other
  scripts with `gkapl.runfile` / `⎕runfile`.  On the Linux reference host
  the full `load.k` standard-library load is ~60 ms in-process and a script
  run is ~85–90 ms wall including gk (see `docs/DESIGN.md`).
- Root namespace is `.k`; the APL layer lives in `.k.gkapl`; optional
  crypto lives in `.k.crypto` and gkapldb in `.k.gkapldb` after loading
  their lib modules:
  - APL global `x` is gk variable `gkapl.Vx` (mangled: `V` prefix, names
    are ASCII letters/digits with escapes; quad `⎕IO` resolves to the
    read-only `gkapl.sIO` stub (always 0; `⎕IO` is unsupported and has no
    settable origin).
  - Helper functions are `gkapl.lex`, `gkapl.pe`, `gkapl.runstr`,
    `gkapl.oprank`, `gkapl.tralist`, etc.
- From K mode you can inspect APL globals: type `\` then
  `gkapl.Vx`.
- `\d ns` changes the current namespace; avoid changing it inside the
  gkapl REPL because the APL layer expects to evaluate in the root scope.
- gk names cannot contain `_` (it is the drop verb); APL names containing
  `_`/`∆` are mangled by `gkapl.men`.

### 3.2 gk system commands

| command | effect | available in gkapl REPL? |
|---|---|---|
| `\p n` | set print precision (`\p` queries) | yes (passed through) |
| `\zc n` | zero-clamp near-zero floats | yes (passed through) |
| `\j n` | JSON indentation for `jk`/`kj` | yes (passed through) |
| `\l file` | load gk script/package (searches `GKPATH`) | use plain gk or load a K helper; APL-side use `⎕loadlib` |
| `\t expr` | time a K expression | use plain gk or a gk helper |
| `\d ns` | change namespace | not recommended in gkapl |
| `\v` / `\V` | list variables | use plain gk |
| `\e n` | error debug flag | use plain gk |
| `\\` | exit gk | `)OFF` / `)\off` / `\\` in gkapl |

A line containing **only** `\` in gkapl toggles APL ↔ K mode (like q/k);
`\p ...`, `\zc ...`, `\j ...` are intercepted as gk settings commands in
either mode.  Other gk commands can be run in plain gk or through K mode
helpers.

### 3.3 gk command line

```text
gk [-q] [-i PORT] [-f PORT] [script] [-- args...]
```

- `-q` suppresses the gk banner.
- `-i PORT` / `-f PORT` start an IPC listener.
- The first non-flag token is the script; later tokens become user arguments
  in `.z.i`; `--` ends flag parsing (this is how `bin/gkapl script.gkapl`
  passes the file to `gkapl.k` via `.z.i`).
- Exit status: `\\` / EOF exit 0; `exit n` exits n; a script that cannot be
  opened or input ending in an open error console exits 1.

### 3.4 `.z` system dictionary

`.z` is available in K code (also in K mode):

| key | contents |
|---|---|
| `.z.i` | command-line user arguments (list of strings; `bin/gkapl` passes the script path here; also exposed in APL as `⎕arg`) |
| `.z.filepath` | path of the currently executing script |
| `.z.h` | host name |
| `.z.P` | process id |
| `.z.t` | timestamp |
| `.z.T` | time |
| `.z.f` | file |
| `.z.w` | IPC handle |

### 3.5 gk values and formatting

- gk numeric atoms are i32, i64 (`5j`), f32, f64 (`2.5`); APL literals
  compile to i64 integers and f64 reals.  i32/i64 arithmetic wraps.
- `$x` gives a printable string for a scalar (vectors give a list of
  per-item strings); `5:x` is gk's printable form and uses `\p` precision.
  gkapl's formatter (`fmtval` in `std/run.k`) uses `$'`/`$` and converts `-` to
  APL high minus `¯` and `¯0` to `0`.
- `jk`/`kj` convert to/from JSON (K only; indentation set with `\j n`).
- `\p` precision changes are process-wide in gk.

## 4. Quick reference

```sh
# precision in an interactive or piped APL session
printf '\\p 4\n○1\n' | gkapl          # -> 3.142 (plus prompt-free output)
printf '⎕pp←4\n○1\n⎕pp\n' | gkapl     # -> 3.142 / 4
# settings inside a script
cat > s.gkapl <<'APL'
\p 5
○1
APL
gkapl s.gkapl                          # -> 3.1416

# K mode (enter a line with just \)
#   gkapl.Vx     → value of APL variable x
#   \p 17        → full f64 precision
#   . "\\p 4"    → set precision from K
```

See [`SKILL.md`](../contrib/skills/gkapl/SKILL.md) for the agent-oriented short version and
[`BENCHMARK.md`](BENCHMARK.md) for performance notes.
