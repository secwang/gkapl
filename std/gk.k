/ gk bridge: raw gk verbs and K helpers shared by the standard library.

cvec::{[x] $[((4:x)=3); ,x; x]}

/ raw gk colon verbs exposed as ⎕0 ⎕1 ⎕2 ⎕3 ⎕4 ⎕5 ⎕6 ⎕8
Q1::({[x] 1:cvec x};{[x;y] (cvec x) 1:y})
Q2::({[x] 2:x};{[x;y] x 2:y})
/ ⎕ffi: lib ⎕ffi (name valence) links a C extension built against gk.h.
/ gk 2: wants an i32 valence; APL integers are i64.
toi32::{[x] 0$$x}
ffimk::{[lf;v] $[(v=0); ({[x] lf[]};monoerr); $[(v=1); ({[x] lf[x]};monoerr); $[(v=2); (monoerr;{[x;y] lf[x;y]}); '"DOMAIN ERROR"]]]}
Qffi::(monoerr;{[lib;spec] v:toi32 spec@1; if[(v<0)|(v>2); '"DOMAIN ERROR"]; p:cvec lib; nm:cvec spec@0; lf:p 2:(nm;v); ffimk[lf;v]})
Q3::({[x] 3:x};{[x;y] x 3:y})
Q4::({[x] 4:x};{[x;y] x 4:y})
Q5::({[x] 5:x};monoerr)
Q6::({[x] 6:cvec x};{[x;y] (cvec x) 6:cvec y})
Q8::({[x] 8:cvec x};{[x;y] x 8:y})
Q0::({[x] 0:cvec x};{[x;y] (cvec x) 0:cvec y})
Qgk::({[x] . cvec x};monoerr)
Qucs::({[x]
  t:4:x;
  if[(t=3)|(t=(-3)); :0j+ic x];
  if[~numty[t]; '"DOMAIN ERROR"];
  if[((#x)=0); :""];
  if[isat x; if[(x<0)|(x>255)|(~(x=_ x)); '"DOMAIN ERROR"]; :ci 0$$x];
  if[&/((x<0)|(x>255)|(~(x=_ x))); '"DOMAIN ERROR"];
  :ci 0$$x};monoerr)

shq::{[s] "'",ssr[s;"'";"'\\''"],"'"}
jl::{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
