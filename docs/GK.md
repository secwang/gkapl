# GK language / runtime guide

GK is the K3-style interpreter underneath gkapl.  gkapl runs APL on top of
gk and calls gk primitives directly, so this guide collects gk behavior that
matters when writing K infrastructure (`std/crypto.k`, `lib/gkapldb/gkapldb.k`,
`lib/sql/sql.k`, `std/sys.k`, `lib/dfns/dfns.gkapl`, loaders) and debugging
gkapl internals.

## Basics

- **Expressions are right-to-left**: parentheses are needed for grouping;
  chained subtraction parses as `a-(b-c)`.  Example: `v:((r@j)*256)+c`.
- **Types**: `4:` returns a type code.  Numeric atoms: `1` i32, `2` f64,
  `8` i64; vectors use negative codes (`-1`, `-2`, `-8`); char atom `3`,
  char vector `-3`; symbol atom `4`, symbol vector `-4`; dict `5`; nested
  list `0`; null `6`; verb `7`.
- **No `i$` casts**: parse numeric strings with `0j$"3"` / `0.0$"3.5"`;
  convert numeric types with arithmetic (`0j+x`, `0.0+x`, `0j+_x` to floor).
- **Identifiers have no underscores** (`foo_bar` is a value error), behave
  case-insensitively, and many builtin names are reserved (`.r` lists the
  100 reserved builtins; `.r[name]` retrieves a verb by value).  Reserved
  collisions observed: `vs`, `do`, `db`, `sm`, `bh`, `val`, `bin`, `mul`,
  `at`, `exp`, `di`, ...
