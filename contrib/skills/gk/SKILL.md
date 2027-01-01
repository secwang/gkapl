---
name: gk
description: Use when writing, running, debugging, or explaining cmh25/gk (gk), the compact k3-style array language interpreter that gkapl is built on. Triggers on gk, k language, k3, array programming in K, gkapl K-mode/infrastructure work, or the GitHub project https://github.com/cmh25/gk.
---

# gk — k3-style array interpreter (cmh25/gk)

gk is a compact, MIT-licensed C interpreter for an array language in the
tradition of K (Arthur Whitney), inspired by k3 with ideas from Stevan Apter.
gkapl is implemented in K on top of gk, so its K files, `docs/GK.md` and
K-mode REPL use gk directly.

- Source: https://github.com/cmh25/gk
- Docs in the gk repo: `doc/tutorial.md` (start here), `doc/ref.md`
  (language reference), `doc/k3.md` (differences from k3),
  `doc/digraphs.md` (removed k3 digraphs), `doc/v1.md`–`doc/v5.md`.
- Browser REPL (WebAssembly): https://cmh25.github.io/gk/
- gkapl's collected gk notes: `docs/GK.md` in this repository.

## Build and run

```sh
git clone https://github.com/cmh25/gk.git
cd gk
make
make test
bin/gk                  # interactive REPL (two-space prompt; \\ exits)
rlwrap bin/gk           # optional line editing
bin/gk -q script.k      # run a K script quietly
echo '1+2' | bin/gk -q  # pipe one expression
```

`gk [-q] [-i PORT] [-f PORT] [script] [-- args...]`
- `-q` suppresses the banner; use it for scripts/pipes.
- Later arguments are exposed via `.z.i`.
- `\l file` loads a script/package (directories load `load.k`, searching
  `GKPATH`); `\t expr` times an expression; `\\` exits.
- `\` then Enter shows help topics (`\0` types, `\+` verbs, `\'` adverbs,
  `\:` I/O, `\-` client/server, `\?` commands).
- A script error normally exits nonzero when input ends; interactive errors
  may open a `>` subconsole (`\` aborts back to the main prompt).

## Language snapshot

- **Comments**: `/` to end of line. No block comments.
- **Evaluation is right-to-left**; use parentheses for grouping:
  `a-(b-c)`, `v:((r@j)*256)+c`.
- **Vectors** are space-separated (`1 2 3`); **lists** use `(a;b;c)`.
  Equal-type lists promote to vectors.
- **Strings** use double quotes (`"hello"`); **symbols** use a leading
  backtick (`` `ask ``). A trailing tick adds an empty symbol item.
- **Numbers**: i32/i64 and f32/f64; literals include integers, floats,
  `j` i64 suffix (`1j`), and `j` complex-style parsing is rejected/handled
  by gk where available. `4:` returns type codes.
- **Types** (`4:x`): atoms `1` i32, `2` f64, `8` i64, `3` char, `4` symbol;
  vectors use negative codes (`-1`, `-2`, `-8`, `-3`, `-4`); `0` general
  list; `5` dict; `6` null; `7` verb.
- **Names**: letters/digits, case-insensitive, **no underscores**
  (`foo_bar` is a value error). Many builtin names are reserved (`.r`
  lists them; `.r[name]` returns a reserved verb).
- **Assignment**: `name:value` (local inside a lambda; `::` global).
- **Functions**: `{x+y}` implicit `x y z`, or `{[a;b] a+b}`; call
  `f[1;2]` or `f[1;2;3]`. Valence applies: more argument slots than
  parameters is a valence error (`{x+y}[;;1]`, `{1}[1;2]`), and a
  monadic call to a dyadic body is a valence error unless handled.
- **Control**:
  - `if[cond;stmt;...]` with multiple statements; `while[cond;...]`.
  - `: expr` inside `if`/`while` returns early from a lambda.
  - `$[cond;then;else]` requires a **scalar** condition (no vectorized
    conditionals; use boolean arithmetic such as `m+9-12*(m>2)`).
- **No `<=`, `>=`, `<>`**: write `~(x<y)`, `~(x>y)`, `~(x=y)`.
  `=` is elementwise; `~` is scalar match (`(3#q)~"sql"` for scalar string
  equality). `&`/`|` are eager numeric min/max and do not short-circuit;
  guard indices with nested `if`s or padding. `/` reduce works over `&/`,
  `|/` for min/max.
