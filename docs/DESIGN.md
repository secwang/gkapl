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
   the error location (`file:line:`, `in: <statement>`).
3. **Physical boundaries.**  The language boundary is GNU APL plus
   Dyalog-style dfns: glyphs, primitives, operators, axis rules, high minus
   `¯`, numeric vectors and display follow GNU APL; dfns, tacit trains,
   guards, `∇`, `⍺⍺`/`⍵⍵`, locals and nested dfns follow the dfn model.
   The runtime boundary is gk, taken unmodified: gk's arrays, nested lists,
   types, system functions and speed are the runtime model.  gkapl adds no
   gk source, binary or patch.  Inside these boundaries gkapl shortens;
   outside them it does not invent.

Consequences of the boundaries:

- A user should not have to choose which gkapl runtime or which gk to run.
  The command uses the runtime beside it and that runtime's `gk`.  Do not
  add environment variables, fallbacks, or alternate layouts that let the
  same command run a different gkapl or a different gk.
- Performance work belongs in lowering APL to gk and calling gk builtins,
  never in runtime apparatus.  Among equally short forms, measure on the hot
  path and keep the faster one; a fast path stays small and stateless.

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
- Dfn bodies are compiled to gk lambdas and invoked directly once compiled.
  The monadic body is compiled eagerly; the dyadic body is compiled on its
  first call and its source is cached (the compiled lambda is cached for
  top-level dfns without closure captures, while capturing/self-referential
  and operator-derived bodies evaluate the cached source in their dispatcher
  scope).  Alpha-only dfns without a default left argument are token-checked
  for syntax at definition but do not compile their dyadic body until called.
  Dfn display compiles the dyadic body on demand so it still shows the same
  compiled gk lambdas.  For a top-level dfn applied with `¨`, the body lambda
  is compiled directly and applied with gk's own each, rather than
  re-entering the generic dfn-call wrapper per element.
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
  temporary dfn compiler tables (`dfninner`/`dfnctx`/`dfnval`) after each
  top-level statement, emitting compile-time runtime class checks
  (`isfn`/`isopv`/`gcls`) so global reassignments do not need source
  retention or recompilation.  An unused dyadic dfn body retains only a
  compact APL source string until its first call (then the compiled source
  and, where safe, the lambda are cached).  Error reporting keeps only
  lightweight locations (`file:line:` and the top-level `in: <statement>`),
  with no retained dfn source or caret frames; gkapl has one mode, `--debug`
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
- `std/comp.k`: parser/compiler; preallocated node table, lazy dyadic dfn
  compilation with token syntax checks, lowering and generated gk code.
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
