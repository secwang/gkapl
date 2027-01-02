---
name: gkapl
description: Run, write, or test APL with gkapl — a GNU APL-compatible APL symbol layer implemented in K on gk. Use when the user mentions APL, GNU APL, Dyalog dfns, tacit trains, array programming in APL, gkapl, or asks to evaluate APL expressions/scripts with this project.
---

# gkapl — agent skill

gkapl is a lightweight APL implementation built on **gk (K)**.  It is an
independent MIT-licensed project; the implementation, loader, REPL and tests
are pure K, with only tiny `/bin/sh` launchers to run the runtime's bundled
`gk`.  `gkapl --version` prints `gkapl 1.0.0` and the gk version; `gkapl --rev` prints the 7-char commit hash (main/trunk; no tagged releases).

Use this skill whenever you need to execute APL code, translate APL examples,
write tests for the language, or use APL's array notation for computation.

## 1. Where things are

- CLI: `gkapl` (installed via `make install`, default `~/.local/bin/gkapl`) or `./bin/gkapl` inside the repo.
  Flags: `--help`, `--version` (`-V`, `version`), `--rev` (`rev`), `--where`, `-` (stdin).  gkapl has one mode:
  `--debug` is not a launcher option (it is passed on as an ordinary argument,
  treated as a script name) and `GKAPL_DEBUG` is not read.  The launcher uses
  the runtime beside the command and `<runtime>/bin/gk`.
  Install with `make install` (default `PREFIX=$HOME/.local`; every install
  bundles the pinned gk, release tarballs via `make dist`).  In a fresh
  source checkout run `make gk` once to fetch/build the pinned `bin/gk`.