- **Trains/verbs**: functions combine as verbs; projections (`f[1]`),
  each `f'x`, over `f/x`, scan `f\x`, amend `@[x;i;f;y]`, and `do`/`while`
  are available. A held adverbed verb (`h:+/`, `h:floor\`) applies like its
  inline spelling in `h x`, `h[x]`, `h[a;x]` and elided slots, and function
  displays read back as that function. `@` applies a fixed dyad held as a
  value (`@[1+;5;:]`). `?x` is unique, monadic `=x` groups indices by value.
- **Errors/traps**: `' "message"` or `' msg` signals an error; `@[f;arg;:]`
  returns `(status;value)` with status `1` on a trapped error.
- **Dot-eval and namespaces**: `. "source"` inside a function evaluates in
  local scope; defining globals from dot-eval requires `::`. A `\d ns`
  directive in a loaded file can change the caller's namespace.
  `@[`.k.ns;`name;:;value]` writes a namespace slot through a symbol handle,
  and `nul` is the empty dict for amend (`@[nul;`a;:;1]`).

## Arrays, verbs, and common builtins

```k
!10                    / 0 1 2 ... 9
+/!10                  / sum -> 45
#x                     / count / length
*x   |x                / first / reverse
x#y  x_y               / take / drop
x@i  x[i]              / index
{x*x}'1 2 3 4          / each -> 1 4 9 16
f:{x+y*z}   f[1;2;3]   / 7
d:.()                  / dict; d[`key]:value or d.key:value
."1+2"                 / eval string -> 3
```

Useful verbs/builtins (`doc/ref.md` has the full list): `+ - * % ! & | < >
= ~ , # _ ^ ? @ . $`; `!` also enumerate/binomial depending on valence;
`ic`/`ci` convert char/i32 bytes (`ci` accepts i32 scalar values; build
`bmap:ci !256` for byte vectors); `bh`/`hb` hex; `ss` string search;
`jk`/`kj` JSON; `0:` lines/CSV, `6:` bytes, `1:` binary K data,
`5:` printable; `"" 4:` shell; `3:`/`4:` IPC; `timer`; `del`/`rename`.

gk has **no native HTTP/WebSocket/socket-server builtins**; gkapl wraps
curl via shell (`⎕http`/`⎕curl`/`⎕ws`) and provides its own APL layer.

## I/O, serialization, IPC, timers

- `0:path` reads lines; `path 0:lines` writes lines; `0:` left args handle
  CSV/fixed-width formats.
- `1:path` reads K data; `path 1:data` writes K data (binary serialization).
- `6:path` reads all bytes; `path 6:data` writes bytes (truncates);
  prepend `,path` to append. `"" 0:data`/`"" 4:` write raw stdout.
- `"" 4:cmd` runs a synchronous shell command returning output lines
  (nonzero exit raises a domain error); `"" 8:cmd` returns
  `(status;stdoutLines;stderr)`.
- IPC: `(host;port) 4:msg` sync ask / `h 3:msg` async send / `h 4:msg`
  sync receive / `3:h` close; server `\m i PORT` with `.m.g`/`.m.s`/`.m.c`
  handlers (peer handle `.z.w`). Wire format is binary K `bd` payloads; an
  undecodable sync reply raises instead of hanging the caller.
- Timers: `timer (secs;callback)` ticks only at the top-level REPL prompt
  (service scripts keep stdin open); `\t expr` times one expression.
- Namespaces use absolute paths: `\d .k.gkapl`, `\d .k.crypto`, etc.;
  sibling references need absolute paths; `\d` alone shows the current
  namespace and `\d .` is a parse error.

## Working with gk as an agent

1. **Run what you write.** Use `bin/gk -q` with a piped expression or a temp
   `.k` file, and inspect actual output; gk's REPL prints each top-level
   value automatically.
2. **Think in vectors.** Prefer `+/`, `+\`, `'`, `@`, sorting/grouping and
   array arithmetic; avoid scalar loops. Remember right-to-left parsing.
3. **Check type/shape errors first**: `4:x`, `#x`, `^x` (shape), and `$`
   for formatting; many surprises come from gk's auto-promotion of
   equal-length nested lists to rank-2 arrays or from reserved names.
4. **For gk-specific details** (verb table, adverbs, system commands, IPC,
   timers, JSON/CSV, differences from k3), consult
   `https://github.com/cmh25/gk/blob/master/doc/ref.md` and
   `doc/k3.md`, or the local `docs/GK.md` when working inside gkapl.
5. Inside gkapl, switch the REPL to K mode with a line containing just `\`
   to evaluate gk directly in the same process. gkapl's own APL globals
   live under `.k.gkapl`; prefer loading optional gkapl modules with
   `⎕loadlib 'name'` rather than assuming their K files were loaded.
