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
- Tests: `./t/run_tests` (loads `t/cases.k` and `t/cases_tacit.k`).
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
  `⎕json`/`⎕csv`, `⎕timer`/`⎕timeroff`, `⎕ipc`, `⎕keccak`/`⎕md5`/`⎕sha1`/`⎕sha2`,
  `⎕enc`/`⎕dec`, and `⎕sign` (pure-K Hyperliquid EIP-712/secp256k1 signing). All gk
  reserved builtins are also exposed as `⎕<name>` via `builtins.k`, with raw
  colon verbs `⎕0`..`⎕8` and `⎕gk` for arbitrary gk expressions.
  `⎕service ⍬` returns a script to gk's REPL poll loop so timer and IPC
  server callbacks fire; keep stdin open for service scripts.  See
  `docs/SPEC.md` §9.1.
- **No complex, bignum or rational arithmetic**; i64/f64 only.  `⊂`/`⊃` and
  nested arrays are approximations of gk lists; box drawing is not
  implemented.  `⌸`, `⌺`, `⍣` with function operand/inverse, and most `⎕`
  system functions are not implemented (`⎕IO`, `⎕←`, `⎕`/`⍎` work).  See
  `docs/SPEC.md` §12 for the full list.

## 3. Language quick card

```apl
⍝ comment                    ⋄ / newline = statement separator
x←1 2 3                      ⍝ assignment (quiet)
x[2]  x[1 3]  x[2]←99        ⍝ indexing, indexed assignment (⎕IO default 1)
⎕IO←0                        ⍝ index origin 0 (affects indexing/iota/grade/axis)
2 3⍴⍳6                       ⍝ shape 2 3, values 1..6 row-major
+/⍳5   +\⍳5   +⌿m   +/[1]m   ⍝ reduce/scan/axis (axis numbers follow ⎕IO)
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
2 (+-×) 3                    ⍝ dyadic fork: (2+3)-(2×3) = ¯5
2 (≢,) 3                     ⍝ dyadic 2-train atop: 2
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
4. For language changes add a case to `t/cases.k` (core) or
   `t/cases_tacit.k` (dfns + tacit) in the K format:
   `cs:cs,,("name";"APL source";"expected output")`, then run
   `./t/run_tests` — expected/actual are compared after removing whitespace
   and normalising `¯` to `-`.
5. For missing functionality, check `docs/SPEC.md` first; if a primitive is
   genuinely absent, it can be added in K under `prim.k`/`ops.k`, or a gk
   expression can be evaluated via K mode / helper with `gkapl.runstr`.

## 5. Examples with expected output

```text
2 3⍴⍳6            → 1 2 3 / 4 5 6
+/1 2 3 4 5       → 15
⌽2 3⍴⍳6           → 3 2 1 6 5 4
⍉2 3⍴⍳6           → 1 4 2 5 3 6
1 2 3+.×4 5 6     → 32
1 2 3∘.+4 5       → 5 6 6 7 7 8
⍋3 1 2            → 2 3 1
'abc'⍳'b'         → 2
mean←+/÷≢ ⋄ mean 1 2 3 4 → 2.5
```

(Output lines from the CLI; matrices print one row per line.)
