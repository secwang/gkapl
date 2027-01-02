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

## ATW review (2027-01-02)

The project was reviewed with Arthur Taylor Whitney's taste as the standard:
one fact in one place, straight data, no bookkeeping in the middle of the
language, and let the array engine do the walking.  What was wrong:

- **One primitive described three times.**  A primitive's pair lived as an
  `f<name>::` global, its facts in `regr`, and its inline lowering in
  `inlr`; some pairs were inline lambdas.  Adding a primitive meant editing
  three places and keeping them in sync.
- **Hand-written scalar loops for array work.**  N-dimensional take/drop,
  decode/encode, Key grouping, path scans, lowercase/trim/width and list
  membership all stepped with `while`/indices where gk already has `ss`,
  `&`, `|`, `?`, `=`, `in`, `#` and vector arithmetic.  JSON input and
  output each copied the same quote/escape scanner.
- **Dead apparatus.**  The compiler carried a write-only node column (`zp`),
  dead helpers (`tk2m`, `dr2m`, `encl`, `rotate2`, `take2`, `drop2`, `fmt`,
  `atpos`, `zrops`, `fnumtxt`), duplicate `axn`/`Q0` definitions and
  copy-pasted At update paths; the test harness copied the same normalizer
  and runner into three files.
- **Two manuals.**  A 900-line README restated `SPEC.md`, `DESIGN.md` and
  `CONVENTIONS.md`; it was harder to keep true than the code.

What changed, in order of commits:

1. Dead compiler columns/helpers and duplicate definitions were deleted;
   reversal uses gk `|` directly.
2. The registry became one row per primitive, carrying its named
   implementation pair and `il` inline mask; `regbuild` generates the
   `f<name>` pairs, `inlm`/`inld`, glyph tables and lookup tables from it.
   Inline maps were diffed byte-for-byte against the previous runtime.  The
   generated complex lambda stubs became named helpers in `std/prim.k`.
3. Loader paths, lowercase/trim/width, file-existence checks and JSON key
   handling use one shared scanner / array operations; `gkstrim` is one
   vector expression.  `gk`'s `in` replaced manual membership loops in
   compiler state, runfile recursion and library helpers.
4. `take2m`/`drop2m` and `decode2`/`encode2` compute coordinates, masks and
   recurrences over vectors.  Key cells use `?` and `=` at every rank, so
   `groupidx` was deleted.  At update paths collapsed to one tail.
5. All three test runners share `t/harness.k`; the README is now a signpost
   and the details live in the topic documents.

Things intentionally left alone: the dynamic name-class branch compiler
(function vs array/operator retargeting requires re-parsing variants), the
lazy dyadic-body source cache (measured 25× on compile-heavy dfns), compiler
node-table lowering, gk's array model, and optional library internals whose
loops encode table schemas or persistence semantics.  No runtime result
cache, second runtime or external dependency was added.

## Compiler pass (2027-01-02, Linux x86-64)

Measured by alternating the same `bin/gk` with baseline `6b688c7` and the
current tree on one 1-vCPU host, minimum of six runs, in-process `\t`
per call: 160-line simple dfn compile 202.0 -> 163.3 ms (1.24x), lexer alone
27.9 -> 16.2 ms (1.72x), `lib/dfns/dfns.gkapl` load 1603 -> 1482 ms.
The lexer now dispatches on one byte-class conditional, slices numeric
literals once instead of appending chars, and grows its token vector
geometrically instead of copying the token list per token; doubled-quote
string scanning and comment/shebang skips guard index bounds explicitly.
The parser binds token kind/value once per loop and compares directly in the
hot scanners (`splitby`, `hasasg`, `findassign`, `dynand`, `dyncand`,
`selok`, `startsval`, `fnstart`), batches node emission with `|/e,ze@ch`,
uses vector indexing in `zcol`/`zarg`, and skips `parseassign` for plain
name assignments in `assignstart`; `pprim` returns directly per literal
instead of testing every alternative.  Emitted tokens and compiled sources
are byte-identical to the previous tree (differential lexer check across
all `.k`/`.gkapl` sources plus the full test suites).

## Hot-path pass (2027-01-02, Linux x86-64)

Measured on a 1-vCPU Broadwell host with the unmodified pinned gk v5.6.0
(`GK_VERSION`); baseline commit `6b688c7` and the current tree were both run
with the same gk binary, alternating runs, minimum of three per case, and
in-process `\t do[N; gkapl.runstr["..."]]` timings divided by N.  Raw gk floors
on the same host: for an 80 MB 10M-element i64 vector, one `+/` pass takes
8.7–9.7 ms (about 8.7 GB/s), `|/`/`&/` 9.1–9.6 ms, `!` 27.4 ms and `-` 51 ms;
i64 1000×1000 transpose is 72 ms and 300×300 `mul` is 44 ms.  A local-free K
lambda call is ~0.13 µs, one with a local assignment ~0.5 µs, and a scalar
`add2` call ~2.5 µs.