- Language reference: `docs/SPEC.md`.
- Keyboard chart and espanso input setup: `docs/KEYBOARD.md` (`⎕kb` prints
  the chart; `contrib/espanso/gkapl.yaml` maps `` ` `` + key to APL glyphs).
- Project layout / `.k` vs `.gkapl` conventions: `docs/CONVENTIONS.md`.
- Settings / precision / gk basics: `docs/SETTINGS.md`.
- Benchmarks: `docs/BENCHMARK.md`.
- Tests: `./t/run_tests` (loads `t/cases.k`, `t/cases_tacit.k`,
  `t/cases_new.k`; 747 core cases, plus shell checks for redirect, K-mode
  `x`, removed workspace save/load commands, optional lib loading/`GKAPLPATH`, embedding and
  reload, and renamed-directory loading).  Companion gk skill:
  `contrib/skills/gk/SKILL.md`.  Optional package tests: `./t/run_lib_tests`
  (63 cases; loads `'all'`).  Example tests: `./examples/k/exampletests` runs
  lib + example tests (SQL, gkapldb, ALE, YAML, JSON, serialization, HKEX,
  jthink, aplthink).  The runner does not make outbound requests.
  `web.gkapl` is a hand-run demo.
  `examples/python/call.py` follows J's client: `do`/`dor` (one sentence),
  `script` (a file), `getr` (last display), `get`/`set` (numpy arrays).
  `make -C examples/python` builds gitignored `libgkapl.so`; that library
  loads the standard library itself and does not search `PATH`. Skipped
  when python3 or numpy is absent.
- **Standard library `std/` loads by default; optional packages live in `lib/`.**
  `load.k` loads the kernel (`std/prim.k`, `ops.k`, `ix.k`, `lex.k`, `registry.k`, `gk.k`,
  `comp.k`, `run.k`), script engine (`std/script.k` with
  `runfile`/`⎕runfile`), native `⎕assert` (`std/assert.k`), and default
  system layers `builtins.k`, `crypto.k`, `re.k`, `sys.k`.
  See `docs/CONVENTIONS.md` for where `.k` and `.gkapl` are used.
  Optional packages live in `lib/<name>/<name>.gkapl` and load explicitly;
  a sibling `<name>.k` backend auto-loads after the `.gkapl` entry (so
  `dfns` is pure APL while `gkapldb` and `sql` are APL+K).  Load with
  `⎕loadlib 'dfns'` (includes display/displays/displayr), `'gkapldb'`,
  `'sql'`, `'lib'` (all optional packages) or `'all'`;
  `std`/`utils`/`sys`/`builtins`/`crypto`/`re` are already-loaded no-ops.
  K mode: `gkapl.loadlib["gkapldb"]`.  Example scripts call `⎕loadlib`
  themselves.
- **Embedding and paths**: `\l /path/to/gkapl/load.k` can be loaded at any
  time from another K process (repeated loads are no-ops and preserve APL
  state); run other scripts with `gkapl.runfile[path]` or
  `⎕runfile 'path'`.  Loader roots and lib search paths derive from
  `load.k`'s own path (independent of directory name/CWD); standard `lib/`
  packages are checked first, then custom libs in current script dir
  (skipping the running script itself), CWD, and `GKAPLPATH` (colon
  separated), trying `<dir>/<name>/<name>.gkapl` then `<dir>/<name>.gkapl`;
  script
  relative paths resolve against the current script directory first, then
  CWD.  Absolute package paths may name the `.gkapl` file, its package
  folder, or a suffixless basename.  On the Linux reference host `load.k`
  loads the standard library in ~60 ms in-process (~85–90 ms wall for a
  script run including gk); `'all'` adds the lib load cost.  See `docs/GK.md`
  for gk runtime quirks.
- Requires `<runtime>/bin/gk`.

## 2. Agent invocation contract

Prefer non-interactive modes; they print clean output without prompts when
stdin is piped or a file argument is given.

```sh
# one expression per line, evaluated with shared session state
printf 'x←⍳5\n+/x\n' | gkapl

# run an APL script file (a leading #! shebang line is skipped)
gkapl script.gkapl

# inside the repo without installing (run make gk once first)
printf '2 3⍴⍳6\n' | ./bin/gkapl
./t/run_tests
```

Important details for agents:

- **Errors are printed as APL error names to stderr** (`DOMAIN ERROR`,
  `RANK ERROR`, `LENGTH ERROR`, `AXIS ERROR`, `INDEX ERROR`, `VALUE ERROR`,
  `SYNTAX ERROR`, `VALENCE ERROR`, `NYI`, `COMPLEX`, `LIMIT ERROR`,
  `WS FULL`).  Script and piped runs stop at the first error and exit nonzero;
  stdout stays clean.  Script errors print lightweight locations:
  `file:line:` and the failing top-level statement `in: <statement>`, with
  no dfn source or caret frames.  Still check stderr text for error names
  when testing.  gkapl has one mode: `--debug` is not a launcher option
  (passed on as an ordinary argument) and `GKAPL_DEBUG` is not read.
- **Assignments are quiet** (no display); expressions display their result.
  Keep outputs small when scripting (`⍴expr` to get a shape, `+/expr` to
  reduce to a scalar, `⊃` to take first) instead of printing huge vectors.
- **Dfn commit order pitfall:** the first unguarded bare expression commits
  and returns immediately, including side-effect calls such as `⎕sleep`,
  `⎕fdel`, or `mkdir`; later clauses are unreachable.  Assign side effects
  to a temporary (`z←⎕sleep 100`) to continue, and end guarded dfns with an
  unguarded fallback.  Unreachable clauses trigger a compile-time warning on
  stderr (silence with `GKAPL_NOWARN_DFN=1`).
- **Newlines and `⋄` separate statements**; each line/file is one session;
  global APL variables persist across lines and dfn calls within it.
- **Workspace commands removed**: `)save` and `)load` are not supported
  (removed for performance and memory; see `docs/DESIGN.md`, performance
  over completeness).  They never read or write `.gkws` files; a `)` line
  other than `)off` is parsed as APL and reports a syntax error.
- **Name classes are resolved at execution time**: names can hold
  functions, operators or arrays and are classified when evaluated.  Self
  recursion, mutual/forward calls and changing a name between array and
  function behave correctly; each dfn compiles directly to gk lambdas (its
  dyadic body lazily on first call; input source/context/mode are retained
  in one lazy-table record until then and released after compiling, leaving
  the compiled source and, where safe, the lambda), the temporary compiler
  tables drop after each statement, and runtime class checks select the
  right compiled branch when a name changes class.
- **Global assignment in dfns:** `x∘←expr` assigns the APL global `x`
  (ordinary `x←expr` is local to the dfn).  Scalar global targets are
  supported; this is the Dyalog `∘←` form used by the ALE port.
  Modified assignment `x+←` of a name this dfn does not plain-assign
  updates that global.  A plain `←` anywhere in the same dfn makes the
  name local.  An enclosing dfn's local cannot be updated.
- **UTF-8 strings:** strings are UTF-8 byte vectors.  `⎕UCS` converts
  between UTF-8 byte strings and Unicode codepoints (`⎕UCS '中'` → `20013`,
  `⎕UCS 20013` → `'中'`; `≢⎕UCS s` counts codepoints).  `⎕wcwidth s` returns
  per-codepoint terminal column widths (CJK/emoji 2, combining/control 0,
  others 1) and `⎕width s` returns their sum.
- **Vectorize hot loops:** whole-statement scalar indexed assignment `r[i]←v`
  (single scalar index; numeric/char/nested targets with safe RHS shapes) is
  lowered to native gk bracket assignment and stays linear (~6–40× faster
  than setix on 100k/4800-element loops).  `r←r,item` appends, vector-index
  multi-index/expression forms, and unsupported RHS shapes still fall back to
  O(n²) setix/append copies.  Prefer one-shot scatter (`r[idx]←vals`) or
  build with `f¨v` / array primitives; `¨` over primitive or simple scalar
  dfns has a vectorized fast path.
- **Numeric types and power:** `⎕ic`/`⎕UCS` return i64 arrays and membership/
  set operations (`∊`, `∩`, `∼`, `⍳`) accept mixed integer/float widths.
  Monadic `⍳n` always returns an i64 vector for integer and integer-valued
  real `n` (`⍳3` and `⍳3.0` have matching types).  `x⋆y` preserves i64 when
  both inputs are integers, `y≥0`, and the result is exact/in range;
  otherwise it returns f64.  `⍸` and interval index `⍺⍸⍵`
  accept integer-valued reals and mixed int/real operands.
- **String to number:** monadic `⍎` executes APL strings, so `⍎ '50'` is 50
  (and `⍎¨` works elementwise).  In gk use `⎕gk '0j$"50"'` / `0.0$"3.5"`;
  `⎕val` is gk's valence builtin, not a number parser.
- **Nested arrays and At:** nested indexed assignment replaces whole elements
  and preserves item shapes; nested dyadic `⍳` matches items across box-shape
  unit dimensions; `(⊂i)⌷x` boxed squad indexing works; `@` (At) supports
  rank > 1 masks, predicate masks, major-cell indices, nested arrays, dyadic
  and constant/function operands, and `⍣≡⍨` fixed-point composition.
- **Index origin is always 0, following gk; `⎕IO` is not supported.**
  Do not write `⎕IO←0`: there is no 1-based mode and any `⎕IO` assignment
  is a syntax error (a bare `⎕IO` read only returns `0`).  Indexing, iota,
  grade, where, interval, encode/decode, axis numbers, rotate and
  transpose permutations are all 0-based.
- **REPL mode toggle:** in an interactive/pipe session a line containing just
  `\` switches to **K (gk) mode** (prompt `k) `); another `\` returns to APL.
  In K mode the line is evaluated as K in the same gk process (output via
  `5:`), and simple leading assignments (`a:...`) are made global.  Use this
  when you need a gk builtin or missing feature, or to inspect `gkapl.V...`
  APL globals from K.
- Interactive `bin/gkapl` supports `rlwrap` line editing when
  `GKAPL_RLWRAP=1` is set (opt-in to avoid slow rlwrap PTY startup on some
  Linux systems); blank lines are ignored; EOF/Ctrl-D or `)OFF`/`\\`
  exits.
- **Display precision and gk settings:** in either mode, lines starting
  with `\p`, `\zc`, or `\j` are passed to gk.  `\p n` sets numeric print
  precision (default 7, range 0..17; `\p` prints the current value; `\p 4`
  makes `○1` print `3.142`, `\p 17` round-trips f64).  `⎕pp` (`⎕PP`) is
  that setting: `⎕pp←4` sets it, and a bare `⎕pp` reads it, including
  after a `\p` line.  `⎕pp←0` and values above 17 select 17.  A negative
  or non-integer assignment is a `DOMAIN ERROR`.  `⎕p` is not `⎕pp`.
  `\zc n` zero-clamps near-zero floats; `\j n` sets gk JSON
  (`jk`) indentation.  Environment: the loader resolves its own directory
  (no load path is needed); `bin/gkapl` sets `GKAPL_QUIET` for piped stdin
  automatically.  Full details in `docs/SETTINGS.md`.
- **`⎕←` returns its value** (Dyalog, GNU APL, APL2).  A statement whose
  root is `⎕←` prints once (`⎕←1 2 3`).  Nested, it prints and the session
  prints the result (`10+⎕←5` prints `5`, then `15`).  A dfn clause that
  starts with `⎕←` commits (`{⎕←⍵ ⋄ ⍵+1} 5` returns `5`).  `{⊢⎕←⍵}` passes
  the value through.
- **Print and pass (`⎕p`):** the same print-and-return as a function, so
  it can be a train tine.  `r←2+⎕p 10 20` prints `10 20` and sets `r` to
  `12 22`.  A top-level `⎕p x` prints twice.  A dyadic call is a
  `VALENCE ERROR`.  `⎕p` is not `⎕pp`.
- **Trains**: leading trains are accepted inline (`+/÷≢ 1 2 3` → `2`,
  `-+÷ 4` → `¯3.75`), and parenthesised or assigned trains are common
  (`mean←+/÷≢`, `(f g h) x`).  A parenthesised train may put an array
  between functions (`(⊢-1+≢)1 2 3` → `¯3 ¯2 ¯1`); the rightmost tine
  stays a function, and an unparenthesised array still ends the train
  (`⊢-1+≢ 1 2 3` → `¯4`).  A three-train is a fork; remember that
  application is right-to-left and use parentheses when nesting leading
  trains.
- **Numeric array operands to `⍤` can be ambiguous** (`f⍤0 1 2` lexes the
  digits as one rank vector).  Prefer variables or parentheses:
  `r←0 ⋄ f⍤r y`, or `(f⍤0) (1 2 3)`.
- **System exposure:** core bridges `⎕0`..`⎕6`, `⎕8`, `⎕gk`, `⎕ffi` live
  in `std/gk.k` (always loaded).  `lib ⎕ffi (name valence)` links a C shared
  object built against gk's `gk.h` and returns an APL function (valence 0 via
  `f ⍬`, 1, or 2); APL numbers reach C as i64/f64 atoms and strings as char
  vectors.  Default `std/sys.k` adds lowercase system
  functions: `⎕fr`/`path ⎕fw`/`path ⎕fa`/`⎕fl`/`path ⎕fwl`/`⎕fdel`/`⎕fren`
  (files), `⎕ls`/`⎕isdir`/`⎕fexists`/`⎕frm` (directory listing/test, exists,
  recursive delete), `⎕wcwidth`/`⎕width` (Unicode display width),
  `⎕sh`/`⎕curl`/`⎕http`/`⎕ws`/`⎕sleep`, `⎕arg` (command-line arguments as a
  list; script path first), `⎕shq` (single-quote shell quoting),
  `⎕base64url` (URL-safe base64, no padding), `⎕urlencode` (RFC 3986
  percent-encoding), `⎕json`/`⎕csv` (text or
  line list), `⎕timer`/`⎕timeroff`, `⎕ipc`, `⎕keccak`/`⎕md5`/`⎕sha1`/`⎕sha2`,
  `⎕enc`/`⎕dec`, `⎕w` (bytes of gk workspace values, from type and count;
  not process RSS), `⎕kb` (APL keyboard glyph chart), and `⎕sign`
  (pure-K Hyperliquid EIP-712/secp256k1
  signing).  Default `std/builtins.k` exposes every gk reserved builtin as
  `⎕<name>`; `std/re.k` adds `⎕re`/`⎕regex`.  `⎕getenv` returns `''` when the
  variable is unset; `⎕exit n` exits immediately with status `n`.  Top-level
  results that are all nulls are not auto-displayed again.  `⎕←¨'ab'`
  prints each item and then the returned character vector.
  `⎕service ⍬` returns a script to gk's REPL poll loop so timer and IPC
  server callbacks fire; keep stdin open for service scripts.  Client calls
  look like `h←'c' ⎕ipc ('127.0.0.1' 5612)` then
  `r←'a' ⎕ipc h 'select * from s'`; gk IPC serializes K values, so table
  dictionaries cross directly.  See `examples/gkapl/ipcdb_server.gkapl`,
  `examples/gkapl/ipcdb_client.gkapl`.  `examples/python/kipc.py` speaks
  that wire from Python with no embed; `examples/python/ipcbench.py`
  times it against `examples/gkapl/ipcbench_server.gkapl` (APL, and K
  with a leading `k `).  `examples/python/gkaplipc.py` is the database
  connection: each call returns Python values decoded from the IPC
  payload.  `examples/python/dbserver.gkapl` is the gkapldb instance
  (port 5614); `examples/python/gkaplipc_crud.py` runs CRUD against it.
  `examples/k/f.k`, `tick.k`, `r.k` and `h.k` are the nsl tick replica in K.
  Clients send records to the feed; the ticker logs those records and
  publishes them; the rdb subscribes and applies.  A timer closes the
  day even when the ticker is idle.  `h.k` reloads
  `GKAPL_TICK_DIR/h/YYYYMMDD` and answers historical queries.
  `examples/db` is the gkapl rewrite; `examples/db/start.sh` starts
  feed, tick, rdb and hdb.  `examples/python/tick.py` is the Python
  caller for both sets.
  See also
  `examples/gkapl/ale.gkapl` (ALE line
  editor port; assertions in `ale_cases.gkapl`) and `docs/SPEC.md` §9.1.
- **Notable examples:** `examples/gkapl/yaml.gkapl` is the block-YAML
  tokenizer rewritten on Y.apln's whole-character mask pipeline (~44 lines of
  parser code, Y.apln-derived assertions); `examples/gkapl/json.gkapl` covers
  JSON null normalization and the gk dict API; `examples/gkapl/ale.gkapl`
  ports arcfide's ALE line editor in ~57 dense lines; `examples/gkapl/sql.gkapl`
  and `examples/gkapl/gkapldb.gkapl` demonstrate the SQL/database packages.
- **JSON null:** in APL, JSON null behaves exactly like an empty array
  `⍬`: `(⎕json 'null')≡⍬`, shape 0/tally 0, displays as empty (blank slot
  inside vectors), and all JSON null forms (gk type-6 null in dicts/scalars
  and numeric `0N`/`0n` inside packed vectors) normalize to this APL null.
  Internally it carries a sharp empty-array tag so the JSON boundary still
  distinguishes it: `0 ⎕json (⎕json 'null')` is `null` while
  `0 ⎕json ⍬` is `[]`; bind `N←⎕json 'null'` to build null in JSON.
  Dictionary indexing `d['key']` returns the stored null when the key
  exists and raises `INDEX ERROR` only for missing keys.  See
  `examples/gkapl/json.gkapl` for parse/build cases.
- **gk dicts (first-class):** `⎕dict ⍬` is an empty gk dict;
  `keys ⎕dict values` builds one from parallel keys/values (single key or
  key list such as `('name' 'count')`/`,¨'ab'`; scalar values broadcast,
  otherwise values must conform in length).  `d['key']` reads,
  `d['key']←value` adds/replaces, key vectors work for read/write
  (`d[keys]`, `d[keys]←values`), modified assignment `d['key']+←n` maps to
  gk `@` amend, deep paths read/assign/amend (`d['a';'b']`,
  `d['a';'b']←v`, auto-creating nested dicts), `d[]`/`⎕values d` return
  all values, `⎕keys d` returns key strings, and `d[;i]` indexes every
  value (elided dimension).  A dict is a gk atom (`≢d` is 1; count keys
  with `≢⎕keys d`); gk has no native delete/merge (rebuild with
  `(⎕keys d) ⎕dict (⎕values d)` or overwrite keys).  String keys with
  non-identifier characters such as `_` are encoded internally as `X<hex>`
  and decoded transparently by dict indexing/`⎕keys`/`⎕json`; the typed
  `⎕csv` header form accepts such header names, while the char-atom
  (no-header) schema form returns a `(#schema)×(#rows)` column-as-row matrix.  `0 ⎕json d` builds
  JSON, including sharp nulls (`N←⎕json 'null'`) vs empty arrays (`⍬` →
  `[]`).  See `examples/gkapl/json.gkapl`.
- **Native assert (`std/assert.k`, loaded by default):** J-style `⎕assert`
  (`⎕assert cond`, `'msg' ⎕assert cond`, fails if any element is 0).
- **Database core (`lib/gkapldb/gkapldb.gkapl` + auto-loaded `gkapldb.k`,
  load with `⎕loadlib 'gkapldb'`):** tables are gk dictionaries of column vectors;
  code lives in namespace `.k.gkapldb` with `snake_case` APL wrappers
  `gdb_*`: `gdb_get`/`gdb_set`/
  `gdb_rm`/`gdb_tabs`, table constructors `gdb_mk`/`gdb_mkty`/`gdb_empty`,
  functional queries `gdb_sel`/`gdb_exec` (expressions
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
- **SQL package (`lib/sql/sql.gkapl` + auto-loaded `sql.k`, load with
  `⎕loadlib 'sql'`):** exposes `⎕sql`,
  `⎕sqlsave`, `⎕sqlload`, `⎕sqlpart`, `⎕sqltabs`.  Supports
  create/drop/insert/update/delete/select, where/group by/having/order
  by/limit/distinct, comma/inner/left/right joins, aggregates,
  in/between/like.  `examples/` is split into `data/`, `gkapl/`, `ffi/`, `python/` and `k/`:
  `examples/gkapl/sql.gkapl`, `examples/gkapl/gkapldb.gkapl`,
  `examples/gkapl/web.gkapl` (hand-run HTTP/HTTPS/POST/WS against public
  `httpbin.org` and `wss://` echo services; not part of `exampletests`),
  `examples/gkapl/serialization.gkapl` (gk `⎕1` binary serialization round-trip),
  `examples/gkapl/hkex_matching.gkapl` (HKEX matching engine ported in APL style
  over gkapldb, with `examples/data/dummydata.csv`); benchmark:
  `./bin/gk -q examples/k/gkapldb_bench.k`, or `./examples/k/bench_compare.sh`
  for gkapldb vs DuckDB (`examples/data/duckdb_bench.sql`).  See
  `docs/SPEC.md` §9.2 and `docs/BENCHMARK.md`.
- **No complex, bignum or rational arithmetic**; i64/f64 only; integer
  factorial overflow and i64 `+`/`-`/`×` overflow (including reduce/scan)
  raise `DOMAIN ERROR`; integer literals outside signed 64-bit range raise
  `DOMAIN ERROR`; `≡` compares ints/reals by numeric value while keeping
  shape/rank.  Comparison is exact.  `⎕CT` is not supported: a read is
  `VALUE ERROR` and an assignment is `SYNTAX ERROR`.  `⌈/⍬` and `⌊/⍬`
  are both 0.  Known issues: a nested `d+←` does not update an enclosing
  dfn's local (it writes a shadow and the outer value stays), and a leading
  0 axis is dropped (`⍴0 3⍴5` is `,0`; `⍴2 0⍴5` is `2 0`).  `⊂`/`⊃` and
  nested arrays are approximations of gk lists; box drawing is not
  implemented.  gk flattens a list of raw one-character strings into a
  character vector (`'a' 'b'` → `'ab'`); monadic `⊂` boxes a one-character
  scalar, so `⍬,⊂'n'` and `(⍬,⊂'a'),⊂'b'` build proper lists (`⊃⍬,⊂'n'` is
  a length-1 character vector matching JSON values).  Use `,¨'ab'` for a
  list of one-character strings.  **Index origin is always
  0 following gk; `⎕IO` is not supported** (`⎕IO←0` and any `⎕IO`
  assignment are syntax errors; a bare read returns 0).  `⎕←`, `⎕p`, `⎕pp`, `⎕`/`⍎`,
  `⎕TS`, `⎕AI`,
  `⎕re`/`⎕regex`, and `⎕w` are available by default; `lib/gkapldb/gkapldb.gkapl` and
  the SQL package are available after `⎕loadlib`; most classic `⎕` system
  functions are not.  Classic dfns utilities
  (`birthday`, `days`, `date`, `easter`, `timestamp`, `cal`,
  `cmpx`, `display`, `displays`, `displayr`) live in
  `lib/dfns/dfns.gkapl` (load with `⎕loadlib 'dfns'`).  See `docs/SPEC.md`
  §12 for the full list.

## 3. Language quick card

```apl
⍝ comment                    ⋄ / newline = statement separator
x←1 2 3                      ⍝ assignment (quiet)
x[0]  x[0 2]  x[2]←99        ⍝ indexing, indexed assignment (origin 0; no ⎕IO)
⎕loadlib 'all'               ⍝ optional packages (dfns/gkapldb/sql)
2 3⍴⍳6                       ⍝ shape 2 3, values 0..5 row-major
+/⍳5   +\⍳5   +⌿m   +/[1]m   ⍝ reduce/scan/axis (always 0-based)
2 +/ 1 2 3 4                 ⍝ n-wise windows: 3 5 7
10 +\ 1 2 3   +\[10;1 2 3]     ⍝ seeded left scan: 10 11 13 16
-¨1 2 3                      ⍝ each of primitive (fast path = whole-array -)
{⍵+1}¨1 2 3                  ⍝ dfn each
{⍺+⍵} 2 3                   ⍝ dfn (monadic call with ⍺ → VALUE ERROR)
2 {⍺+⍵} 3                    ⍝ dyadic dfn
{⍵≤1:1 ⋄ ⍵×∇⍵-1} 6           ⍝ guards + self recursion: 720
{⍵≤1:⍵ ⋄ (∇⍵-1)+∇⍵-2} 10     ⍝ Fibonacci: 55
+{⍺⍺/⍵}1 2 3                 ⍝ dfn operator (reduce): 6
mean←+/÷≢                    ⍝ tacit 3-train fork (atop/fork)
mean 1 2 3 4                 ⍝ 2.5
(+/÷≢) 1 2 3 4               ⍝ 2.5
double←2∘×                   ⍝ Jot Bind: {2×⍵}
double 5                     ⍝ 10
(+∘1) 5                      ⍝ right Bind: 6
(-∘-) 5                      ⍝ compose/Beside: 5
{≢⍵}⌸'banana'                ⍝ Key: 1 3 2
display 'ABC'                ⍝ Boxed display (after ⎕loadlib 'dfns')
r←2+⎕p 10 20                 ⍝ prints 10 20; r is 12 22
10+⎕←5                       ⍝ prints 5; result is 15
⎕pp←4 ⋄ ○1                   ⍝ 3.142; ⎕pp is the \p setting
'[0-9]+' ⎕re '12345'          ⍝ Regex full-string match: 1
{+/,⍵}⌺3 3⊢3 3⍴⍳9           ⍝ Stencil 3×3 sums
(⎕csv⍠('Separator' ';')) 'a;b' ⍝ Variant option on ⎕csv
('ISF' ',') ⎕csv 'data.csv'  ⍝ Schema form (gk native typed CSV; one column: ('I' ',') ...)
(+\⍣¯1) 1 3 6 10             ⍝ Power inverse: 1 2 3 4
2 (+-×) 3                    ⍝ dyadic fork: (2+3)-(2×3) = ¯1
2 (≢,) 3                     ⍝ dyadic 2-train atop: 2
⎕loadlib 'sql'               ⍝ optional SQL front end
N←⎕json 'null'              ⍝ JSON null ≡ ⍬; 0 ⎕json N is null
d←⎕dict ⍬ ⋄ d['a']←1         ⍝ gk dict; 0 ⎕json d → {"a":1}
('name' 'count') ⎕dict ('gkapl' 3) ⍝ dict constructor from keys/values
⍬,⊂'n'                       ⍝ one-item list; ⊂ boxes a one-character scalar
⎕base64url 'hello'           ⍝ aGVsbG8 (URL-safe, unpadded)
⎕urlencode 'a b'             ⍝ a%20b
⎕shq 'it''s'                 ⍝ single-quote shell quoting
⎕sql 'create table s(qty int)'
⎕sql 'insert into s values(10),(20)'
⎕sql 'select sum(qty) as total from s' ⍝ → {"total":[30]}
```

Primitive/operator coverage and exact meanings are in `docs/SPEC.md` §7–§8
(GNU APL glyph set, both `⍴`/`ρ` and `⍳`/`ι` spellings accepted; Dyalog-style
dfns/dops and trains; high-minus output `¯`).

## 4. Code style

Leading function sequences are trains: `,/f¨⍳n` parses as `(,/ f¨ ⍳) n`, not
`(,/) (f¨⍳n)`; parenthesize one side when reducing over Each
(`(,/) (f¨⍳n)` or `,/ (f¨⍳n)`).

Prefer dense **horizontal** APL like `examples/gkapl/ale.gkapl` and the other
compact examples: long lines, `⋄` statement separators, inline/multiple/
destructuring assignment, trains, and the new operators (`@`, `⍥`, `⍣`, `⍸`,
`⌿⍨`, `≠`, `⍣≡`, etc.).  Avoid tall vertical code with one short statement
per line; group related statements into logical horizontal lines and keep
short `⍝` comments above each block.

Short is sweet. Succinct expression is how the notation thinks: cognition
compresses particulars into one concept so working memory can hold the next
idea. A short array expression with its result on the next line is that
concept. A page of flags, counters and validation is the uncompressed form.
Terse is not the opposite of legible. Implement the idea in APL.
`examples/gkapl/jthink.gkapl` is the J-wiki material in APL: the nesting
scan, the letter diamond, axis permutation, rank-cell sums, the slope sign
against an up-day count, and the AT&T split break.
`examples/gkapl/aplthink.gkapl` is the Dyalog material, and the habits
worth copying. An expression should suggest the next one: `+/` of copies
is `×`, `×/` of copies is `⋆`, the mean is `+/÷≢`, and a count selects
`(2=+⌿0=x∘.|x)/x`. A tree is parallel vectors. Select with `⍸`, walk with
`{p[⍵]}⍣≡`, amend with `@`, append with `,`, and drop a node by
subtracting the interval index, `keep-(⍸m) ⍸ keep`. Read brackets in
whole-array passes: a depth scan, Key on the depth before each character,
parent `(pa ⍸ ch)-1`, then `∧.=`. `n f/` and `n f⌿` are n-wise
windows; the talk's `2 f⌿` groups are those adjacent Key groups. One
minimum-gap function covers both tables. Do not add J primitives or J
syntax to the language.

Prefer **data to logic** — encode facts, cases and ordering in tables, then
index them instead of writing condition chains, guards or loops:

- **Table-driven selection:** parallel vectors, matrices, or `⎕dict` records
  indexed by a computed key replace if/else ladders and `:If` chains.
  Example: `labels←'small' 'mid' 'large' ⋄ lim←9 99 999 ⋄ labels[lim⍸size]`
  picks a bucket by interval index; `yaml.gkapl` classifies tokens with
  `k←S M Q I'-:'⍳m⌿c` and `t←TM TS TK 0I M S K⍳k` instead of branching.
- **Long boolean masks instead of complex conditions:** build whole-array
  predicates, combine them with `∧`/`∨`/`~`, then select with `⍸`/`/`/
  `⊂⍨` or assign with `@`/indexed assignment.  Example:
  `v[⍸(v>2)∧v<8]`, `((v>2)∧v<8)⌿v`, `'aeiou'∊⍨'banana'`,
  `(c='#')∧¯1⊖c∊LF⍪WS`, `k[⍸m]←S`, `d k c⌿⍨←⊂mask` (`v[mask]` indexes
  the raw 0/1 positions, so wrap a boolean mask with `⍸` or use `/`/`⌿`).
  One mask expression replaces a loop over items with nested `:If`/guards.
  `examples/gkapl/yaml.gkapl` (parallel per-character `c`/`k`/`d` masks
  compressed into tokens) is the reference example for both preferences.
- **Matrix as object, state flow as projection:** represent the complete
  state × outcome relation as one numeric matrix before deciding whether
  to execute along paths.  Rows are states, columns are outcomes, cells
  are the next state or a terminal code (`0` error, `¯1` success, `¯2`
  auth), and every branch lives in the table; build and reshape it with
  APL array operations (column slices, transpose, concatenation).  Keeping
  the matrix intact enables whole-array operations — column vectors,
  slicing, boolean closures, coverage checks — and the table-driven state
  machine is just one special case of matrix usage.

  Pair it with dfn pattern matching and tail-call continuation: `step`
  matches the numeric state and calls the handler, each handler performs
  its side effect and completes via `s cont outcome`, and `cont` looks up
  the matrix cell — terminal returns, positive state tail-calls `step`.
  There is no central drive loop or outcome interpreter: the table is the
  only source of states and paths, and handlers are its executors.
  Intermediate values go in prefixed globals or explicit arguments instead
  of a `ctx` dict.  Avoid storing function values in a `⎕dict` and calling
  them through a local variable (gk function classification is unstable).

Let array operations drive the flow: compute results over the whole array
(data first), and use indexing/masks to select, rather than stepping through
elements with scalar control flow.

## 5. Recommended agent workflow

1. Write the APL program to a file (group statements horizontally with `⋄`;
   avoid tall one-statement-per-line code) rather than trying to escape glyphs
   in shell one-liners.
2. Run it with `gkapl file.gkapl` (or `./bin/gkapl file.gkapl` in the repo).
3. Inspect output: errors stop the chunk at the first bad statement; fix and
   rerun.  Use `⍴` or reduce to scalars for compact checks.
4. For language changes add a case to `t/cases.k` (core),
   `t/cases_tacit.k` (dfns + tacit) or `t/cases_new.k` (new features/
   runtime name resolution/bug regressions), or `t/cases_lib.k` for
   lib-dependent features; example tests live in `examples/` and run through
   `./examples/k/exampletests` (`examples/k/sql_cases.k`,
   `examples/k/gkapldb_cases.k`,
   `examples/gkapl/hkex_matching_cases.gkapl`, `examples/gkapl/ale_cases.gkapl`,
   `examples/gkapl/yaml.gkapl`, `examples/gkapl/json.gkapl`,
   `examples/gkapl/jthink.gkapl`, `examples/gkapl/aplthink.gkapl`).
   Cases use the K format:
   `cs:cs,,("name";"APL source";"expected output")` (or `cs2`/`cs3`/`cs4`/`cs5`/`cs6`
   in the dedicated files), then run `./t/run_tests` or `./t/run_lib_tests` —
   expected/actual are compared after normalising `¯` to `-` and collapsing
   horizontal whitespace runs; newlines remain significant, so multiline
   output must match its line structure.
5. For missing functionality, check `docs/SPEC.md` first; if a primitive is
   genuinely absent, add one row to the single `regr` table in
   `std/registry.k` (implementation helpers in `std/prim.k`, operator
   constructors in `std/ops.k`) or evaluate a gk expression via K mode /
   helper with `gkapl.runstr`.

## 6. Examples with expected output

```text
2 3⍴⍳6            → 0 1 2 / 3 4 5
+/1 2 3 4 5       → 15
⌽2 3⍴⍳6           → 2 1 0 5 4 3
⍉2 3⍴⍳6           → 0 3 1 4 2 5
1 2 3+.×4 5 6     → 32
1 2 3∘.+4 5       → 5 6 6 7 7 8
⍋3 1 2            → 1 2 0
'abc'⍳'b'         → 1
mean←+/÷≢ ⋄ mean 1 2 3 4 → 2.5
+/÷≢ 1 2 3        → 2
{≢⍵}⌸'banana'     → 1 3 2
```

(Output lines from the CLI; matrices print one row per line.)
