# gkapl — an APL symbol layer on gk (K)

gkapl is a lightweight APL implementation built **entirely on top of gk**.
gk stays exposed: the APL layer, the loader and the REPL are all written in
K (gk).  The only non-K piece is a 6-line POSIX `sh` shim (`bin/gkapl`) that
locates the `gk` binary and `exec`s it on `gkapl.k`; there is no Python and
no C/C++ code in this project.

The goal is a pragmatic compatibility layer:

- **GNU APL** is the semantic baseline for symbols, primitives, operators,
  axis rules, `⎕IO`, high minus, etc.  Both GNU APL spellings such as `⍴`/`ρ`
  and `⍳`/`ι` are accepted.
- **Dyalog-style dfns** are the function model: `{⍺ ⍵}`, guards `cond:expr`,
  `∇`, `⍺⍺`/`⍵⍵` dfn operators (dops), lexical locals, nested dfns.
- Classic APL interaction (tradfns, `)OFF`-style commands, `⎕`-family bloat)
  is deliberately not a goal.

## Requirements

- `gk` — the K interpreter this workspace is built around.  By default
  `bin/gkapl` looks for `../gk/gk` or `gk` on `PATH`; override with
  `GK=/path/to/gk`.
- A POSIX shell for the `bin/gkapl` and `t/run_tests` launchers.  You can
  bypass them entirely and run `GKPATH=.. gk -q gkapl.k -- script.apl`.

## Usage

```sh
cd gkapl
./bin/gkapl                 # interactive APL REPL (UTF-8 glyphs, readline)
./bin/gkapl script.apl      # run an APL file (one statement per line, or blocks)
printf '2 3⍴⍳6\n' | ./bin/gkapl   # filter / pipe mode
```

Inside the REPL `)OFF`, `)off` or `\\` quits; empty lines and `)CLEAR` are
ignored.  Braces may span lines (a dfn can be typed over several lines).

K remains available: the same gk binary and workspace can still be used as
plain gk (`./gk`); gkapl loads into the `gkapl` namespace (`\l gkapl` with
`GKPATH` pointing at the parent directory).

## How it works

```
gkapl.k            pure-K loader / REPL: reads stdin a line at a time with
                   0:"", tracks string/comment/brace state, accumulates
                   multiline dfns, runs chunks, prints prompts/results
bin/gkapl          6-line sh shim: locate gk, set GKPATH, exec gk gkapl.k
load.k             package entry, loads the K files
tab.k              glyph -> token table (generated; includes GNU aliases ρ ι ◊)
lex.k              UTF-8 APL lexer: numbers (¯, .5, E, J-detection), strings,
                   names, quad names, glyphs, comments, newlines as ⋄
comp.k             parser + compiler: APL tokens -> gk source
                   - right-to-left evaluation, long left scope, strands
                   - assignment (name, indexed, ⎕IO), bracket indexing
                   - dfn compilation (monadic/dyadic closures, guards, ∇,
                     locals, nested dfns, dfn operators with ⍺⍺/⍵⍵)
                   - operator parsing: ¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨ ⌸ ⌺ ⍠ and
                     user-defined operators; axis brackets
prim.k             runtime: function objects, array helpers, primitive pairs
ops.k              operators, rank, axis wrappers, indexing, inner/outer
run.k              run chunks: split on ⋄/newline, compile, evaluate, format
t/run_tests        sh shim: set GKPATH and run t/run_tests.k
t/run_tests.k      K test runner (whitespace-insensitive comparison)
t/cases.k          curated compatibility cases (153, incl. ported GNU APL tc)
```

### Evaluation model

`gkapl.k` reads a line at a time from stdin (`0:""` in gk reads one line),
tracks braces/quotes so multi-line dfns are accumulated, and hands the chunk
to `gkapl.run` (or runs a script file given after `--`).  `gkapl.run` receives
an APL line (or block), lexes it, splits top-level
statements at `⋄`/newline, compiles each statement to gk source, and
evaluates it in the `gkapl` namespace inside gk.  This gives:

- **functions are values**: every APL function is a gk list of verbs
  `(monadic; dyadic)`; axis-capable functions carry additional axis hooks
  `(monadic; dyadic; axmon; axdyad)`.
- **APL variables** live as gk variables in the `gkapl` namespace (mangled
  names `v...`; system variables `sIO`, `sCT`, ...).  Top-level assignments
  use gk global assignment inside gk's dot-eval, so they persist across lines.