The remaining runtime overhead was in gkapl's own K code, not gk:

- gk deep-copies borrowed lambda arguments on the first local assignment.
  Hot K helpers therefore copied whole arguments (vectors, matrices and table
  dicts) on every call.  Arithmetic/comparison/reduce/scan/each fast paths,
  reshape, indexing, reduction dispatch and the gkapldb table helpers are now
  local-free or pass intermediate results through bracket-called helpers.
- Elementwise overflow guards (`x < lim & x > -lim`) allocated and walked
  temporary vectors.  The safe path now uses gk's C max/min reductions
  (`|/`, `&/`) plus the raw operation; the scalar fallback still preserves
  exact left-fold overflow errors.  Reduction is now min/max/sum, i.e. three
  bandwidth passes, and `+/⍳10000000` (56.6 ms) is at the measured
  iota + three-pass floor.
- A compound/list expression in the argument list of a call that also carries
  a table dict made gk copy the table.  gkapldb hot helpers no longer build
  such argument lists, write output tables once with `mk` instead of
  repeatedly amending a growing dict, use gk's batched `?/` find for lookups,
  share one group-slice set across all aggregates, and scatter window-join
  results into a local vector instead of functional list amends per group.
- `isfn`/`ap1`/`ap2` are local-free and call through `call1`/`call2`; this
  avoids copying function values and the slow expression-indexed closure
  call.  `sIO` is fixed at 0, so where/grade/index paths no longer subtract or
  add it merely to copy the index vector.
- Diagnostics: gk's `0:` to `/dev/stderr` reopens and truncates the path (and
  cannot open a socket fd); `senderr` writes through a shell `printf >&2` so
  it inherits fd 2, preserves previous errors and works on files, pipes and
  sockets without changing gk.

Measured in-process minimum per call, baseline → after:

| case | baseline ms | after ms | speedup |
|---|---:|---:|---:|
| `+/⍳10000000` | 477.65 | 56.64 | 8.43× |
| `+/1+⍳10000000` | 779.56 | 112.69 | 6.92× |
| `+/A×A` 1M | 41.15 | 12.64 | 3.25× |
| `+\⍳1000000` | 28.44 | 10.36 | 2.75× |
| `⍋⌽⍳1000000` | 19.99 | 16.55 | 1.21× |
| `⍸10000000⍴1 0` | 137.75 | 61.67 | 2.23× |
| `⍉1000 1000⍴⍳1000000` | 105.18 | 102.49 | 1.03× (gk `+` floor) |
| `⍴(-¨⍳10000000)` | 297.68 | 69.14 | 4.31× |
| `+/ {⍵+1}¨⍳1000000` | 19.00 | 11.40 | 1.67× |
| `A+.×B` 300×300 | 63.99 | 62.81 | 1.02× (gk `mul` floor) |
| `⍴(+/[1]1000 1000⍴⍳1000000)` | 21.92 | 10.73 | 2.04× |
| `+/1000 1000⍴⍳1000000` | 15.30 | 7.71 | 1.99× |

The gkapldb benchmark (100k rows, minimum of three alternating runs):
filter+project 5.40→1.08 ms (5.0×), group-by 48.02→7.95 ms (6.0×), sort
5.33→3.41 ms (1.56×), left join 10.53→2.61 ms (4.0×), fby 22.00→4.77 ms
(4.6×), asof join 15.73→13.16 ms (1.2×), multi-key join 53.33→11.61 ms
(4.6×), window join 122.19→28.56 ms (4.3×), xcols 0.09→0.08 ms.  The first
timed `build table` was 3.70→4.86 ms because the larger loaded runtime makes
the first large allocation colder; a second identical build is ~3.1 ms in
both trees.  HKEX 100-order workloads improved inserts 707→251 ms (2.8×) and
matches 1310→590 ms (2.2×).

Startup and loader time stayed within noise (empty `bin/gkapl` wall minimum
97.9 ms in both trees; in-process `load.k` 85.8→83.5 ms minimum).  No gk
source, binary or patch was changed; all changes are in `std/`, `std/ix.k`,
`std/ops.k`, `std/prim.k`, `std/run.k`, and `lib/gkapldb/gkapldb.k`.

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
  `GKAPL_DEBUG` is not read.  Per "performance over
  completeness", workspace source replay was removed rather
  than retained for `)save`/`)load`.  Aggressive compile-time lowering and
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

## Measured decisions (reference points)

