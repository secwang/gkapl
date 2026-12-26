# gkapl — an APL symbol layer on gk (K)

gkapl is a lightweight APL implementation built **entirely on top of gk**.
gk stays exposed: the loader, REPL, lexer, parser, compiler, primitives,
operators, dfns, tacit trains and tests are all written in **K (gk)**.  The
only non-K files are two tiny POSIX `sh` shims (`bin/gkapl`, `t/run_tests`)
that locate the `gk` binary and `exec` it.

The goal is a pragmatic compatibility layer:

- **GNU APL** is the semantic baseline for symbols, primitives, operators,
  axis rules, `⎕IO`, high minus `¯`, numeric vectors and output formatting;
  GNU APL alternative spellings are accepted (`⍴`/`ρ`, `⍳`/`ι`, `⋄`/`◊`,
  `∊`/`ϵ`, `∼`/`~`, `|`/`∣`).
- **Dyalog-style dfns** are the function model: `{⍺ ⍵}`, guards
  `cond:expr`, `∇`, `⍺⍺`/`⍵⍵` dfn operators (dops), lexical locals, nested
  dfns, local functions.
- **Dyalog tacit programming** (trains): 2-trains (atops), 3-trains
  (forks), and longer trains nested as forks/atops from the right, in
  isolated function positions (parentheses or assignment RHS).
- Classic APL interaction (tradfns, `)OFF`-style quad/command zoo, `⎕`-family
  bloat, line-edited REPL) is deliberately not a goal.

## Requirements

- `gk` — the K interpreter this workspace is built around.  By default
  `bin/gkapl` looks for `../gk/gk` or `gk` on `PATH`; override with
  `GK=/path/to/gk`.
- A POSIX shell for the `bin/gkapl` / `t/run_tests` launchers.  You can
  bypass them: `cd gkapl && GKPATH=.. gk -q gkapl.k -- script.apl`.

Full language reference: [`docs/SPEC.md`](docs/SPEC.md).  Performance notes:
[`docs/PERF.md`](docs/PERF.md).

## Usage

```sh
cd gkapl
./bin/gkapl                 # interactive APL REPL (UTF-8 glyphs)
./bin/gkapl script.apl      # run an APL file
printf '2 3⍴⍳6\n' | ./bin/gkapl   # pipe mode (auto-quiet, no prompts)
```

### REPL behaviour

- Prompt is six spaces (`      `); a multi-line dfn continues with
  `      ..` until braces balance.
- **No line editing** is provided (neither arrows/history nor cursor
  movement); wrap with an external `rlwrap` if desired.  gk's own REPL is
  likewise raw-input based.
- **Blank lines are ignored** and do not exit.
- **EOF (Ctrl-D)** exits (the loader treats consecutive empty reads as EOF;
  typing three empty lines in a row also exits).