- **Symbol literals** take a leading backtick only: `` `ask ``.  A trailing
  tick adds an empty symbol element.
- **Dict lookup** `d[k]` returns `nul` both for a missing key and for a key
  whose stored value is null; check key membership with `k in !d` (scalar
  key) when the distinction matters.
- **Null forms from JSON**: `kj` returns type-6 `nul` for null in dicts,
  scalars and general lists, but numeric nulls (`0N`/`0n`) inside packed
  numeric vectors; `jk` formats all of them as JSON `null`.  gkapl's
  `⎕json` wrapper normalizes all null forms to one sharp empty-array value
  (matching `⍬` in APL, serialized back as `null` while `[]` stays `[]`).

## Dictionaries

- Keys are symbol names (letters/digits, no underscores); invalid keys are
  `domain` errors.  Create with `.()` (empty), `.+(keys;vals)` (parallel
  columns; scalar values broadcast), or monadic `.` on a pair list such as
  `.((`a;1);(`b;2))` / `.,(`a;1)`.
- Access: `d[k]`, `d@k`, `d . k`; multiple keys `d[`a`b]`; nested path
  `d[`a;`b]`; all values via `d[]`, `d[nul]`, `d . ()`, `d[*()]`; elided
  dimension `d[;i]` applies `i` to every value; `!d` gives keys.
- Update/amend: `d[k]:v`, `@[d;k;:;v]`, `@[d;k;f;y]`, deep
  `.[d;path;...]` (creates nested dicts); vector keys update in parallel or
  broadcast.  Missing lookup returns `nul`; there is no native delete or
  merge (merge idiom `@[d1;!d2;:;d2[]]`, rebuild via `.+(keys;vals)`).
- A dict is an atom (`#d` is 1, `@d` is 1; entry count is `#!d`), `d~e`
  matches structurally, `+d`/`*d` are identity.  JSON (`kj`/`jk`), header
  CSV `0:` (read `(s;d)0:f`, write `f 0:dict`), `1:`/`bd`/`db` and IPC
  handle dicts directly; `json.c`/`dict.c` enforce the key-name rule.
- **Function definitions are single-line** in K files.  Multi-line K bodies
  do not work, while multi-line double-quoted strings and bracket
  continuation do.
- **Multiline accumulation**: the C loader/lexer accumulates source until
  `()`, `[]`, `{}` and double-quoted strings balance; otherwise a newline is
  a statement separator.  A lone `\` line terminates script loading.
- **Comments** run from `/` to end of line (line start, after blank, or
  right after `(`/`[`/`{`).  There is no block comment.

## Control, errors, scope

- `if[cond; stmt; ...]` supports multiple statements; `while[cond; ...]` loops.
- `: expr` inside `if`/`while` performs an early return from a lambda.
- `$[cond;then;else]` requires a **scalar** condition.  Vector conditions
  raise rank/type errors; use boolean arithmetic (`m+9-12*(m>2)`).
- `' "message"` (dynamic: `' msg`) signals an error; traps use
  `@[f;arg;:]` returning `(status;value)`.
- `. "source"` dot-eval inside a function evaluates in local scope; defining
  globals from inside a dot-eval needs `::` assignments.
- `exit n` exits with status `n` (verified 0, 3, 7).

## Operators and arrays

- gk has **no `<=`, `>=`, `<>`** operators; write `~(x<y)`, `~(x>y)`,
  `~(x=y)`.  `=` compares elementwise and returns a boolean vector; `~` is
  scalar match, so use `(3#q)~"sql"` for scalar string equality.
- `&` does **not short-circuit**: guard indices with nested `if`s or pad.
- Dyadic `&` and `|` are numeric min/max; `&/`/`|/` reduce for min/max.
- `,` monadic enlists/ravels; `l,,x` appends an item to a general list,
  while `l,x` extends typed vectors.  Equal-length nested numeric rows can
  be presented by gk as a rank-2 shape.
- `?` monadic is unique; monadic `=` is grouping (list of index vectors in
  first-occurrence order).  Dyadic `?` on vectors is **not vectorized** for
  symbol vectors; use `{v?x}'xs` (or gkapldb `lookup`).
- `bin` is scalar-needle binary search; `binl` is the vectorized form.
  `binl[st;y]` counts items `< y`; `binl[st;y+1]` gives count `<= y` for
  integer values.
- `ic`/`ci` convert char/i32 bytes; `ci` accepts only i32 scalar values, so
  use `bmap:ci !256; bmap[i64byte]` for i64 byte vectors.  `bh`/`hb` convert
  hex chars/bytes.
- Shifts are masked to low bits (`1 shift 56` wraps); use repeated
  `div`/`256` for 64-bit byte extraction.  Raw i64 arithmetic can wrap
  around the `0Ij`/`0Nj` boundary bit patterns, so gkapl checks overflow
  itself.  `0Ij`/`0Nj`/`-0Ij` are the INT64_MAX/INT64_MIN/INT64_MIN+1 bit
  patterns and display specially in gk (`5:`), while gkapl formats them as
  decimal integers.
- `jd`/`dj` accept only i32 vectors.
- `gtime 0` returns days/time relative to 2035-01-01; `ltime` similar local
  time.  `\t expr` is the one-shot millisecond timer.

## Namespaces

- Namespaces use absolute dotted paths: `\d .k.gkapl`, `\d .k.crypto`,
  `\d .k.gkapldb`, `\d .k.sql`.  Sibling references need absolute paths
  (`.k.crypto.kkhash`); bare `crypto.x` from `.k.gkapl` fails.
- `\d` alone shows current namespace; `\d .` is a parse error.  A loaded
  file's `\d` directive can change the caller's namespace; reset `\d .k.gkapl`
  after `\l`.
- Namespace assignments (`\d .k.gkapl`/`foo::`) persist as gk globals.

## I/O and serialization

- `0:path` reads lines; `path 0:lines` writes lines; `0:` with type/delimiter
  left arg handles CSV/fixed width.
- `1:path` reads K data; `path 1:data` writes K data (used by gkapldb
  `saveall`/`loadall`).
- `6:path` reads all bytes; `path 6:data` writes bytes; prepend `,path` to
  append.
- `2:` reads serialized K data; `f 2:(e;t)` links object code.
- `5:` prints printable form; `"" 0:data` (and `"" 4:` for shell) writes raw
  output to stdout.  Avoid `"/dev/stdout" 6:data` for repeated writes: gk's
  `6:` opens with truncation, so a redirected regular file keeps only the
  last write (pipes may hide the bug).
- `getenv`/`setenv` access environment variables; `getenv` returns a quoted
  string in this gk build.

## Shell, IPC, timer, networking

- `"" 4:cmd` sync shell, returning output as lines (nonzero exit raises
  domain error); `"" 3:cmd` async; `"" 8:cmd` returns
  `(status;stdoutLines;stderr)`.
- IPC client: `3:(host;port)` opens handle `h`; `h 3:msg` async,
  `h 4:msg` sync, `3:h` closes; `(host;port) 4:msg` implicit open.
- IPC server: `\m i PORT` / `\m f PORT` or `"\\m i ",port`; handlers `.m.g`
  (sync), `.m.s` (async), `.m.c` (close); peer handle `.z.w`; fork listener
  is POSIX-only.  Wire format is binary K `bd` payloads (strings, lists,
  table dicts cross directly).
- Timer: `timer (t;f)` sets seconds + 1-valence callback; ticks only at the
  top-level REPL prompt (service mode keeps stdin open); `timer x` queries;
  `\t expr` measures one expression.
- gk has **no native HTTP/WebSocket/socket-server builtins**; gkapl wraps
  curl via shell (`⎕http`, `⎕curl`, `⎕ws`).  Native curl `ws://`/`wss://`
  requires curl >= 8.11; gkapl prefers Homebrew
  `/opt/homebrew/opt/curl/bin/curl` when that binary exists, otherwise
  `curl` from `PATH`.  `⎕ws` sends the payload on curl's stdin
  (`--max-time 5`).  A clean exit is accepted, and so is curl exit 28
  (timeout) when curl already wrote a body.  curl may append close-frame
  bytes after an echo.

## gkapl/gk bridge facts

- gkapl APL globals and K functions live in `.k.gkapl`; primitive/exposure
  functions are pairs of monadic/dyadic verbs, uppercase `Q<name>`/`S<name>`
  only for APL quad lookup compatibility (`qsrc` maps lowercase quad names;
  names starting with `sql` use `S` prefix).
- **Index origin is always 0, following gk; gkapl does not support
  `⎕IO`** (`⎕IO←0` is unsupported/assigning `⎕IO` is a syntax error; a bare
  `⎕IO` read returns the fixed stub 0).
- gkapl K bridge functions use `V<name>` pairs; APL name mangling escapes
  `q` as `qq`.  dfn-local assignments compile to gk lambda locals
  (`Vname:` inside the dfn lambda), so they are fresh per call and do not
  leak to APL globals.
- `load.k` loads the standard library `std/` by default; optional APL
  packages in `lib/<name>/<name>.gkapl` are loaded manually via
  `⎕loadlib 'name'` / `gkapl.loadlib` (`'lib'`/`'all'` loads all optional
  packages).  A sibling `<name>.k` backend loads automatically after the APL
  entry.  Namespace-specific backends (`crypto` -> `.k.crypto`, `gkapldb` ->
  `.k.gkapldb`) use namespace-local loader stubs (`libk`), and K backends use
  top-level `::` definitions so loading from APL/loader function frames
  persists globally; avoid `\d` directives inside K backends because
  dot-eval in a function breaks namespace capture.  The loader restores
  `\d .k.gkapl` as needed.
- The loader root is derived from `load.k`'s `.z.filepath`; `std/` and
  `lib/` are relative to it, so `GKPATH` and the directory name are not
  required.  Custom package search uses current script dir (skipping the
  running script itself), CWD, `lib/`, then `GKAPLPATH`, trying
  `<dir>/<name>/<name>.gkapl` then `<dir>/<name>.gkapl`.  `load.k` is idempotent (repeat loads are no-ops preserving
  state) and exposes `runfile`/`⎕runfile`; script-relative paths resolve
  against the current script directory first, then CWD.