| Change | Simple path | Kept fast path | Decision |
|---|---:|---:|---|
| `inl` compile-time lowering (`{⍵+1}¨⍳1M`) | ~2.1 s | ~1.35 s | compile-time lowering, keep |
| top-level dfn each body lambda | ~1.35 s | ~0.65 s | runtime small fast path, keep |
| direct primitive reduce/scan/each lookup | `+/[1]` 1000×1000 ~148 ms | ~58 ms | load-time generated lookup, keep |
| simple numeric primitive vector paths | `1+⍳10M` ~13 s | ~40–100 ms | thin gk verb wrappers, keep |
| gk `5:` integer-vector display | `⍕100000⍳100000` ~140 ms | ~13–22 ms | direct gk formatting, keep |
| gk native schema CSV | `⎕csv` 10k rows ~1.15 s | ~3–6 ms | gk builtin wrapper, keep |
| gk set/member/interval/decode wrappers | `x∊y` 2000×1000 ~304 ms | ~2.8 ms | replaces K loops with gk verbs, keep |
| `¨` direct apply for elementwise primitives | `-¨` 10M ~7.2 s | ~13–16 ms | registry `e` flag, keep |
| static derived-form lowering (`+/`, `+\`, `-¨`, `x+¨y`, `+/[1]`) | per-call `opred`/`opscan`/`opeach` + closure creation ~60–250 µs | direct `redlast`/`scanlast`/`sneg`/`evecdf`/`axred` calls ~2–10 µs | compiler lowering, keep |
| static train lowering (`f g x`, `(f g h) x`) | runtime `tralist` pair ~200 µs | inline direct calls | compiler lowering, keep |
| thin reduce/scan/each dispatch | `g:...; call1[g;x]` 20–40 µs/call (function arg + locals in gk) | ~2–5 µs via direct call/helper | remove gk closure-copy pattern, keep |
| flat primitive lifts for numeric rank>1 arrays | `A×A` 1000×1000 ~2–3.8 s, `A+A` ~1.2–1.9 s | ~12–20 ms via flatten + gk verb + reshape | thin gk-verb wrapper, keep |
| simple scalar dfn each lowering (`{⍵+1}¨⍳1M`) | ~1.4–2.0 s per-element dfn/`add2` | ~4 ms direct vectorized primitive call | compiler lowering, keep |
| compound scalar dfn each lowering (`{(⍵+1)×2}¨⍳1M`) | ~1.9 s per-element scalar calls | ~6–9 ms via elementwise body check + `dfnappmV` | compile-time token check, keep |
| dynamic derived operands (`f/`, `f\`, `f¨` with function variables) | runtime `opred`/`opscan`/`opeach` closure creation ~40–250 µs/call | direct `redlast`/`scanlast`/`eachmrt`/`eachdrt` helpers ~2–8 µs/call | thin runtime helpers, keep |
| generic user reduce/scan fallback (`rgo`/`scanvb`) | gk function-arg + locals fixed ~30 µs/call | global slot + local-free wrappers ~4 µs fixed | remove gk closure-copy pattern, keep |
| reduce/scan primitive dispatch after helper fix | `+/`/`+\` small inputs ~50–140 µs/call | ~5–10 µs/call | measured hot-path gain, keep |
| registry dict construction (superseded by flat registry rows below) | rebuild `reg`/`gd`/`freg`/... with `@[...]` copies, startup ~160 ms | in-place `d[k]:v` updates, startup ~64 ms | remove repeated global dict copy, later flattened |
| gk row-reduce dispatch for rank-2 arrays | `+/[1]` 1000×1000 ~9.8 ms | `+/'x` row handlers ~4.5 ms | thin gk-verb wrapper, keep |
| `numpair`/overflow guard scalar micro-fast paths | no measurable change | — | reverted, keep simple generic path |
| Workspace `)save`/`)load` and global-assignment source replay (`wssrc`) | source retention and serialization tables for workspace snapshots | feature removed | remove, short over complete |
| lazy dyadic dfn compilation | compile monadic and dyadic bodies eagerly; `days1` 165 ms, `dsprenest` 870 ms, `dfns` load 5.80 s / 31.3 MB RSS | monadic eager, dyadic first-call source cache; `days1` 14 ms, `dsprenest` 24 ms, `dfns` 2.00 s / 25.1 MB RSS | compile unused valence on first call, keep |
| flat registry data and direct globals | per-entry `def*`→`defreg`→`mkd` chain and dict copies; `registry.k` load 81 ms (Linux host) | flat rows, dense codepoint `gdt`, generated direct `f<name>` pairs and batched lookup getters; ~11 ms | remove layer copies, keep |
| single registry declaration | `f<name>` pair globals, `regr` metadata and `inlr` lowerings described the same primitive three times | one row per primitive with named impl pair and `il` mask; `regbuild` derives pair, glyph, dispatch and inline tables; `inlm`/`inld` verified identical | one source of truth, keep |
| compiler node table and source joins | `zp::zp,,i` and `@[...]` copy-amends per node, repeated string concat in `sx`/`cltxt` | preallocated columns with native index writes, one native `,/` join, sliced tokens; ~4% on simple dfn, larger on big bodies | remove quadratic copies, keep |
| direct `.r` builtin pairs | 200 wrapper lambdas in `std/builtins.k`; load ~3.6 ms | direct `.r` verb pairs; load ~1.5 ms and 200 fewer retained lambdas | remove wrappers, keep |
| lazy curl resolution (`std/sys.k`) | startup shell probe ~4.8 ms (sys load ~11.7 ms) | resolve on first `⎕curl`/`⎕http`/`⎕ws` use; sys load ~5.9 ms | remove startup shell call, keep |

Matrix row reductions for the static associative primitives (`+`/`×`/`⌈`/`⌊`) use
registry-generated row handlers (`+/'x`, ...) on rank-2 numeric arrays; the
generic fallback stays for other functions and types.  Transpose and index-of
remain bound by gk primitives (`+x` on i64 matrices, `?/`); their wrapper
overhead is small and no extra runtime machinery is added.

Nested dfns that capture outer locals keep the generic each path because
their body is compiled inside the wrapper's scope; their fast path would
need extra closure machinery, so it stays simple.  Elementwise scalar dfn
bodies are detected from their tokens and applied to the whole argument;
dynamic variables that hold arbitrary dfn bodies still take the per-element
each path.  `invadd` deduplicates keys so dynamic derived forms no longer
grow `invreg` on every evaluation.

## Measured before/after (Linux x86-64 host, ASLR disabled)

The host timings below are in-process `\t` or wall-clock medians; RSS is
gk's max RSS reported by `wait4`.  Timings are intentionally relative
reference points (absolute values vary by machine).  The startup/RSS rows
were taken while gkapl still patched gk; gk is now built unmodified
(`6b688c7`), where an empty gkapl reports roughly 54 MB RSS, so re-measure
before comparing startup memory.

| Measurement | Before | After |
|---|---:|---:|
| `printf 'x←1+1\n' \| bin/gkapl` (wall / max RSS) | 165 ms / 24.3 MB | 94 ms / 24.3 MB |
| empty `bin/gkapl` (wall / max RSS) | 153 ms / 24.2 MB | 90 ms / 24.2 MB |
| `registry.k` load | 81 ms | 11 ms |
| `builtins.k` load | 3.6 ms | 1.5 ms |
| `sys.k` load | 11.7 ms | 5.9 ms |
| `days1` (20-line dfn compile) | 165 ms | 14 ms |
| `dsprenest` (43-line nested dfn compile) | 870 ms | 24 ms |
| simple 160-line dfn `runstr` | 404 ms | 231 ms |
| `lib/dfns/dfns.gkapl` load (wall / max RSS) | 5.80 s / 31.3 MB | 2.00 s / 25.1 MB |

### ATW refactor measurements (Linux x86-64, 2027-01-02)

Measured by alternating the same `bin/gk` and an `efb5c7c` worktree with the
current tree on one 1-vCPU host (9 runs for in-process `\t`, 3 for the
1.8 s `dfns` load and 9 for short wall runs); values are min / median.
This host has noticeable scheduling noise, so differences of a few percent
are not significant.  RSS is gk's max RSS via `wait4` and also varies by a
few MB run to run.  All functional suites stayed green throughout.

| Measurement | `efb5c7c` | after |
|---|---:|---:|
| `printf 'x←1+1\n' \| bin/gkapl` wall / RSS | 82.9 / 87.3 ms, 22.0 / 23.8 MB | 83.2 / 87.9 ms, 21.8 / 21.9 MB |
| empty `bin/gkapl` wall | 78.5 / 79.6 ms | 78.9 / 81.7 ms |
| `load.k` full standard library (in-process) | 68.25 / 71.24 ms | 66.67 / 73.12 ms |
| `registry.k` load | 11.56 / 12.38 ms | 12.17 / 12.98 ms |
| `builtins.k` load | 1.67 / 1.74 ms | 1.66 / 1.84 ms |
| `sys.k` reload | 5.95 / 6.35 ms | 5.65 / 6.07 ms |
| 160-line simple dfn compile | 86.72 / 91.09 ms | 89.90 / 94.89 ms |
| `days1` (20-line dfn compile) | 13.19 / 13.99 ms | 13.08 / 14.83 ms |
| `dsprenest` (43-line nested dfn compile) | 23.35 / 24.78 ms | 24.01 / 25.33 ms |
| `lib/dfns/dfns.gkapl` load (wall) | 1787 / 1805 ms | 1727 / 1763 ms |

No measured path regressed materially; `dfns` load was slightly faster and
the other timings stayed within run-to-run noise.  The refactors reduce code
and duplicate state rather than trading runtime machinery for speed; no
cache layer was added.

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