- `)OFF`, `)off` or `\\` quits.
- **Mode toggle (like q/k):** type a line containing just `\` to switch
  from APL mode to **K (gk) mode** (prompt `k) `); type `\` again to return
  to APL mode.  In K mode lines are evaluated as K in gk and results are
  printed with K's printable form; a leading simple assignment `name:...`
  is made global automatically (`name::...`) so variables persist across K
  lines.  K mode shares gk's process and namespace, so K helpers and gk
  builtins are directly usable.
- In script/pipe mode (`bin/gkapl file.apl` or redirected stdin) prompts
  are not printed for file arguments.

K remains available at all times: the same gk binary and workspace can still
be used as plain gk (`gk -q`); gkapl loads into the `gkapl` namespace
(`GKPATH=.. gk -q` then `\l gkapl`).

## How it works

```
gkapl.k            pure-K loader / REPL:
                   - reads stdin one line at a time with gk's 0:""
                   - tracks quotes, ⍝ comments and brace depth to assemble
                     multi-line dfns
                   - default APL mode; `\` toggles K (gk) mode; blank lines
                     are skipped; three consecutive empty reads = EOF
                   - script mode reads the file named after `--` with 0:
bin/gkapl          6-line sh shim: locate gk, set GKPATH, exec gk gkapl.k
load.k             package entry, loads the K files below
tab.k              glyph -> token table (generated; includes GNU aliases)
lex.k              UTF-8 APL lexer: numbers (¯, .4, E, J-detection), strings,
                   names, quad names, glyphs, comments, newlines as ⋄
comp.k             parser + compiler: APL tokens -> gk source
                   - right-to-left evaluation, long left scope, strands
                   - assignment (name, indexed, ⎕IO), bracket indexing
                   - dfn compilation (monadic/dyadic closures, guards, ∇,
                     locals, nested dfns, dfn operators with ⍺⍺/⍵⍵)
                   - trains in isolated contexts: 2-train atop, 3-train fork,
                     longer fork/atop nesting from the right
                   - operators: ¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨ ⌸ ⌺ ⍠ plus
                     user-defined operators; axis brackets
prim.k             runtime: function objects, array helpers, primitive pairs
ops.k              operators, rank, axis wrappers, indexing, inner/outer,
                   trains (traatop, trafork, tralist), dfn-operator runtime
run.k              run chunks: split on ⋄/newline, compile, evaluate, format
t/run_tests        sh shim: set GKPATH and run t/run_tests.k
t/run_tests.k      K test runner (whitespace-insensitive comparison)
t/cases.k          core compatibility cases (136)
t/cases_tacit.k    dfn + dop + tacit/train cases (40)
```

### Evaluation model

`gkapl.k` accumulates input, then `gkapl.run` lexes the chunk, splits
top-level statements at `⋄`/newline, compiles each statement to gk source
and evaluates it in gk's `gkapl` namespace via dot-eval.  This gives:

- **functions are values**: every APL function is a gk list of verbs
  `(monadic; dyadic)`; axis-capable functions carry extra hooks
  `(monadic; dyadic; axmon; axdyad)`.
- **APL variables** live as gk variables in the `gkapl` namespace (mangled
  names `v...`; system variables `sIO`, `sCT`, …).  Top-level assignments
  use gk global assignment inside dot-eval, so they persist across lines.
- **dfn locals / ⍺ ⍵ ∇** compile to gk lambda parameters and lexical locals;
  recursion uses the self-binding frame pattern.
