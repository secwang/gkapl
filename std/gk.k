/ gk bridge: raw gk verbs and K helpers shared by the standard library.

cvec::{[x] $[((4:x)=3); ,x; x]}

/ raw gk colon verbs exposed as ⎕0 ⎕1 ⎕2 ⎕3 ⎕4 ⎕5 ⎕6 ⎕8
Q1::({[x] 1:cvec x};{[x;y] (cvec x) 1:y})
Q2::({[x] 2:x};{[x;y] x 2:y})
Q3::({[x] 3:x};{[x;y] x 3:y})
Q4::({[x] 4:x};{[x;y] x 4:y})
Q5::({[x] 5:x};monoerr)
Q6::({[x] 6:cvec x};{[x;y] (cvec x) 6:cvec y})
Q8::({[x] 8:cvec x};{[x;y] x 8:y})
Q0::({[x] 0:cvec x};{[x;y] (cvec x) 0:cvec y})
Qgk::({[x] . cvec x};monoerr)

shq::{[s] "'",ssr[s;"'";"'\\''"],"'"}
jl::{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
