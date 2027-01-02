# gkapl Language Specification (working reference)

gkapl is an APL surface layer implemented in K on top of gk.  This document
describes the language as implemented by the current K sources (`std/lex.k`,
`std/comp.k`, `std/prim.k`, `std/ops.k`, `std/ix.k`, `std/registry.k`, `std/run.k`).  It is a working reference for the
supported subset; divergences from GNU APL / Dyalog APL are listed at the end.

## 1. Execution model

- A **session** is one gk process.  Every APL line (or file chunk) is lexed,
  parsed, compiled to gk source, and evaluated inside gk in the `gkapl`
  namespace.
- APL **global variables** live as gk variables in the `gkapl` namespace
  (mangled names starting with `V`; `sIO` is a fixed 0 index-origin stub, `sPP` is print precision).
  They are shared by all APL code in the same gk process, including inside
  dfns (read access), until the gk process exits.
- **Dfn locals** compile to gk lambda locals: fresh per call, lexical.
  Scope information lives in one scope stack (top-level vs dfn frame plus
  local names); local/global assignment and name lookup inspect that same
  record.
- **Runtime name resolution**: a name's class (function vs array/operator)
  is checked at execution time; recursion, mutual calls, forward references,
  and a name changing between array, function and operator all follow the
  current value.  gkapl has one mode: each dfn keeps one record per dfn id
  in the lazy table `lz` holding its lexer tokens, definition context and
  mode until its monadic or dyadic body is first called; that call compiles
  the body to gk source and caches the lambda where safe, releasing the
  input tokens/context/mode once both valences are built, retaining the
  compiled source; display compiles the needed body on demand.  Expressions
  that involve global or ambiguous local names emit runtime class checks
  (`isfn` / `isopv` / `gcls`), so later global reassignments and forward
  references select the right compiled branch without recompilation.  After
  each top-level statement is compiled, the temporary dfn compiler tables
  (`dfninner` / `dfnval`) are dropped; no error-frame dfn source tables are
  retained.  gkapl has one mode: `--debug` is not a
  launcher option (it is passed on as an ordinary argument, treated as a
  script name) and `GKAPL_DEBUG` is not read.
- **Standard library vs optional lib modules**: `load.k` loads `std/` by
  default (kernel `prim`/`ops`/`ix`/`lex`/`registry`/`gk`/`assert`/`comp`/
  `run`, script engine `script.k`, and default system layers `builtins`/
  `crypto`/`re`/`sys`).  Optional packages (`dfns`, `gkapldb`, `sql`) live in
  `lib/<name>/<name>.gkapl` and are loaded explicitly with `⎕loadlib 'name'`
  (or `gkapl.loadlib` in K mode; `'lib'`/`'all'` loads every optional
  package; `'std'`/`'utils'`/`'sys'`/`'builtins'`/`'crypto'`/`'re'` are
  already-loaded no-ops).  A sibling `<name>.k` backend, when present, loads
  automatically after the APL entry.  `load.k` is idempotent and
  can be loaded from another K process at any time to run `.gkapl` scripts
  via `gkapl.runfile` / `⎕runfile`.
- **K mode** (toggled from the REPL) evaluates K in the root `.k` namespace
  of the same gk process, so K variables, gk builtins and the gkapl package
  helpers are directly reachable.  APL globals are not visible as bare names
  in K; they live under the `gkapl` namespace (`gkapl.V...`).
- Functions are first-class values (see §5).

## 2. Lexical structure

Input is UTF-8 bytes.  The lexer produces tokens for numbers, strings,
identifiers, quad names, glyphs, punctuation, and newlines (newline = `⋄`
statement separator).

### 2.1 Comments and separators

- `⍝` starts a comment to end of line.
- A source starting with `#!` skips that first line (shebang); `#` is not a
  comment elsewhere.  Script files and loaded packages may therefore begin
  with `#!/usr/bin/env gkapl`, and file:line error locations still count
  the shebang line.
- `⋄` and newline separate statements.  Inside a dfn, newline and `⋄` both
  separate dfn clauses/statements.
- `;` separates bracket index axes (inside `[...]`).

### 2.2 Numbers

- Integers (i64) and reals (f64): `1`, `2.5`, `.5`, `¯3.14` (high minus),
  exponent `1.5e¯3` / `1E5`.
- A run of adjacent numeric tokens forms one numeric vector; if any item is
  real the whole vector is real.
- `J` complex literals are tokenised and rejected with `COMPLEX`.
- Bignums and rationals are not supported.

### 2.3 Strings and characters

- `'...'` is a character vector (UTF-8 bytes); `''` inside denotes one quote.
- There are no double-quoted strings in APL source.
- Monadic `⍕` / output print strings without quotes.

### 2.4 Identifiers

- Names start with an ASCII letter, `_` or `∆`, followed by letters, digits,
  `_` or `∆`.  Names are case-sensitive.
- Quad names: `⎕` followed by letters/digits (`⎕IO`, `⎕PP`, ...).  Bare `⎕`
  is monadic execute; `⎕←` is display.
- Reserved special tokens: `⍺ ⍵` (left/right argument), `⍺⍺ ⍵⍵` (operator
  operands), `∇` (self), `∇∇` (reserved), `⍬` (empty numeric vector).

### 2.5 Glyphs

Primitive/operator glyphs are listed in §7 and §8.  GNU APL alternative
spellings accepted by the lexer:

| canonical | accepted aliases |
|---|---|
| `⍴` | `ρ` (U+03C1) |
| `⍳` | `ι` (U+03B9) |
| `∊` | `ϵ` |
| `∼` | `~` |
| `∣` | `\|` |
| `⋄` | `◊` |

## 3. Syntax and parsing

- APL expressions evaluate **right to left**.  A dyadic function consumes the
  value immediately to its left and the entire expression to its right;
  monadic functions consume the expression to their right.