- **dfn operators** compile to tagged operator values
  ``(`dop; lambda; arity)``; the lambda takes the two operand function
  pairs and returns a derived function pair.
- **trains** compile to `tralist[(f0;f1;…)]`, which builds an atop for length
  2, a fork for length 3, and nests forks/atops from the right for longer
  trains.  Trains are recognised only in isolated contexts (the whole RHS of
  an assignment, or a fully parenthesised function expression).
- **parser-time name classification**: a name is treated as a function when
  the local-stack says so (dfn locals assigned function values, operands,
  `∇`) or when the gk global currently holds a function pair; otherwise it
  is a value.

## Semantics notes

- Numbers: i64 integers / f64 reals.  Complex (`J`) is recognised by the
  lexer but rejected at parse time; bignums/rationals are not implemented.
- Arrays: gk's native arrays are used (vectors, nested lists, shape via `^`).
  gk automatically treats equal-length nested lists as rectangular arrays;
  APL's weaker nesting/boxing distinction is only approximated
  (`⊂`/`⊃`, nested display).  This is the main known array-model divergence.
- Axis indices follow `⎕IO` as in GNU APL; default `⎕IO` is 1.
- Output uses APL high minus `¯`; negative zero prints as `0`.
- Trains: 2-train `(f g)`: monadic `f g ⍵`, dyadic `f (⍺ g ⍵)`.
  3-train fork `(f g h)`: monadic `(f ⍵) g (h ⍵)`, dyadic
  `(⍺ f ⍵) g (⍺ h ⍵)`.

## Status / known limitations

Implemented and covered by the K test suite (176 cases):

- core arithmetic, comparisons, match/tally/depth, residue/log/power/circle,
  factorial/binomial, lcm/gcd, nand/nor, nub sieve (`≠`);
- `⍴ ⍳ , ⍒ ⍋ ⌽ ⊖ ⍉ ↑ ↓ ⊂ ⊃ ∊ ⍷ ⍸ ⌷ ⍕ ⍎ ⊥ ⊤ ⍟ ⌹ ∪ ∩ ∼ ⊣ ⊢ ⎕←`;
- operators `¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨` including rank 0/1/general, dyadic
  rank, active axis for reduce/scan/reverse/rotate, inner/outer products
  (vectors and rank-2 matrices), power with integer exponent;
- bracket indexing (scalar/vector/elided axes), indexed assignment,
  `⎕IO`, `⎕←` display, `⎕`/`⍎` execute;
- Dyalog dfns: monadic/dyadic, guards, `∇`, locals, nested dfns, local
  functions, dfn operators (monadic and dyadic dops), named dops;
- Dyalog trains: 2-train atop, 3-train fork, longer trains, parenthesised
  and assigned trains, trains mixed with dfns/operators;
- REPL mode toggle between APL and K (gk), blank-line tolerant, file/pipe
  execution.

Not implemented (some return `NYI` or `DOMAIN ERROR`):

- complex arithmetic, bignum/rational exact arithmetic;
- full nested-array/box semantics and APL box-drawing display;
- `⌸` key, `⌺` stencil, `⍠` variant (parsed, runtime stubs);
- `⍣` with a function operand / inverse (`f⍣¯1`);
- Agh-forks (array left tine in a train) and trains of `⍣`-style derived
  chains beyond the implemented nesting rule;
- `⌹` rectangular least-squares (square inverse/solve uses gk `inv`);
- tradfns, namespaces, `→` branch, most `⎕` system functions (`⎕FIO`,
  `⎕JSON`, `⎕SQL`, `⎕CR`, `⎕FX`, …) — only `⎕IO`, `⎕←`, `⎕`/`⍎` are wired;
- GNU APL's 1-element `⊤`/`⊥` edge cases, collating-sequence grade, etc.;
- exact APL display alignment / `⎕PP` precision control;
- division by zero currently exposes gk's infinities instead of APL
  `DOMAIN ERROR`;
- interactive line editing (arrows/history/cursor) — intentionally dropped.

## Tests

```sh
./t/run_tests        # pure sh + K: sets GKPATH and runs gk -q t/run_tests.k
# => passed 176/176
```

- `t/cases.k` (136): core primitives, operators, axis, indexing, system
  variables, plus a handful of cherry-picked GNU APL `src/testcases` blocks
  (`tc:...`).  GNU APL testcases that rely on nested-array boxes, complex
  numbers, system functions or tradfns are deliberately not imported.
- `t/cases_tacit.k` (40): Dyalog dfn/dop examples (Mean, factorial,
  Fibonacci, GCD, sort, guards, recursion, operators, nesting) and tacit
  train cases (2-train, 3-train, dyadic forks, atops, dfn+train pipelines).
- The K runner removes whitespace and normalises `¯` to `-` before
  comparing expected and actual output.

## Relationship to gk

Everything APL-specific here is ordinary K loaded into gk; you can read and
call the helpers directly (e.g. `gkapl.lex`, `gkapl.pe`, `gkapl.oprank`,
`gkapl.tralist`).  The REPL itself is K: `gkapl.k` uses gk's `0:""` (read
one stdin line) and `.` (evaluate a K string) inside a K loop, so input,
parsing, evaluation, the APL↔K mode switch and output all stay inside gk.
If a future feature cannot be expressed in K (for example a missing
primitive that would be prohibitively slow in a wrapper), the escape hatch
is to change gk itself, keeping the K layer as the public surface.