- **dfn locals / ⍺ ⍵ ∇** compile to gk lambda parameters and lexical locals;
  recursion uses the self-binding frame pattern (closures see the shared
  `self` list).
- **dfn operators** compile to tagged operator values
  ``(`dop; lambda; arity)`` where the lambda takes the two operand function
  pairs and returns a derived function pair.
- **parser-time name classification**: a name is treated as a function when
  the local-stack says so (dfn locals assigned function values, operands,
  `∇`) or when the gk global currently holds a function pair; otherwise it
  is a value.  This matches APL's dynamic function/array name behaviour for
  the common cases.

## Semantics notes

- Numbers: i64 integers / f64 reals.  Complex (`J`) is recognised by the
  lexer but rejected at parse time; bignums/rationals are not implemented.
- Arrays: gk's native arrays are used (vectors, nested lists, shape via `^`).
  gk automatically treats equal-length nested lists as rectangular arrays;
  APL's weaker nesting/boxing distinction is only approximated
  (`⊂`/`⊃`, nested display).  This is the main known array-model divergence.
- Axis indices follow `⎕IO` as in GNU APL; default `⎕IO` is 1.
- Output uses APL high minus `¯`; numbers are printed with gk's formatting.

## Status / known limitations

Implemented and covered by `t/run_tests.py`:

- core arithmetic, comparisons, match/tally/depth, residue/log/power/circle,
  factorial/binomial, lcm/gcd, nand/nor;
- `⍴ ⍳ , ⍒ ⍋ ⌽ ⊖ ⍉ ↑ ↓ ⊂ ⊃ ∊ ⍷ ⍸ ⌷ ⍕ ⍎ ⊥ ⊤ ⍟ ⌹ ∪ ∩ ∼ ⊣ ⊢ ⎕←`;
- operators `¨ / ⌿ \ ⍀ . ∘. ⍤ ⍣ ∘ ⍨` including rank 0/1/general, dyadic
  rank, active axis for reduce/scan/reverse/rotate, inner/outer products
  (vectors and rank-2 matrices), power with integer exponent;
- bracket indexing (scalar/vector/elided axes), indexed assignment,
  `⎕IO`, `⎕←` display, `⎕`/`⍎` execute;
- Dyalog dfns: monadic/dyadic, guards, `∇`, locals, nested dfns, local
  functions, dfn operators (monadic and dyadic dops), named dops.

Not implemented (some return `NYI` or `DOMAIN ERROR`):

- complex arithmetic, bignum/rational exact arithmetic;
- full nested-array/box semantics and APL box-drawing display;
- `⌸` key, `⌺` stencil, `⍠` variant (parsed, runtime stubs);
- `⍣` with a function operand / inverse (`f⍣¯1`);
- `⌹` rectangular least-squares (square inverse/solve uses gk `inv`);
- tradfns, namespaces, `→` branch, most `⎕` system functions (`⎕FIO`,
  `⎕JSON`, `⎕SQL`, `⎕CR`, `⎕FX`, …) — only `⎕IO`, `⎕←`, `⎕`/`⍎` are wired;
- GNU APL's 1-element `⊤`/`⊥` edge cases, collating-sequence grade, etc.;
- exact APL display alignment / `⎕PP` precision control;
- division by zero currently exposes gk's infinities instead of APL
  `DOMAIN ERROR`.

## Tests

```sh
./t/run_tests        # pure sh + K: sets GKPATH and runs gk -q t/run_tests.k
# => passed 153/153
```

`t/cases.k` holds the curated cases in K: core primitives, operators, axis,
indexing, dfns/dops and a handful of cherry-picked GNU APL `src/testcases`
blocks (`tc:...`).  The runner compares actual and expected output after
removing whitespace and normalising `¯` to `-`; GNU APL testcases that rely
on nested-array boxes, complex numbers, system functions or tradfns are
deliberately not imported.

## Relationship to gk

Everything APL-specific here is ordinary K loaded into gk; you can read and
call the helpers directly (e.g. `gkapl.lex`, `gkapl.pe`, `gkapl.oprank`).
The loader itself is K too: `gkapl.k` uses gk's `0:""` (read one stdin line)
in a K loop, so input, parsing, evaluation and output all stay inside gk.
For nicer line editing, wrap with `rlwrap ./bin/gkapl`.
If a future feature cannot be expressed in K (for example a missing primitive
that would be prohibitively slow in a wrapper), the intended escape hatch is
to change gk itself, keeping the K layer as the public surface.
