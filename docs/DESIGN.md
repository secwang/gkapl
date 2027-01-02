# gkapl design notes

## Design principles

Three principles, in priority order.  Where they conflict, the earlier one
wins.

1. **Symbol first.**  gkapl is an APL symbol layer.  Its surface is APL
   symbols (`←`, `⍴`, `⍳`, `∘.`, `⌸`, `⍤`, `⎕...`); K is the host and the
   compiler target, not the user language.  New language surface is written
   in APL symbols, never ASCII spellings or K.
2. **Short first (terse, ATW).**  Short is the only truth: horizontal code
   over vertical, one line where one line fits, no intermediate names, no
   boilerplate, delete what is not pulling weight.  Readability is spent to
   buy shorter code.  Performance, simplicity and correctness are byproducts
   of short, direct code; the tests guard behaviour and the compiler keeps
   the error location (`file:line:`, `in: <statement>`).  See
   [What short means](#what-short-means).
3. **Physical boundaries.**  The language boundary is GNU APL plus
   Dyalog-style dfns: glyphs, primitives, operators, axis rules, high minus
   `¯`, numeric vectors and display follow GNU APL; dfns, tacit trains,
   guards, `∇`, `⍺⍺`/`⍵⍵`, locals and nested dfns follow the dfn model.
   The runtime boundary is gk, taken unmodified: gk's arrays, nested lists,
   types, system functions and speed are the runtime model.  gkapl adds no
   gk source, binary or patch.  Inside these boundaries gkapl shortens;
   outside them it does not invent.

### Why align with GNU APL, dfns and gk

These are good designs, each polished by years of real use:

- GNU APL is a faithful, tested APL language: glyph set, primitive and
  operator semantics, axis rules, high minus, numeric vectors and display
  are already settled and checked against the standard.
- Dyalog-style dfns are the modern, minimal function form: lexical locals,
  guards, `∇`, `⍺⍺`/`⍵⍵`, nested dfns and trains cover almost all APL
  programming without a large syntax.
- gk is a compact K implementation with a clean array model, nested lists,
  a small type system, direct system functions and speed.

At this stage coding is cheap -- an AI can write and rewrite code at volume
-- but design is not: choosing a language model, an evaluation model and a
runtime contract needs judgement and long feedback that a model does not
have.  gkapl therefore **aligns instead of inventing**: it borrows the three
designs whole and contributes only a short implementation inside them.  No
new syntax, no new array model, no new runtime, no gk patches.  When a
local gap appears, the answer is the shortest lowering onto these designs,
not a new mechanism.

Consequences of the boundaries:

- A user should not have to choose which gkapl runtime or which gk to run.
  The command uses the runtime beside it and that runtime's `gk`.  Do not
  add environment variables, fallbacks, or alternate layouts that let the
  same command run a different gkapl or a different gk.
- Performance work belongs in lowering APL to gk and calling gk builtins,
  never in runtime apparatus.  Among equally short forms, measure on the hot
  path and keep the faster one; a fast path stays small and stateless.

## What short means

Short is not code golf, and it is not only counting lines.  It is the
smallest complete model expressed directly, with every extra layer,
parameter and explanation deleted.  The model of `a/b.c` in
`tavmem/buddy` (Arthur Whitney's 1992 buddy allocator, `$Id: b.c,v 1.19`)
shows it.

That file carries two allocators for the same contract (allocate, free,
sizes):

- **Buddy System Plus** (`#else` branch, ~700 lines): per-machine `zp`/`zm`
  parameter tables for cache/TLB collision avoidance (`zp_default`,
  `zp_rs6000`, `zp_Series5`, ...), leap units, ranges, `setparms`,
  `populate`, `newcell`, `mz`, environment lookup, long comments.  It is a
  tuned system with many knobs and special cases.
- **ATW's version** (`#ifdef ATW_VERSION`, a dozen lines): `MZ[31]` cell
  sizes, `MM[31]` free lists, `mi()` sizes, `mmr()` fallback allocation,
  `mab()` split a large block down the buddy chain, `ma()` word allocate,
  `mf()` push on free list, `mb()` coalesce, `mc()` returns 0,
  `mz()` count the free lists.

The short one is not a golfed edit of the long one.  It deletes the
inessential model -- tuning tables, per-CPU parameter sets, configuration,
ceremony -- and keeps the minimal complete algorithm: split and coalesce on
one flat array.  Then the whole allocator fits in one screen and can be
checked line by line.  The concrete rules that follow:

- **Delete the inessential model first.**  Knobs, parameter tables,
  per-machine tuning, one-caller wrappers, defensive ceremony and comments
  that restate code are not compression targets; they are deletions.  If a
  mechanism exists only for a case nobody measures, it is not in the model.
- **Keep the minimal complete algorithm.**  The short form must still do
  the whole job; correctness is not sacrificed, it is a byproduct of a
  model small enough to see.  Tests and the error locations guard the
  contract.
- **Horizontal, not vertical.**  One-line functions, one expression per
  lambda, `;`-joined clauses on one line where the language needs
  sequencing, short names only where they are used once or twice next to
  their definition.  Do not stack declarations then statements then
  temporaries when one expression says it.
- **Prefer data and array expressions to control flow.**  Vector verbs,
  trains, data tables and generated lookup tables replace loops and index
  variables.  A table that describes the facts once is shorter than a
  branch chain repeating them.
- **Delete before factoring.**  Every K lambda is a real object in gk with
  a parse tree and a call cost.  A helper is only shorter if it removes
  more call-site text than it adds everywhere, including its definition and
  its runtime object.  Inline one-use helpers.
- **Measure only among short forms.**  If two forms are equally short, take
  the measured faster one.  Do not add runtime machinery, caches or layers
  to buy speed: shorten the model or lower it to gk builtins instead.
- **Short is the proof of understanding.**  When the model does not fit in
  a short form, the model is not understood yet.  Readability is allowed to
  suffer for it; terseness is the primary measure, and performance,
  simplicity and correctness follow from it.

## Positioning: a thin APL compatibility layer on gk

gkapl is a thin APL **compatibility layer** over gk (K).  It is deliberately
not a complete APL implementation, and it does not try to recreate an APL
runtime or array model.  gk is the semantic and performance substrate: its
arrays, nested lists/box approximation, numeric types, system functions and
performance are gkapl's model.  Where APL compatibility can be achieved by
exposing a gk facility directly, gkapl does that.  Where APL's historical
model differs from gk's underlying model (nested/box representation, type
model, some system semantics), gkapl keeps a pragmatic compatibility layer
and documents the difference instead of building an independent engine.

The performance target follows from that: APL compiled to gk should run close
to equivalent gk code, with only the modest cost of the APL compatibility
layer and compile step.  Beating gk, or matching optimised C APL
implementations, is outside the project scope.  Work therefore goes into:

1. translating/lowering APL to direct gk calls as much as is practical;
2. thin wrappers that call gk builtins instead of reimplementing them;
3. keeping the intermediate implementation small and simple.

Compilation itself may be as aggressive as it is useful.  gkapl is a compiler
/ high-performance translation layer; it can specialize expressions, emit
direct K calls, inline primitive and operator bodies, and use simple
JIT-style staging (compile a unit ahead of evaluation into executable K).
Those are one-time compile-time transformations and belong in the compiler.
gkapl does not provide a runtime cache layer of its own: no persistent user
function result caches, no global memo tables, no mutable dispatch caches.
After compilation, the generated K runs on gk at gk speed.

Short, direct code is first.  Performance comes from lowering to gk and
thin gk calls, not from runtime machinery.

## Short over complete

Completeness is a byproduct too.  When an extra feature, source record or
table only adds lines, state or settings without serving symbols, terseness
or a measured hot path, drop it.  Prefer the shorter, leaner runtime over
feature completeness.

Classic workspace `)save` / `)load` were removed for this reason.  Keeping
workspace save/load would require retaining APL source and compiler tables
(the global-assignment source replay map and workspace/dfn metadata) so
saved functions, trains, and closures could be reconstructed on load.  That
retention costs memory and complicates the compiler; rather than keep that
machinery for a completeness feature, gkapl removes workspace save/load and
the source records that existed only to serve them.

## Performance principle: compile toward gk, keep the runtime thin

Performance work belongs in **translation and lowering**:

- The parser/compiler turns APL into gk source and prefers direct gk
  expressions for primitive applications.
- `std/registry.k` holds one flat declaration row per primitive/operator.
  A function row carries its canonical name, kind, glyph, aliases, named
  implementation pair and properties (including the `il` inline mask:
  1 monadic, 2 dyadic).  Common primitives map to direct K helper globals
  (`+` → `add2`, `<` → `lt2`, …), so the compiler emits `add2[Vx;1j]`
  instead of a generic runtime dispatch.  `regbuild[]` generates the
  `f<name>` pair globals, `inlm`/`inld` inline maps, dense codepoint glyph
  table `gdt`, `dfnglyph`, dispatch dictionaries and reduce/scan/each
  lookup functions from that single table; there is no parallel `inlr`
  table and no per-entry dict copy.
- Dfn bodies are compiled to gk lambdas lazily on first call and invoked
  directly once compiled.  Each dfn has one record in the lazy table `lz`
  holding its lexer tokens, definition context and plain/operator mode; its
  monadic or dyadic body is compiled on that valence's first call, and when
  both are built the input tokens/context/mode are released, keeping the
  compiled source (and the compiled lambda for top-level dfns without closure
  captures, while capturing/self-referential and operator-derived bodies
  evaluate the cached source in their dispatcher scope).  Alpha-only dfns
  without a default left argument are token-checked for syntax at definition
  and their monadic call yields VALUE ERROR.  Dfn display compiles the needed
  body on demand so it still shows the same compiled gk lambdas.  For a
  top-level dfn applied with `¨`, the compiled body lambda is resolved once
  and applied with gk's own each, rather than re-entering the generic
  dfn-call wrapper per element.
- `regbuild[]` derives static tables and small direct lookup functions at
  load time from the registry.  This is load-time code generation from
  static data, not dynamic caching.
- `std/builtins.k` exposes gk reserved builtins directly as `.r` verb pairs,
  with no per-name wrapper lambdas.  `std/sys.k` resolves curl on first use
  of an HTTP/WebSocket helper instead of probing the shell at startup.

gk keeps a parse tree for every lambda statement, so many multi-statement
lambdas make the retained standard library dominate process memory in
long-running services.  Write multi-statement K lambdas and compiler-emitted
dfn bodies as one `if[1; ...; :result]` expression so each lambda has a single
statement; this roughly halves empty-runtime and service footprint without
changing language behaviour.

### gk boundary consequences

These unmodified-gk constraints shape gkapl code at the boundary:

- gk deep-copies borrowed lambda arguments on the first local assignment, so
  hot helpers that receive large vectors or table dicts stay local-free
  (continuation/accumulator parameters), and bracket calls keep balanced
  arguments so gk stays on its inline apply path instead of the copying
  generic path.
- gk keeps a parse tree per lambda statement, so compiler-emitted dfn bodies
  and multi-clause helpers use one `if[1; ...; :result]` statement and fewer
  lambdas; this halves process footprint without adding runtime machinery.
- gk cannot write to inherited fd 2 directly, so `std/run.k` sends shell-level
  diagnostics with `printf ... >&2`; `/dev/stderr` cannot be opened on sockets.
- gk is unmodified and prints its own source line and caret details for gk
  diagnostics; gkapl keeps lightweight `file:line:` and top-level
  `in: <statement>` locations around APL errors and does not suppress or patch
  gk's debug output.

The runtime should stay thin around gk:

- Prefer calling a gk builtin over reimplementing a loop in K.  Examples:
  `lin`/`dv`/`dvl`/`?`/`=`/`binl`/`sv`/`choose`/`log`/`exp`/`lcm`/`gcd` for
  set, membership, interval, decode, binomial and math primitives; gk `5:`
  for integer-vector display; gk `(types;delim) 0:` for schema CSV; gk `mul`
  for `+.×` and gk trig functions for `○`.
- Small arithmetic/comparison fast paths call the same gk verbs on simple
  numeric vectors and fall back to the generic conforming path for edge
  types or overflow guards.
- Fast paths exist only where measurements show a large hot-path gain.

## Non-goals / boundaries

The following are outside gkapl's mission and should not be added without a
concrete, common need:

- Treating gkapl as a complete APL implementation with its own array, box or
  type model; APL compatibility is pragmatic and layered on gk's model.
- A runtime cache layer owned by gkapl: persistent memoization of user
  function calls, global result caches, or mutable dispatch caches.
  gkapl has one mode: it compiles dfns directly to gk lambdas and drops the
  temporary dfn compiler tables (`dfninner`/`dfnval`) after each
  top-level statement, emitting compile-time runtime class checks
  (`isfn`/`isopv`/`gcls`) so global reassignments do not need source
  retention or recompilation.  A dfn keeps one record per dfn id in the lazy
  table `lz` (lexer tokens, definition context and mode) until its monadic or
  dyadic body is first called; that call compiles the gk source (and, where
  safe, caches the lambda), and the input tokens/context/mode are released
  once both valences are built.  Error reporting keeps only lightweight
  locations (`file:line:` and the top-level `in: <statement>`), with no
  error-frame dfn source tables of its own (unmodified gk prints its own
  source line and caret for gk diagnostics); gkapl has one mode, `--debug`
  is passed on as an ordinary argument (treated as a script name), and
  `GKAPL_DEBUG` is not read.  Per "short over complete", workspace source replay was removed
  rather than retained for `)save`/`)load`.  Aggressive compile-time lowering and
  simple JIT-style compilation are allowed; runtime caching is the boundary.
- A second runtime/array engine independent of gk.  Compilation must target
  executable gk code so the generated program uses gk's own performance.
- Chasing the last few percent toward hand-written gk at the cost of extra
  runtime machinery or long duplicated tables.

Rule of thumb when reviewing a runtime shortcut: benchmark it against the
simple generic path.  If the difference is small, delete the shortcut and
keep the implementation simple.  If it is a large hot-path difference, keep
it, keep it small/stateless, and record the decision rather than building
more layers around it.

## Module boundaries

- `std/lex.k`: UTF-8 APL lexer; glyph/punctuation data comes from the
  registry-derived codepoint table `gdt` and `dfnglyph`.
- `std/registry.k`: single declaration point for primitives/operators as
  flat rows (fn rows carry their named implementation pair and `il` inline
  mask); `regbuild` derives glyph tables, dispatch, inline maps and the
  `f<name>` pair globals at load time.
- `std/comp.k`: recursive-descent parser and direct single-pass emitter to
  gk source (no global node columns or multi-pass lowering); runtime class
  dispatch (`isfn`/`isopv`/`gcls`) for name-class-unknown globals, lazy
  dyadic dfn compilation with token syntax checks.
- `std/prim.k`: primitive helpers; prefer one-line gk wrappers and minimal
  fallbacks.
- `std/ops.k`: operators and reduce/scan/each plumbing.
- `std/ix.k`: bracket indexing, indexed assignment, and dict key encoding.
- `std/run.k`: runner, display formatting (gk `5:` fast path for integer
  vectors; on-demand compiled display for lazy dfn pairs), workspace/REPL
  glue.
- `std/builtins.k`: direct `.r` verb pairs for gk reserved builtins.
- `std/sys.k`: gk-backed system functions; curl is resolved on first use;
  schema CSV uses gk native delimited-record reader.
- `lib/`: optional APL libraries; keep them ordinary APL source.

See also [`docs/CONVENTIONS.md`](CONVENTIONS.md) for coding conventions and
[`docs/SPEC.md`](SPEC.md) for the language reference.