- Juxtaposed values form a **strand**: `1 2 3` (numeric vector),
  `(1 2)(3 4)` (nested items), `'ab' 'cd'`.  A scalar adjacent to a vector
  is kept as a strand item (nesting is subject to gk's array model, §9).
  A dfn or named function that is not applied, written after a value, is a strand item:
  `'total' {+/⍵}` is a two-item list, and `(p[1]) 1 2 3` calls the dfn.
  `1 {⍺+⍵} 2` stays a dyadic call, because the function has a right argument.
- **Assignment** `name←expr`, chained `a←b←expr`, indexed
  `name[i;j]←expr`, multiple/destructuring `(a b c)←...` and
  `(d k)(t q)←...`, modified `x f←y` / `x f⍨←y`, indexed modified
  `x[i]f←y` (including rank > 1 and elided axes), and multi-target modified forms are supported.  A
  single-item right argument extends across targets (`(a b)←7`);
  nested groups distribute recursively.  Modified assignment returns the
  RHS pass-through value.  A name-only LHS is multiple assignment; use a
  primitive/derived function or `f∘⊢←` for modified assignment with a
  named function.  Assignment is quiet (no display).  **Index origin is
  always 0, following gk; `⎕IO` is not supported.**  Do not write
  `⎕IO←0`: any assignment to `⎕IO` is a syntax error (a bare `⎕IO` read
  only returns the fixed value `0`).
- **Indexing** is postfix: `x[i]`, `x[i;j]`, elided axes `x[;2]`, vector
  indices `x[1 3]`, and assignment to selected positions.  **Index origin
  is always 0**, following gk; there is no configurable origin and `⎕IO`
  is not supported.
- **Function application by brackets**: `f[a]` applies monadically, `f[a;b]`
  dyadically (also used for user functions and derived functions).
- **Axis brackets** immediately after a primitive/derived function:
  `+/[0]m`, `+\[1]m`, `⌽[0]m`, `a⌽[1]m`.  Axis numbers are always
  0-based (following gk; `⎕IO` is unsupported).
- **Dfn literals** `{...}` may span lines in scripts and the REPL; inside a
  dfn, newline and `⋄` are equivalent statement separators.
- **Trains** (§6) form in isolated function contexts (assignment RHS or
  parenthesised function expression) and from a leading sequence of function
  units in an expression (`f g h x` is `(f g h) x`).  After a value,
  parsing remains right-to-left (`x f g y` is `x f (g y)`).  Because leading
  function sequences form trains, parenthesise nested leading compositions
  when needed (`⍕(⍴x)`).

## 4. Values and types

| kind | representation |
|---|---|
| numeric scalar | i64 integer or f64 real |
| character scalar | one byte/character |
| character vector | string (gth char vector) |
| numeric/character array | gk vector or nested list; shape via `⍴`, rank from shape |
| nested array | gk nested list (APL nesting distinction approximated) |
| function | gk list `(monadic; dyadic)`; axis-capable functions are `(m;d;axm;axd)` |
| operator (dop) | tagged list: symbol `dop`, a lambda, and an arity integer |

Scalar extension applies in conformable dyadic scalar functions; shapes must
otherwise be equal, with `RANK ERROR` for rank mismatch and `LENGTH ERROR`
for shape mismatch.

## 5. Dfns (Dyalog-style)

- `{⍵+1}` monadic; `{⍺+⍵}` dyadic; a dfn with no occurrence of `⍺` also
  accepts a dyadic call and ignores the left argument.  Calling a dfn that
  mentions `⍺` monadically raises `VALUE ERROR` unless it has a default left
  argument.
- **Multiline bodies**: the body may span lines.  Physical newlines, `⋄` and
  `◊` are equivalent statement separators; blank lines and `⍝` comments are
  ignored.
- **Commit order (hard rule)**: local assignments and guards may be
  interleaved in any order.  The first unguarded expression encountered
  evaluates and commits the result immediately; subsequent clauses are
  unreachable.  This includes bare side-effect calls: a clause such as
  `⎕sleep 100`, `⎕fdel p`, or `mkdir ...` commits its return value and skips
  every later clause, so assign such calls to a temporary (for example
  `z←⎕sleep 100`) when execution must continue.  Clauses remaining after a
  committing clause trigger a compile-time warning on stderr (silence it with
  `GKAPL_NOWARN_DFN=1`).  If a guard is true, its expression is evaluated
  and commits immediately, and later clauses are skipped.  Assignments
  execute as statements and do not commit a result early.  `⎕←` returns
  its value, so a clause that starts with `⎕←` commits like any other
  expression (`{⎕←⍵ ⋄ ⍵+1} 5` prints `5` and returns `5`).  If the final
  clause is an assignment and no guard matched, the assigned value is
  returned.
- **Guards**: `cond: expr`.  Guards are tested in order; the first true guard
  returns its expression; an unguarded expression is the default result.  If
  no guard matches and there is no default result or trailing statement,
  `DOMAIN ERROR` is raised.  Leading assignments execute first.
- **Default left argument**: `⍺←expr` at the start of a clause gives `⍺` a
  default when the dfn is called monadically; `expr` is evaluated only in
  the monadic call.  In a dyadic call `⍺` is the caller's left argument and
  the default clause is skipped.
- **Locals**: a plain assignment (`a←...`, `(a)←...`, or `(a b)←...` of
  only names) anywhere in a dfn body makes that name local for the whole
  dfn, including a modified assignment that appears earlier.  Assignments
  inside nested braces do not count.  Reading a name that is not local
  resolves to the enclosing dfn frame, then to the global.
- **Modified assignment and scope**: `name f←` does not itself localise
  `name`.  If this dfn plain-assigns `name`, the update is local.  If an
  enclosing dfn has already localised `name`, the update is a new inner
  local and changes neither the enclosing value nor the global.  Otherwise
  it updates the global.  An undefined name is `VALUE ERROR`.  The result
  is still the right argument.  `name∘←` is the explicit global replacement
  and remains scalar-only.
- **Recursion**: `∇` inside a dfn denotes the dfn itself (monadic or
  dyadic according to usage).  Self-reference uses a shared frame cell so
  the derived function sees itself.
- **Branch arrows and labels**: inside a dfn, a clause `label:` (a name
  followed by `:`) defines a jump target; `→label` branches to it,
  `→cond/label` branches when `cond` is true, and `→0` (or a guard result
  `cond:→label`) branches conditionally.  Branching to `0` returns from the
  dfn with the last assigned/expression value (`⍵` initially).  A false
  branch condition continues with the next clause.
- **Nested dfns and local functions**: a dfn may contain inner dfns and
  local function definitions (`f←{...}`); closures capture outer locals.
  Local function-valued variables are tracked by the parser for later calls.
- **Dfn operators (dops)**: a dfn containing `⍺⍺` and/or `⍵⍵` is an
  operator.  `⍺⍺` is the left operand function, `⍵⍵` the right operand
  function (a dop using `⍵⍵` is dyadic, otherwise monadic).  Operands are
  applied as normal functions and may themselves be primitives, dfns,
  derived functions, or named function values.  Dops may be:
  - inline in operator position: `+{⍺⍺/⍵}1 2 3`;
  - assigned to a name and used as an operator: `op←{⍺⍺/⍵}` then
    `+ op 1 2 3`;
  - dyadic: `x f {⍺⍺ ⍵⍵ ⍵} g y`.
  Inside a dop, `∇` denotes the derived function; `∇∇` is not implemented.
- Dfns have no control-flow keywords, tradfns, namespaces or `⎕FX`.
  Inside a dfn, `name∘←expr` performs a **global assignment** of a scalar
  (Dyalog `∘←`).  Ordinary `name←expr` stays local.  Modified `name f←`
  follows the scope rule above.

## 6. Tacit programming (trains)

A sequence of function units (primitives, derived functions, dfns, named
functions) forms a train:

- **2-train (atop)** `(f g)`:
  - monadic: `f g ⍵`
  - dyadic: `f (⍺ g ⍵)`
- **3-train (fork)** `(f g h)`:
  - monadic: `(f ⍵) g (h ⍵)`
  - dyadic: `(⍺ f ⍵) g (⍺ h ⍵)`
- **Agh-fork** `(A g h)` (array left tine): `A` is a constant function;
  - monadic: `A g (h ⍵)`
  - dyadic: `A g (⍺ h ⍵)`
- **Longer trains** nest from the right:
  - even length: `atop(f0, train(rest))`
  - odd length: `fork(f0, f1, train(rest after f0,f1))`

Accepted contexts:

- assignment RHS: `mean←+/÷≢`; then `mean 1 2 3 4` → `2.5`;
- parenthesised function expression applied or assigned:
  `(+/÷≢) 1 2 3 4`, `f←(⊢-≢)`, `(1=×) 13.4`, `(2 / ⍳) 3`;
- leading inline trains: `+/÷≢ 1 2 3` → `2`, `-+÷ 4` → `¯3.75`;
- trains may contain operators (`+/` is one function unit), dfns, and named
  functions; e.g. `(+⌈⌊) 2.5` → `2.5`, `2 (+-×) 3` → `¯1`;
- a parenthesised train may place an array between functions.  The array is
  a constant function: `(⊢-1+≢)1 2 3` is `¯3 ¯2 ¯1`, and
  `1 3 5(⊢-1+⍸)0 1 2 3 4 5 6` is `¯1 ¯1 0 0 1 1 2` (`⍺⍸⍵` is unchanged:
  the count of elements `≤`).  The rightmost tine is still a function, so
  `(⊢-1)` is the value `¯1`.  Outside parentheses an array ends the train,
  and the rest stays right-to-left: `⊢-1+≢ 1 2 3` is `¯4`.

Because a leading function sequence is parsed as a train, write parentheses
for nested leading composition: `⍕(⍴x)` rather than `⍕⍴x`.

## 7. Primitive functions

Legend: M = monadic, D = dyadic.  "error" means monadic/dyadic `VALENCE
ERROR` (or `NYI` where noted).

| glyph | name | M | D |
|---|---|---|---|
| `+` | plus | conjugate (identity on reals) | add |
| `-` | minus | negate | subtract |
| `×` | times | signum | multiply |
| `÷` | divide | reciprocal (any zero is `DOMAIN ERROR`) | divide (`x÷y`; zero divisors give `DOMAIN ERROR`, except `0÷0=1`) |
| `⌈` | ceiling | ceiling | maximum |
| `⌊` | floor | floor | minimum |
| `\|` / `∣` | abs | absolute value | residue (`x\|y = y-x×⌊y÷x`) |
| `!` | binom | factorial | binomial `x!y = y choose x` |
| `○` | circle | pi times | circle functions (codes 0..7, ¯1..¯7, 9..12, ¯9, ¯10; 8/¯8/¯11/¯12 need complex results and raise `COMPLEX`; other codes `DOMAIN ERROR`) |
| `∧` | and | error | lcm (boolean AND) |
| `∨` | or | error | gcd (boolean OR) |
| `⍲` | nand | error | boolean NAND |
| `⍱` | nor | error | boolean NOR |
| `<` | less | error | less than |
| `≤` | le | error | ≤ |
| `=` | equal | error | = |
| `≥` | ge | error | ≥ |
| `>` | greater | error | > |
| `≠` | neq | nub sieve (first-occurrence mask) | not equal |
| `≡` | match | depth | match (1/0) |
| `≢` | notmatch | tally | not-match (1/0) |
| `⍴` / `ρ` | rho | shape | reshape (cycles data; fill for empty; `⍬⍴x` is a scalar; a leading 0 axis collapses) |
| `,` | comma | ravel (flatten) | catenate (basic vectors/atoms) |
| `⍪` | comma1 | identity | catenate along first axis (vectors and matching higher-rank arrays) |
| `⌽` | rev | reverse last axis | rotate last axis (`a⌽x` left by `a`; array `a` matches the frame shape) |
| `⊖` | rev1 | reverse first axis | rotate first axis (array `a` matches the trailing shape) |
| `⍉` | transpose | reverse axes | generalized transpose (`p⍉x`, always 0-based; permutations transpose axes, repeated labels diagonalize the grouped axes) |
| `↑` | take | first item | take (left length = rank; negative counts from the end; scalar left applies to the first axis; scalar right extends to the left shape) |
| `↓` | drop | error | drop (left length = rank; scalar left applies to the first axis) |
| `⊂` | enclose | box (enlist approximation) | GNU APL/APL2 partition of `x` along its last axis by mask `a` (non-negative integer scalar/vector matching the last-axis length; new group on `a[i]>a[i-1]`, zeros drop items; scalar/1-item extends; `⊂⍨` via commute; higher-rank right arguments partition every leading cell) |
| `⊃` | pick | first / disclose approximation | pick by index path |
| `⌷` | index | error | index (same as pick, basic) |
| `∊` | member | enlist / flatten | membership |
| `⍷` | find | error | find pattern in vector (`x⍷y`) |
| `⍸` | interval | where (indices of 1s, always 0-based) | interval index (Dyalog/GNU count semantics) |
| `⍳` / `ι` | iota | index generator (scalar `n` or shape vector, 0-based; vector shape returns coordinate items) | index of (vector `x`, not found = `≢x`, 0-based) |
| `⍋` | gradeup | grade ascending (always 0-based) | grade by collating sequence `a` (character/symbol vector) |
| `⍒` | gradedown | grade descending | grade by collating sequence `a` (character/symbol vector) |
| `⍕` | format | format value to characters | numeric format (precision `p` or width/precision `w p`; `p` in 0..9) |
| `⍎` | execute | execute APL string; a root call of an assignment or monadic `⊣` returns the value and does not display it | NYI (GNU APL raises `VALENCE ERROR`) |
| `⌹` | domino | reciprocal / vector, square inverse, rectangular pseudo-inverse | least-squares solve `x⌹y` for scalar/vector/rank-2 `y` (normal equations for tall `y`) |
| `⊥` | decode | error | base-value decode (`a⊥x`) |
| `⊤` | encode | error | encode (`a⊤x`, scalar or vector bases) |
| `⍟` | loga | natural logarithm | logarithm base `x` |
| `?` | roll | roll random (`?0` real in [0,1); `?n` integer in `0..n-1`; numeric arrays roll each item; empty arrays stay empty; negative or non-integer arguments are `DOMAIN ERROR`) | deal `m?n` distinct (scalar `m` and `n`) |
| `⋆` | power | error | power `x⋆y` |
| `∪` | union | unique (order-preserving) | union |
| `∩` | inter | error | intersection (left order) |
| `∼` / `~` | without | not (`1` where `x=0`, `0` elsewhere; empty maps to itself) | items of `x` not in `y` |
| `⊣` | left | Hide: scalar `0`; a root call does not display | return left argument |
| `⊢` | right | identity | return right argument |
| `⎕←` | display | print the value and return it; a root call prints once | error |
| `⍬` | zilde | empty numeric vector | — |

Notes:

- Numeric/simple arrays use gk recursion for most arithmetic; scalar
  extension and shape checks follow APL conformability (`RANK ERROR` for
  rank mismatch, `LENGTH ERROR` for equal-rank shape mismatch).  Monadic
  `⍳n` always returns an i64 integer vector, for both integer and
  integer-valued real `n` (`⍳3` and `⍳3.0` have the same type).  Integer
  literals cover the full signed 64-bit range
  `¯9223372036854775808`..`9223372036854775807`; literals outside that
  range raise `DOMAIN ERROR` (float literals use `.` or `e`).  Integer
  `+`, `-`, `×` are exact within i64, including reduce/scan
  (`+/`, `+\`, `×/`, `×\`), and raise `DOMAIN ERROR` on overflow instead
  of promoting to f64.  The i64 boundary values (gk `0Ij`/`0Nj`/`-0Ij`
  bit patterns) display as their decimal integers.
- `⌽ ⊖ ⌽[axis] a⌽[axis]` and `+/[axis]`, `+\[axis]` are axis-capable;
  an axis outside `0..rank-1` raises `AXIS ERROR`, as does an invalid
  transpose permutation.  Seeded scan accepts the same axis:
  `s +\ [k] y` and `+\ [k][s;y]`.
- Numeric match `x≡y` compares int/real values numerically (`1≡1.0` is 1)
  while preserving shape and rank.  `x≢y` is its negation.  Membership and
  set operations accept mixed integer/float widths.  `x⋆y` preserves i64 for
  integer base and non-negative integer exponent when exact/in range;
  `⍸` and interval index accept integer-valued reals and mixed int/real
  operands.
- Monadic `!` raises `DOMAIN ERROR` when the i64 result would overflow
  (`!21`); there are no bignums.  Monadic `⌹` on a singular matrix (or a
  singular normal matrix in the least-squares path) raises `DOMAIN ERROR`.
- Membership `x∊y` accepts a scalar or vector left argument (scalar left
  returns a scalar result), including character scalars.
- `↑`/`↓` accept a left vector whose length matches the argument rank
  (e.g. `rows cols` for rank 2, three counts for rank 3); a scalar left
  argument applies along the first axis.  Scalar right arguments extend to
  the shape implied by the left argument.
- `,` on rank-2 arrays currently stacks rows (gk catenate), not APL last-axis
  catenate; use explicit transpose for last-axis joins.
- Dyadic `⍋`/`⍒` take a character (or symbol) collating sequence as their
  left argument and grade the elements or major cells of the right argument
  by their position in that sequence (items not present sort last).
- Dyadic `⍕` formats numeric arrays with a scalar precision `p` or a
  two-element `(width;precision)` left argument using gk's fixed-width
  formatting; the precision digit range is 0..9 and values that do not fit
  the requested width raise `DOMAIN ERROR`.
- Dyadic `⊤` (encode) and `⊥` (decode) follow Dyalog/GNU APL semantics:
  result shape is `(⍴X),⍴Y` for encode and `(¯1↓⍴X),1↓⍴Y` for decode;
  vector/higher-rank radix arrays, zero radix (unbounded digit / fully
  represented value), fractional radices, negative residues, scalar right
  extension, and scalar/unit-axis conformability for decode are supported.
  Monadic `⊤`/`⊥` are strictly dyadic (GNU APL raises `VALENCE ERROR`;
  Dyalog reports `SYNTAX ERROR`).
- `⊂`/`⊃` are approximations built on gk lists (§9); dyadic `⊂` is
  GNU APL/APL2 partition (not Dyalog partitioned enclose; rewrite a
  Dyalog boolean-mask `m⊂y` as `(+\m)⊂y`).
- `⌷` with a boxed left index supports the Dyalog idiom `(⊂i)⌷x`
  (index vector `i` of vector/matrix `x`) while simple nested left args
  keep the pick/coordinate path.
- Monadic `f\`/`f⍀` keep APL's right-fold scan semantics (`-\1 2 3 4`
  → `1 ¯1 2 ¯2`).  The seeded left scan is dyadic: `s f\ y` or `f\[s;y]`
  (and `⍀` for the first axis) returns `s` first, then each left-fold update
  using `s` as the accumulator (`10 +\ 1 2 3` → `10 11 13 16`,
  `10 -\ 1 2 3` → `10 9 7 4`).  With a boolean/array left argument,
  dyadic `\`/`⍀` remains expand (`1` consumes next item, `0` inserts the
  fill).

## 8. Operators

Operators bind tighter than trains; operators may be chained (`+/¨`,
`f⍤1¨`).

| operator | arity | meaning / implementation |
|---|---|---|
| `¨` | monadic | Each: `f¨x` applies `f` to every item of `x`; dyadic `x f¨y` applies `f` pairwise with scalar extension |
| `/` | monadic / dyadic | Monadic `f/x`: reduce the last axis, right-associative.  Empty identity: `+` `0`, `-` `0`, `×` `1`, `÷` `1`, `⌈` `0`, `⌊` `0`, `∧` `1`, `∨` `0`, `,` empty; otherwise `DOMAIN ERROR`.  Dyadic `n f/ y` (function operand) is n-wise reduce on the last axis.  `n` is an integer scalar or a one-item integer vector; an integer-valued real is accepted.  Positive `n` reduces each overlapping window of length `n` (axis length `L-n+1`).  Negative `n` reverses each window, then reduces.  `n=0` yields the identity along that axis, so the length becomes `L+1` (the catenate identity is an empty vector, not a numeric fill).  The absolute value of `n` may be at most `L+1`, which yields no windows; a larger window, or a scalar argument, is `LENGTH ERROR`.  A non-integer or a multi-item `n` is `DOMAIN ERROR`.  An array left operand is replicate (`a/x`), not n-wise |
| `⌿` | monadic / dyadic | Same as `/` on the first axis (`f⌿x`, `n f⌿ y`).  `n f/[k] y` windows axis `k` (0-based) and keeps that axis; an axis outside the rank is `AXIS ERROR` |
| `\` | monadic / dyadic | Monadic `f\y`: scan along last axis (prefix reductions as right folds per prefix).  Dyadic `s f\y` (or `f\[s;y]`): seeded left scan along last axis, returning `s` followed by the updates `s←s f y[i]` (length `1+≢y`, or `1+≢row` per row for rank > 1).  An unseeded left scan is `(⊃y) f\ 1↓y`.  Boolean/array left argument → expand along last axis.  `s f\ [k] y` seeds the scan along axis `k` |
| `⍀` | monadic / dyadic | Scan along first axis; dyadic seeded left scan `s f⍀y` / `f⍀[s;y]` extends the first axis with the seed; boolean/array left argument → expand along first axis.  `s f⍀ [k] y` seeds the scan along axis `k` |
| `.` | dyadic | Inner product `f.g`: contracts the last axis of the left argument with the first axis of the right argument for vectors, matrices and higher-rank arrays; scalars extend; monadic is self inner product |
| `∘.` | derived | Outer product: `∘.f` applied dyadically `x (∘.f) y` (atom pairs, result shape `(⍴x),⍴y`) |
| `⍤` | dyadic | Rank: `f⍤r` (monadic cell rank `r`), dyadic `x f⍤r y` or `x f⍤rl rr y`; negative ranks count from the right; frames must agree (or one frame empty), otherwise `LENGTH ERROR`/`RANK ERROR` |
| `⍣` | dyadic | Power: integer `n` applies `f` `n` times (`n≥0`) or its inverse `|n|` times (`n<0`, for primitives and compound primitives with known inverses); a function operand `g` iterates `f` until `(f y) g y` is true; `x (f⍣g) y` binds `x` as left argument to `f` |
| `∘` | dyadic | Jot: compose/Beside when both operands are functions (`f∘g`: monadic `f(g⍵)`, dyadic `x f (g y)`), or Bind when one operand is an array: left bind `A∘f` (monadic `A f ⍵`) and right bind `f∘B` (monadic `⍵ f B`); bind derived functions are monadic |
| `⍨` | monadic | Commute: `f⍨` monadic `x f x`; dyadic `x f⍨ y` is `y f x` |
| `⌸` | monadic | Key: `f⌸Y` applies `f` to each unique major cell of `Y` and the vector of matching indices (`≡ Y f⌸ ⍳≢Y`); dyadic `X f⌸Y` groups major cells of `Y` by unique keys in `X` and applies `f` to key and group; results are in first-occurrence order (major cells may be any rank) |
| `⌺` | dyadic | Stencil: `(f⌺g)Y`; `g` gives window size(s) per axis and optional movement (scalar/vector size, or 2×r matrix of sizes and movements); windows are centered and padded with fill; `f` receives signed padding per axis and the window; monadic rank 1 or higher |
| `⍠` | dyadic | Variant: `f⍠B` binds options `B` (scalar principal option, a `(name value)` pair, or a vector of pairs) passed to `f`; currently honoured by `⎕csv` (`Separator`) and available to callable functions via the `optget` helper |
| `@` | dyadic | At: `f@g` / `A@g` derived function; right operand is an index array or a mask function; left operand is a function applied to the selected sub-array as a whole (dyadic receives the outer left argument) or an array of replacement values; monadic/dyadic |
| `⍥` | dyadic | Over: `f⍥g` applies `g` first, then `f` (`f g Y`; dyadically `(g X) f (g Y)`); inverse/Power can build Under as in `Y.apln`'s `U` helper |
| `[axis]` | postfix | Axis specification for reduce/scan/reverse/rotate (0-based) |
| user dop | — | Dfn with `⍺⍺`/`⍵⍵` used as operator (inline or named) |

## 9. System variables and system functions

- `⎕UCS` (default `std/gk.k`) converts between Unicode codepoint scalars/
  vectors and UTF-8 byte strings: numeric input encodes to UTF-8 characters
  (codepoints must be integers in 0..0x10FFFF excluding surrogates; invalid
  values raise `DOMAIN ERROR`), character input decodes UTF-8 bytes to
  codepoints (invalid UTF-8 raises `DOMAIN ERROR`).  Empty numeric input
  returns an empty character vector and empty string input returns an empty
  numeric vector; `≢⎕UCS s` counts codepoints.
- `⎕wcwidth` and `⎕width` (default `std/sys.k`) measure terminal display
  width of a UTF-8 string (or numeric codepoint vector): `⎕wcwidth s` returns
  one width per codepoint (combining/control 0, East Asian wide/emoji 2,
  others 1) and `⎕width s` returns their sum.
- **`⎕IO` is not supported.**  Index origin is always **0**, following
  gk, everywhere: indexing, iota, grade, where, interval, encode/decode,
  axis numbering, rotate and transpose permutations.  There is no 1-based
  mode, and `⎕IO←0` or any other assignment to `⎕IO` is a syntax error
  (a bare `⎕IO` read is only a read-only compatibility stub returning
  `0`).
- System functions `⎕TS` and `⎕AI` come from default-loaded
  `std/sys.k` and use gk clocks: `⎕TS` is the local timestamp as a 7-vector
  `(year month day hour minute second millisecond)` from `ltime` (ms is 0);
  `⎕AI` is account/session info `(0; elapsed_ms; elapsed_ms; 0)` from
  `.z.t` (second resolution) used by `cmpx`.  JSON `null` is exposed in APL
  as an empty array (`⍬`): it matches `⍬`, has shape 0 and tally 0, and
  displays as empty/blank.  It carries a sharp empty-array tag internally
  so `0 ⎕json` still distinguishes JSON `null` from `[]`: `⎕json 'null'`
  (APL-equal to `⍬`) builds null, while `⍬` builds `[]`.  All JSON null
  forms (gk type-6 `nul` in dicts/scalars and numeric `0N`/`0n` in packed
  vectors) normalize to this APL null.
- `⎕←` — display with the APL formatter (same text as top-level results:
  integers without `j`, strings unquoted) and return that value, as in
  Dyalog, GNU APL and APL2.  A statement whose root function is `⎕←`
  prints once (`⎕←1 2 3`).  Nested, the probe prints and the session
  prints the statement result (`10+⎕←5` prints `5`, then `15`).
  Parentheses do not make `⎕←` the root (`(⎕←2)+3` prints `2`, then `5`).
  `r←⎕←7` prints `7` and sets `r` to `7`.  `{⊢⎕←⍵}` passes the value
  through.  A dfn clause that starts with `⎕←` commits.
- `⎕p` — the same print-and-return as a function, so it can be a train
  tine.  `r←2+⎕p 10 20` prints `10 20` and sets `r` to `12 22`.  A
  top-level `⎕p x` prints twice, because `⎕p` is not the root-`⎕←`
  display form.  Dyadic `⎕p` is a `VALENCE ERROR`.  `⎕P` is the same
  name.  This is not `⎕pp`.  `⎕pp` (`⎕PP`) reads and sets print precision.
- `⎕` / `⍎` (monadic) — execute an APL string in the current session
  (`⍎ '50'` converts a numeric string; `⎕gk '0j$"50"'` is the gk cast, while
  `⎕val` is gk's valence builtin).
- `⎕pp` / `⎕PP` is gk's print precision (`\p`).  A bare `⎕pp` reads the
  current value (startup default 7).  `⎕pp←4` sets it, and a later `\p`
  line is the same setting.  `⎕pp←0` and values above 17 select full
  precision 17, matching `\p 0` and `\p`'s upper clamp.  A negative or
  non-integer assignment is a `DOMAIN ERROR`.  Indexed assignment is a
  `SYNTAX ERROR`.  The value is process-wide.
- `⎕PW`, `⎕ML`, `⎕RL` exist as variables but do not affect behaviour.
  `⎕CT` is not supported: comparison is exact, a read is a `VALUE ERROR`,
  and an assignment is a `SYNTAX ERROR`.
- Classic `⎕` names (`⎕FIO`, `⎕CR`, `⎕FX`, ...) are not implemented; the
  lowercase exposure layer is described in §9.1 (gk/system facilities) and
  §9.2 (database/SQL).

### 9.1 gk system exposure

Core gk bridges live in `std/gk.k` (loaded by default): the raw colon verbs
`⎕0` `⎕1` `⎕2` `⎕3` `⎕4` `⎕5` `⎕6` `⎕8`, `⎕gk` for evaluating gk
expressions, and `⎕ffi` for linking C extensions.  Default-loaded
`std/sys.k` provides the system wrappers;
`std/builtins.k` exposes every gk reserved builtin from `.r` as `⎕<name>`
(for example `⎕sin`, `⎕sqrt`, `⎕getenv`, `⎕jk`, `⎕kj`).
System functions are stored as lightweight function pairs in gk globals
`Q<lowercase-name>` (names beginning with `sql` use `S<lowercase-name>`).
Quad names resolve case-insensitively and are written in lowercase APL style.
APL-facing wrappers normalize a few gk quirks: `⎕ic`/`⎕UCS` return i64
arrays, `⎕getenv` returns `''` when unset, and `⎕exit n` exits with status
`n`.

- File I/O (`std/sys.k`): `⎕fr path` read raw bytes, `path ⎕fw data` write bytes,
  `path ⎕fa data` append bytes, `⎕fl path` read text lines,
  `path ⎕fwl lines` write text lines, `⎕fdel path`, `old ⎕fren new`;
  `⎕ls path` lists directory entry names (a list of strings, including hidden
  entries), `⎕isdir path` returns 1 for a directory and 0 otherwise,
  `⎕fexists path` tests whether a file or directory exists, and `⎕frm path`
  removes a file or directory tree (no error if absent); `⎕0` is the raw core
  gk `0:` verb (lines, CSV/fixed-width schema read, dict CSV write).
- Native FFI (`std/gk.k`): `lib ⎕ffi (name valence)` links a C shared object
  built against gk's `gk.h` (gk `lib 2:(name;valence)`) and returns an APL
  function pair for valence 0 (`f ⍬`), 1 or 2.  Arguments and results are gk
  values (APL numeric literals arrive as i64/f64 atoms, strings as char
  vectors), and `gk_err` messages surface as APL errors.  `⎕2` remains the raw
  gk `2:` verb: it expects an i32 valence and returns a linked function value
  rather than an APL function pair.  A complete buildable example lives in
  `examples/ffi/` (`Makefile`, `ffi.c`, `ffi.gkapl`).
- Shell / HTTP / WebSocket via shell + curl: `⎕sh cmd`,
  `⎕curl args`, `⎕http url` (GET), `url ⎕http body` (POST JSON),
  `⎕curlget`, `⎕curlpost`, `⎕curlput` and `⎕curldelete` share one API:
  `⎕curlget url` and `options ⎕curlget url`, and the same two forms for
  post, put and delete. Each returns `(status; body)` and keeps the body
  when the HTTP status is an error. Options are a dict with `headers`,
  `body`, `insecure` and `timeout`. A list of header strings is also
  accepted, and a string is the request body.
  `⎕http` does not pass `--fail`, so an HTTP error still returns the body.
  String helpers: `⎕trim text`, `⎕lower text`, `⎕splitws text`,
  `sep ⎕join list`, `⎕lstripat text` (drop leading `@`),
  `list ⎕findci text`, `list ⎕findexact text`.
  `key ⎕dget dict` returns the value, or `⍬` when the key is missing.
  `key ⎕has dict` is 1 when the key is present.
  `⎕epoch ⍬` is local Unix seconds from gk time. `⎕fmttime epoch` formats
  that instant in local time as `YYYY-MM-DD HH:MM:SS`.
  `url ⎕ws message` (WebSocket one-shot; curl 8.11+ for `ws://`),
  `⎕arg` (command-line arguments after `--` as a list of strings; when run
  as a script the script path is first), `⎕shq text` (single-quote shell
  quoting), `⎕base64url text` (URL-safe base64 encoding without padding),
  `⎕urlencode text` (RFC 3986 percent-encoding of UTF-8 bytes; unreserved
  `A-Z a-z 0-9 - _ . ~`, space as `%20`),
  `⎕w` (niladic count of bytes in the gk values of this workspace.
  Each value is priced from its type and element count, the same facts
  gk's `\V` prints: a 24-byte object header plus the payload, 4/8/1/8/8/4
  bytes per element for i32/f64/char/symbol/i64/f32. Lists and dicts
  include the values they hold, down to 16 levels. A boxed atom is the
  header alone. Function bodies are not sized. The result is not
  resident, virtual, or peak process memory),
  `⎕sleep ms`.
- gk dictionaries: `⎕dict ⍬` returns an empty gk dict; dyadic
  `keys ⎕dict values` builds one from parallel keys/values (single key or
  key list; scalar broadcast; otherwise conforming values).  `d['key']`
  reads (missing -> `INDEX ERROR`), `d['key']←v` adds/replaces, key-vector
  read/write `d[keys]` / `d[keys]←values` work, `d['a';'b']` and its
  assignment read/create nested dicts, `d[k] f←y` and deep modified
  assignment map to gk `@` amend, `d[]` / `⎕values d` return all values,
  `⎕keys d` returns key strings, and `d[;i]` indexes every value.  A dict
  is a gk atom (`≢d` is 1; count with `≢⎕keys d`); there is no native
  delete/merge (rebuild with `(⎕keys d) ⎕dict (⎕values d)`).  String keys
  with characters outside gk's identifier set (for example `_`) are
  encoded internally as `X<hex>` and decoded by `⎕keys`, dict indexing, and
  `⎕json` (input object keys are encoded before parsing and output keys are
  emitted with their original names).  `0 ⎕json d` formats a dict as JSON,
  and the typed `⎕csv` header form returns dicts.
- JSON / CSV: `⎕json text` parses JSON (gk `kj`) and normalizes every JSON
  null form to the APL null (an empty array equal to `⍬`, with shape 0 and
  tally 0); `⎕json 'null'` is the sharp null value for building JSON.
  Dictionary indexing `d['key']` returns the stored null when the key
  exists while missing keys still raise `INDEX ERROR`; `indent ⎕json value`
  formats JSON (gk `jk`), emitting `null` only for JSON null and `[]` for
  empty arrays (`0 ⎕json ⍬` is `[]`, `0 ⎕json (⎕json 'null')` is `null`);
  `⎕csv text` parses CSV text
  into nested rows (a character vector or a list of lines from `⎕fl` is
  accepted); `delimiter ⎕csv rows` formats rows as CSV.
  `(schema;delimiter) ⎕csv data` uses gk's native typed CSV reader:
  `schema` is a type string (`I` `J` `E` `F` `C` `S`; blank skips a field),
  `delimiter` a char atom or a length-1 char vector; `data` may be an
  existing readable file path, CSV text or a list of lines (a string that
  does not name a readable file is treated as CSV text; temporary files for
  text input use `$TMPDIR` with `/tmp` fallback and are removed after
  parsing).  With a char-atom delimiter (no header) the result is an
  `(#schema) × (#rows)` matrix with one typed column per row, so column `j`
  is `d[j;]` (the transpose of the generic `⎕csv` row list).  With a
  length-1 char-vector delimiter the first row supplies dict keys and the
  result is a dict mapping each header name to its column vector; header
  names may contain `_` and other non-identifier characters (dict string
  keys are encoded internally as `X<hex>` and decoded transparently by
  `d['open_ms']`, `⎕keys`, assignment, amend, and JSON input/output; raw K
  views see the encoded keys).  A one-letter schema works naturally as
  `('I' ',')` (or
  `(,'I') ','`); a dyadic delimiter must be exactly one character, otherwise
  `DOMAIN ERROR`.  Variant options work on `⎕csv`, e.g.
  `(⎕csv⍠('Separator' ';')) 'a;b;c'` parses semicolon-separated fields.
- Time: `⎕TS` (local timestamp), `⎕AI` (session times in ms).
- Keyboard: niladic `⎕kb` returns (and REPL-displays) a boxed US APL
  keyboard chart covering every glyph and operator gkapl accepts; keys not
  defined by GNU APL follow the Dyalog US layout, and a trailing line lists
  accepted spellings (`ρ`/`ι`/`ϵ`/`∼`/`∣`/`◊`/`*`).  See
  [`KEYBOARD.md`](KEYBOARD.md) for the chart, espanso snippets and install
  instructions.
- Regex: `pattern ⎕re text` (alias `⎕regex`) returns `1` if the whole text
  matches `pattern`, else `0`.  Implemented as a pure-K NFA in default-loaded
  `std/re.k`.
  (no gk built-in regex); syntax supports literals, `.`, `^`, `$`,
  `[abc]`/`[^a-z]` classes, escapes `\d \D \w \W \s \S \n \t \r`,
  groups `(...)`, alternation `|`, and quantifiers `* + ? {m} {m,} {m,n}`
  (use `.*pat.*` for substring search).
- Classic dfns utilities (`lib/dfns/dfns.gkapl`, load with `⎕loadlib 'dfns'`): `birthday`, `days`,
  `date`, `easter`, `timestamp`, `cal`, `cmpx`, `display`,
  `displays`, `displayr` (0-based; `cal` renders month/year cards, `cmpx`
  supports raw/cpu/cols/secs options; the display utilities return
  newline-separated UTF-8 strings with Unicode box drawing, including
  type/axis markers and nested-array boxes).
- Timer: `interval ⎕timer fn` sets, `⎕timer ⍬` queries, `⎕timeroff ⍬`
  disables.  gk timer ticks require gk's top-level poll loop; see service
  mode below.
- IPC: `op ⎕ipc arg` with single-char op codes — `'c'` connect
  `(host;port)`, `'s'` send `(handle;msg)`, `'a'` ask `(handle;msg)`,
  `'x'` close `handle`, `'q'` stop listener; `port ⎕ipc handler` (or
  `port ⎕ipcl handler`) serves both sync and async messages to APL
  `handler`.  In APL, juxtaposition forms the pair argument: e.g.
  `h←'c' ⎕ipc ('127.0.0.1' 5612)`, `r←'a' ⎕ipc h 'select * from s'`,
  `'x' ⎕ipc h`.  gk IPC uses its binary K wire protocol (`bd`-serialized
  values), so strings, lists and table dictionaries cross the link directly.
  KDB-style example: `examples/gkapl/ipcdb_server.gkapl` (service mode, `5612`,
  SQL plus `:tabs`/`:save`/`:load`/`:part`) and
  `examples/gkapl/ipcdb_client.gkapl`.  `examples/python/kipc.py` is a
  Python client for the same frames (no embedded gk).
  `examples/python/ipcbench.py` times it against
  `examples/gkapl/ipcbench_server.gkapl`, which loads gkapldb and
  evaluates each message as APL (`⍎`); a leading `k ` is K (`⎕gk`).
  `examples/python/gkaplipc.py` returns those replies as Python values.
  `examples/python/dbserver.gkapl` is the gkapldb instance (port
  `5614`); `examples/python/gkaplipc_crud.py` runs create, insert,
  select, update, and delete against it.  `examples/k/f.k`, `tick.k`,
  `r.k` and `h.k` follow nsl tick: clients send records to the feed,
  the ticker logs those records and publishes them, the rdb subscribes
  and applies.  A timer closes the day even when the ticker is idle.
  On `end`, or when the date changes, the rdb writes the day's tables
  to `GKAPL_TICK_DIR/h/YYYYMMDD`.  `h.k` reloads `h/` and answers
  historical queries.  `examples/db` is the gkapl rewrite of that set.
  `examples/python/tick.py` starts either set, writes records through
  the feed, forces an idle day roll, and checks the replica, the disk
  log, and the HDB.
- Crypto: `⎕md5`, `⎕sha1`, `⎕sha2` (gk builtins), `keyPair ⎕enc text`,
  `keyPair ⎕dec text`; `⎕keccak text` returns the Keccak-256 hex digest;
  `⎕sign json` signs a Hyperliquid L1 action using the pure-K Keccak-256 +
  secp256k1 / EIP-712 implementation in default-loaded `std/crypto.k` (its
  own `.k.crypto` namespace).
- Service mode: `⎕service ⍬` makes a script return to gk's own REPL poll
  loop instead of exiting, so `⎕timer` callbacks and `⎕ipc` handlers fire.
  Keep stdin open (e.g. `sleep 30 | bin/gkapl service.gkapl`).

### 9.2 Database core (`gkapldb`) and SQL example

The database core lives in its own gk namespace `.k.gkapldb`.  The `gkapldb`
package has the APL entry `lib/gkapldb/gkapldb.gkapl` and the auto-loaded K
backend `lib/gkapldb/gkapldb.k`; load it with `⎕loadlib 'gkapldb'`.  The
`.gkapl` entry provides `snake_case` APL wrappers prefixed
`gdb_`.  Tables are ordinary gk dictionaries mapping column-name symbols to
typed column vectors (i64, f64, symbol).  Identifiers are encoded to valid gk
dict keys (`X<hex>` for characters such as `_`); output keys use the same
encoding, and column names can be aliased when needed.

**Core functional API** (K namespace calls or APL `gdb_*` wrappers):

- Registry / persistence: `tabs`/`gdb_tabs`, `get`/`gdb_get`, `set`/`gdb_set`,
  `dtab`/`gdb_rm`, `saveall`/`gdb_save`, `loadall`/`gdb_load`,
  `part`/`gdb_part`; table constructors `gdb_mk (cols vals)`,
  `gdb_mkty (cols types vals)` and `gdb_empty (cols types)`.
- Queries: `sel[t; where; by; agg]` (`gdb_sel`) and `exec` (`gdb_exec`).
  `where` is a predicate function over the table dictionary (or a boolean
  mask); `by` is a column name, column-name vector, or grouping function;
  `agg` is a list of `(outname; expr)` pairs or a dict `outname -> expr`
  where each expression is either a column name or a **function** applied to
  the filtered/grouped table.  An APL pair is a strand, so
  `t gdb_sel (⍬ 'sym' (('total' {+/⍵['qty']}) ('n' {≢⍵['qty']})))`
  groups by `sym`.  No expression parser is involved: expressions
  are K lambdas (in K) or dfns (in APL, using `⍵['col']` dict indexing).
  `exec` returns the expression value (or a grouped table with an `x`
  column when `by` is supplied).
- Updates: `upd[t; where; props]` (`gdb_upd`) evaluates `(col; expr)` pairs;
  `dlt[t; where]` (`gdb_dlt`) filters rows; `ins[t; row]` (`gdb_ins`)
  appends rows from a table dictionary or value list.  Symbol/string
  expressions in expression position denote column names; use `{...}` for
  constant values.
- Joins / shaping: `lj`, `ij`, `rj` keyed left/inner/right joins on column
  names (single-key joins use vectorized lookup); `aj[t1; t2; timecol;
  symcol]` asof join (grouped binary search); `wj[w; t; q; tc; sc; aggs]`
  window join (window `t.tc + w[0..1]`, optional sym key, aggregates
  `sum/avg/count/min/max/first/last` as `(name; op; col)` or `(op; col)`);
  `xasc`/`xdesc` sorting; `xcols` projection/reorder; `meta` returns column
  names/types/count; `fby[t; by; expr]` broadcasts a group aggregate back to
  row alignment.  Single-key and multi-key `lj`/`ij`/`rj` use vectorized
  lookup (adaptive bitmask for small keys, coordinate-compressed composite
  keys + sorted binary search for large/multi-key); `slice` returns the
  original table for full/empty selections, and pure projections share
  column vectors.  Missing outer-join values use
  type defaults (0, 0.0, empty symbol).
- APL extras: `gdb_where` is an APL operator (`pred gdb_where table`);
  dictionary indexing `d['col']` returns a column, enabling APL dfns over
  tables.

**Time types / typed tables**: gk has no distinct time atoms, so gkapldb
emulates q's time types with i64 epoch encodings: `date` = days since
2000-01-01, `time` = milliseconds since midnight, `timestamp` = nanoseconds
since 2000-01-01 UTC.  They compare, add/subtract, sort, group and join
natively as i64 values.  Helpers (`date`/`gdb_date`, `dfmt`/`gdb_dfmt`,
`dparts`/`gdb_dparts`, `time`/`gdb_time`, `tfmt`/`gdb_tfmt`,
`tparts`/`gdb_tparts`, `ts`/`gdb_ts`, `tsfmt`/`gdb_tsfmt`,
`tsparts`/`gdb_tsparts`, `tsdate`/`gdb_tsdate`, `tstime`/`gdb_tstime`,
`mkts`/`gdb_mkts`, `tsfrom`/`gdb_tsfrom`, `addmonths`/`gdb_addmonths`)
parse/format ISO strings and perform calendar arithmetic (month-end
clamped).

Typed tables carry column types in the reserved `zzmeta` metadata dict
(hidden from APL display, preserved through slice/sel/upd/ins/joins/xcols/
save/load/partition).  `mkty[names;types;values]` casts input values and
records types using single-letter codes `i`/`f`/`s`/`d`/`t`/`p`; `meta`
reports those in its `typ` column.  `upd`/`ins` on typed columns accept ISO
date/time/timestamp strings and convert them to epoch i64 values; numeric
values are treated as epoch units.  Numeric date/time/timestamp conversion,
parts extraction and range helpers (`rmq`/`d2y`/`fd`) are vectorized; ISO
string parsing/formating runs at ingestion/display boundaries, and typed
columns keep queries entirely on i64 values.  A distinct time atom type
would require a gk core change.

**SQL front end**: the optional `sql` package consists of
`lib/sql/sql.gkapl` (entry) and `lib/sql/sql.k` (auto-loaded K backend);
load it with `⎕loadlib 'sql'` (which also loads `sys`).  It exposes quad functions
`⎕sql`, `⎕sqlsave`, `⎕sqlload`, `⎕sqlpart`, `⎕sqltabs`.  `examples/` is split
into `gkapl/` demos, `k/` benchmarks/test harnesses and `data/` assets.  Run
from the repository root:

- `./bin/gkapl examples/gkapl/sql.gkapl` — DDL/DML/select/save/load/partition demo
- `./bin/gkapl examples/gkapl/gkapldb.gkapl` — gkapldb core API + time types demo
- `./bin/gk -q examples/k/gkapldb_bench.k` — 100k-row benchmark
  (filter/group/sort/join/fby/asof/wj timings via gk `\t`)
- `./examples/k/bench_compare.sh` — runs gkapldb and DuckDB (`examples/data/duckdb_bench.sql`)
  on the same 100k-row workload and prints side-by-side timings

**Other examples / tests**: the standard library provides native `⎕assert`
(`std/assert.k`; also `assert` alias; `⎕assert cond`, optional left message).
`examples/gkapl/serialization.gkapl` demonstrates and tests gk binary serialization
round-trips with `⎕1` for scalars, arrays, nested values, strings, i64,
symbols and dictionaries.  `examples/gkapl/web.gkapl`
demonstrates HTTP/HTTPS/POST/WebSocket via `⎕http`/`⎕ws` against public
`httpbin.org` and `wss://` echo services.  It is a hand-run demo.
`examples/gkapl/jthink.gkapl` and `examples/gkapl/aplthink.gkapl` are the
J-wiki and Dyalog study examples and run in `./examples/k/exampletests`.
That runner does not make outbound requests.
`examples/gkapl/yaml.gkapl` is a dense-APL block-YAML tokenizer adapted from
xelxebar/dayaml's Dyalog `Y.apln` using a whole-character mask pipeline
(`c`/`k`/`d` masks compressed into tokens), with the Y.apln test cases ported
to `⎕assert`; token starts and indentation widths are adapted for gkapl's
shallow box model.
`examples/gkapl/hkex_matching.gkapl` ports the HKEX matching engine in APL style on
top of gkapldb tables, reads the attached `examples/data/dummydata.csv` through `⎕csv`, and
`examples/gkapl/hkex_matching_cases.gkapl` contains its regression cases.  All
example tests run via `./examples/k/exampletests`.  See `docs/GK.md` for gk language/runtime
quirks used by the implementation.

The SQL example supports `create/drop table`, `insert`, `update`, `delete`,
`select` with `distinct`, `where`, `group by`, `having`, `order by`,
`limit`, aliases, `count/sum/min/max/avg`, `in`, `between`, `like`,
arithmetic/logical expressions, comma joins and `join`/`left join`/`right
join ... on`.  SQL identifiers are lowercased; string literals keep case.

Not supported in the SQL example: subqueries, views, `union`/`intersect`/
`except`, `case`, `is null`, `using`, quoted identifiers, and SQL `null`
semantics.

## 10. Errors

Error names produced by the layer or mapped from gk errors:

`DOMAIN ERROR`, `RANK ERROR`, `LENGTH ERROR`, `AXIS ERROR`, `INDEX ERROR`,
`VALUE ERROR`, `SYNTAX ERROR`, `VALENCE ERROR`, `NYI`, `COMPLEX`,
`LIMIT ERROR`, `WS FULL`.

Assignments and successful expressions produce no error output.  Execution
stops at the first error in a chunk; script and piped runs stop reading
further input after an error and exit with status 1 (interactive REPL
errors are reported and the prompt continues).  Errors are written to stderr
so stdout stays clean.  Script errors start with `file:line: ERROR`; when the
file location is known they also print the failing top-level statement
(`  in: ...`).  The APL layer stays lightweight: its locations carry
`file:line:` and the top-level `in: <statement>` without per-dfn frames.  gk
is used unmodified; gk's own parser/runtime diagnostics print its source line
and caret details, and no patched gk debug slots are assumed.  Without a file
location (interactive/embedding runs) just the error name is printed.
gkapl has one mode: `--debug` is passed on as an ordinary argument (treated
as a script name) and `GKAPL_DEBUG` is not read.

## 11. Output and display

- Scalars/vectors print with spaces between items; matrices print one row
  per line; rank > 2 prints rows row-major; `¯` is used for negatives;
  negative zero prints as `0`.
- Numeric display precision is gk's print precision (`\p`, default 7).
  `⎕pp` reads and sets that same value; see [`SETTINGS.md`](SETTINGS.md).
  `⎕pp←0` and values above 17 select 17.  Integers are unaffected.
- Dfn/operator values display as their compiled gk lambdas (a lazy dyadic
  body is compiled for display); primitive and other gk functions print as
  gk source/values.
- Built-in box drawing for nested arrays is not implemented; ragged nested
  arrays print one item per line (e.g. `(1 2)(3 4 5)` prints `1 2` then
  `3 4 5`), while equal-shape nested items print via the normal row
  formatter.  The optional utilities
  `display`, `displays`, and `displayr` in `lib/dfns/dfns.gkapl` (loaded by
  `⎕loadlib 'dfns'`) provide Unicode
  boxed views with type/axis markers; they return newline-separated UTF-8
  strings (gk strings are byte vectors, so a rectangular character matrix
  cannot align multi-byte box glyphs).

## 12. Known differences from GNU APL / Dyalog APL

1. **Array model**: gk auto-promotes equal-length nested lists to rectangular
   arrays; APL's nested/boxed distinction and shape of nested vectors differ
   (`(1 2)(3 4)` is a gk matrix-like value; `⊂`/`⊃` approximate boxes, and a
   vector of boxed values may report a trailing unit dimension such as
   `2 1`).  gk also normalizes a list of raw one-character strings into a
   single character vector (`'a' 'b'` becomes `'ab'`); monadic `⊂` boxes a
   one-character scalar into a general list, so `⍬,⊂'n'` and
   `(⍬,⊂'a'),⊂'b'` build proper lists and `⊃⍬,⊂'n'` yields a length-1
   character vector matching JSON/string values.  Use `,¨'ab'` for a list
   of one-character strings.  An equal strand such as `(1 2)(3 4)` is
   already the matrix `2 2⍴1 2 3 4`, so monadic `⊃` of it is the first row,
   the same as `⊃` of any matrix.  `↑` is first as well.  **Known issue:**
   a leading 0 axis is not stored.  `0 3⍴x` collapses to an empty vector
   (`⍴0 3⍴5` is `,0`) because gk drops a leading 0 from the shape.  A 0
   that is not leading remains: `2 0⍴x` has shape `2 0`, and `3 0⍴x` has
   shape `3 0`.  Laminate/scan-laminate, reverse/rotate,
   dyadic Each, grade and interval index handle nested and boxed
   approximations using gk nested lists; nested indexed assignment replaces
   whole elements instead of treating strings as element lists, and nested
   dyadic `⍳` matches items across box-shape unit dimensions.
   dyadic `⍳` matches items across box-shape unit dimensions.  Vector-shape
   `⍳` returns coordinate vectors; because gk promotes equal-length nested
   items, `⍴⍳2 3` is `2 3 2` (GNU APL reports shape `2 3` with nested
   vector items), and uniform matrix-partition cells can likewise report
   trailing uniform shape axes (for example `⍴(1 0⊂3 2⍴⍳6)` is `3 1 1`;
   GNU APL's nested shape is `3 1`).  Values and indexing agree.
2. **Numbers**: no complex, bignum or rational arithmetic (i64/f64 only;
   factorial overflow raises `DOMAIN ERROR` instead of producing a bignum).
   Comparison is exact.  `⎕CT` is not supported.  `⌈/⍬` and `⌊/⍬` are both 0.
3. **Primitives**: a few dyadic forms remain NYI (see table); `,` on matrices
   stacks rows.  `⌹` supports rectangular
   overdetermined least-squares/pseudo-inverse; underdetermined `m<n` and
   singular systems are domain errors.  `≡` compares numeric values across
   int/real representation.  Dyadic `⊂` follows GNU APL/APL2 last-axis
   partition rather than Dyalog partitioned enclose.  Parenthesised selective
   assignment `(EXP X)←Y` supports structural selections over simple arrays:
   take/drop, reverse/rotate, transpose (including repeated-axis diagonals),
   pick and bracket indexing; non-structural expressions are rejected as in
   GNU APL.  Take,
   drop, indexing, indexed assignment, inner product, laminate, dyadic
   format, dyadic grade and both expands support arrays beyond rank 2.
4. **Operators**: `⌸`/`⌺` support major cells and windows of any rank;
   `⍣` supports function operands and inverses of primitives and
   compound primitives with known inverses; `\`/`⍀` expand accepts a boolean
   vector mask; rank frames must agree; `⍠` passes named options to
   option-aware functions; `@` (At) and `⍥` (Over) follow Dyalog semantics
   for vector arrays with indices/masks and for rank > 1 arrays using
   matching-shape masks, predicate masks, or major-cell indices (monadic and
   dyadic constant/function operands, including nested arrays); `⍣≡⍨` and
   function-mask At compose for fixed-point propagation.
5. **Trains**: isolated 2/3+ trains, Agh-forks, leading inline trains, and
   a constant array between functions in a parenthesised train are
   supported.  After a value, and when the rightmost tine would be an array,
   parsing remains right-to-left.  Leading function sequences form trains,
   so parentheses are required for nested leading composition.
6. **Dfns**: no tradfns, no control-flow keywords, no namespaces, `∇∇` NYI;
   `→` branches and `label:` targets are supported inside dfns.  A dfn
   returns at the first unguarded expression, so `{1 ⋄ 2}0` is 1.  Modified
   assignment updates the global only when this dfn does not plain-assign
   the name and no enclosing dfn has localised it.  **Known issue:** a
   nested `d+←` cannot update a local of an enclosing dfn.  It writes a new
   inner local and leaves the outer value unchanged, so a depth scan inside
   a nested dfn keeps the outer vector.  A gk closure does not share a
   mutable cell with the local it captured.  Dyadic 2-train/operator operand
   details follow the implemented rules above.
7. **System**: classic `⎕` family mostly absent; **index origin is always
   0 following gk and `⎕IO` is not supported** (`⎕IO←0` and all `⎕IO`
   assignments are syntax errors; a bare read returns 0), while optional
   default `std/sys.k` exposes lowercase system functions;
   `lib/gkapldb/gkapldb.gkapl` and `lib/sql/sql.gkapl` (with their K
   backends) expose database/SQL quad functions after `⎕loadlib` (§9.1–§9.2).
8. **Display**: no APL box-drawing/column alignment.  `⎕pp` follows gk's `\p` (1..17, with 0 meaning 17), not
   Dyalog's wider significant-digit range.
9. **Side-effect order**: parsing and evaluation are right-to-left, including
   inline assignments, modified/multiple assignment and derived-function
   operands (`m+(m←5)` is `10`; `d k c m⌿⍨←⊂1+m←...` works as written).
   Expressions whose operands contain assignments are evaluated through
   temporaries in right-to-left order; pure expressions keep their direct gk
   call lowering.  Each operand is evaluated once, and multiple/modified
   assignment updates its targets left-to-right.

## 13. Quick examples

```apl
⍳5                       ⍝ 0 1 2 3 4
+/⍳5                     ⍝ 10
2 3⍴⍳6                   ⍝ 0 1 2 / 3 4 5
⌽[0]2 3⍴⍳6               ⍝ axis reverse (0-based)
2 3⍴⍳6 +.× 1 2 3         ⍝ reshape/apply right-to-left
mean←+/÷≢                 ⍝ tacit 3-train fork
mean 1 2 3 4             ⍝ 2.5
+/÷≢ 1 2 3               ⍝ inline leading train: 2
2 (+-×) 3                ⍝ ¯1 (dyadic fork)
double←2∘×               ⍝ Jot Bind: 2∘× is {2×⍵}
double 5                 ⍝ 10
(+∘1) 5                  ⍝ right Bind: 6
(-∘-) 5                  ⍝ compose/Beside: 5
{≢⍵}⌸'banana'            ⍝ Key counts: 1 3 2
{⍵+1}⍣{⍺>10} 0           ⍝ Power function operand: 11
⎕loadlib 'sql'           ⍝ optional SQL front end
⎕sql 'select city,sum(qty) as total from s group by city'
f←{⍵≤1:1 ⋄ ⍵×∇⍵-1}
f 6                      ⍝ 720
f←{⍵≤1:⍵ ⋄ (∇⍵-1)+∇⍵-2}
f 10                     ⍝ 55
+{⍺⍺/⍵}1 2 3             ⍝ 6 (dfn operator)
```

## 14. REPL / loader

- `gkapl.k` (K): reads lines with gk `0:""`; accumulates braces/quotes for
  multiline dfns; tracks consecutive empty reads to detect EOF (3);
  blank lines are ignored.
- Default mode: APL.  A line consisting of `\` toggles to K (gk) mode
  (prompt `k) `); `\` again returns to APL.  K mode evaluates K via `.`,
  printing `5:` results; a leading simple `name:...` is rewritten to
  `name::...` so variables are global.
- `)OFF`, `)off`, `\\` quit.  Input is raw by default; set
  `GKAPL_RLWRAP=1` to run interactive sessions under `rlwrap` when
  installed (choosing raw input avoids a ~0.7 s rlwrap PTY startup delay on
  some Linux systems).
- `bin/gkapl` is a `/bin/sh` shim: it resolves the runtime root (installed
  prefix `libexec/gkapl` or repo layout), supports `--help`, `--version`/`-V`/`version`
  (gkapl version 1.0.0 plus gk version), `--rev`/`rev` (7-char git commit
  hash), `--where` and `-` (stdin), sets `GKAPL_QUIET` for piped stdin, optionally
  wraps interactive sessions with `rlwrap` when `GKAPL_RLWRAP=1`, and execs
  `<runtime>/bin/gk -q <runtime>/gkapl.k -- "$@"`.  gkapl has one mode and
  always prints lightweight error locations; `--debug` is not a launcher
  option (passed on as an ordinary argument) and `GKAPL_DEBUG` is not read.

### Workspace commands (removed)

Classic APL workspace `)save` and `)load` were removed for shortness and
memory: keeping them would require retaining APL source and compiler tables
for workspace replay, which conflicts with "short over complete"
(see `docs/DESIGN.md`).  gkapl never reads or writes `.gkws`
files.  A line starting with `)` other than `)off` is not a workspace
command; it falls through to ordinary APL parsing and fails with a syntax
error without touching the filesystem.

- **Loading paths**: `load.k` derives the root from its own path;
  `std/` is loaded by default and `lib/` on demand.  Library names check
  `lib/` first, then the current script directory, CWD, and `GKAPLPATH`
  (colon-separated); absolute paths may name a `.gkapl` file, a package
  folder, or a suffixless package basename.  Script runs (`runfile`/`⎕runfile`,
  `bin/gkapl script`) push the script's directory as the current script
  directory: relative `runfile` paths resolve against it first, then CWD;
  interactive sessions use CWD.  `load.k` can be loaded
  repeatedly from another K process; only the first load executes, preserving
  APL state, and `gkapl.runfile[path]` / `⎕runfile 'path'` execute further
  scripts.  Script and `runfile` execution passes gk directives (`\p`,
  `\zc`, `\j`) through and honours `)off` as a clean stop.  A script file
  whose first line starts with `#!` skips that line, so executable
  `#!/usr/bin/env gkapl` scripts run directly.
