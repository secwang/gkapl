/ gk bridge: raw gk verbs and K helpers shared by the standard library.

cvec::{[x] $[((4:x)=3); ,x; x]}

/ raw gk colon verbs exposed as ⎕0 ⎕1 ⎕2 ⎕3 ⎕4 ⎕5 ⎕6 ⎕8
Q1::({[x] 1:cvec x};{[x;y] (cvec x) 1:y})
Q2::({[x] 2:x};{[x;y] x 2:y})
/ ⎕ffi: lib ⎕ffi (name valence) links a C extension built against gk.h.
/ gk 2: wants an i32 valence; APL integers are i64.
toi32::{[x] 0$$x}
ffimk::{[lf;v] $[(v=0); ({[x] lf[]};monoerr); $[(v=1); ({[x] lf[x]};monoerr); $[(v=2); (monoerr;{[x;y] lf[x;y]}); '"DOMAIN ERROR"]]]}
Qffi::(monoerr;{[lib;spec]if[1; v:toi32 spec@1; if[(v<0)|(v>2); '"DOMAIN ERROR"]; p:cvec lib; nm:cvec spec@0; lf:p 2:(nm;v); :(ffimk[lf;v])]})
Q3::({[x] 3:x};{[x;y] x 3:y})
Q4::({[x] 4:x};{[x;y] x 4:y})
Q5::({[x] 5:x};monoerr)
Q6::({[x] 6:cvec x};{[x;y] (cvec x) 6:cvec y})
Q8::({[x] 8:cvec x};{[x;y] x 8:y})
Q0::({[x] 0:cvec x};{[x;y] (cvec x) 0:cvec y})
Qgk::({[x] . cvec x};monoerr)
/ UTF-8 byte string <-> Unicode codepoint vector
u8dec::{[s]if[1;
  s:cvec s;
  if[(#s)=0; :0#0j];
  bs:ic s;
  if[(4:bs)>0; bs:1#bs];
  n:#bs; i:0; out:0#0j;
  while[i<n;
    b:bs@i;
    if[b<128; out:out,0j+b; i:i+1];
    if[b>127;
      cp:0; ln:0;
      if[(b>193)&(b<224)&((i+1)<n);
        c1:bs@(i+1);
        if[(c1>127)&(c1<192); cp:((b-192)*64)+(c1-128); ln:2];
      ];
      if[(b>223)&(b<240)&((i+2)<n);
        c1:bs@(i+1); c2:bs@(i+2);
        if[(c1>127)&(c1<192)&(c2>127)&(c2<192);
          cp:(((b-224)*4096)+((c1-128)*64)+(c2-128));
          if[(cp>2047)&((cp<55296)|(cp>57343)); ln:3];
        ];
      ];
      if[(b>239)&(b<245)&((i+3)<n);
        c1:bs@(i+1); c2:bs@(i+2); c3:bs@(i+3);
        if[(c1>127)&(c1<192)&(c2>127)&(c2<192)&(c3>127)&(c3<192);
          cp:(((b-240)*262144)+((c1-128)*4096)+((c2-128)*64)+(c3-128));
          if[(cp>65535)&(cp<1114112); ln:4];
        ];
      ];
      if[ln=0; '"DOMAIN ERROR"];
      out:out,0j+cp; i:i+ln;
    ];
  ];
  :(out)]}
u8enc::{[x]if[1;
  tx:4:x;
  if[~((tx=1)|(tx=2)|(tx=8)|(tx=9)|(tx=(-1))|(tx=(-2))|(tx=(-8))|(tx=(-9))); '"DOMAIN ERROR"];
  if[(#x)=0; :""];
  isatx:(tx>0);
  if[isatx;
    if[(x<0)|(x>1114111)|(~(x=_ x))|((x>55295)&(x<57344)); '"DOMAIN ERROR"];
  ];
  if[~isatx;
    if[&/((x<0)|(x>1114111)|(~(x=_ x))|((x>55295)&(x<57344))); '"DOMAIN ERROR"];
  ];
  if[isatx; if[x<128; :ci 0$$x]];
  if[~isatx; if[&/(x<128); :ci 0$$x]];
  xs:$[isatx; 1#0j+_x; 0j+_x];
  n:#xs; i:0; out:0#0;
  while[i<n;
    cp:xs@i;
    if[cp<128; out:out,cp];
    if[(cp>127)&(cp<2048); out:out,(192+(cp div 64)),(128+(cp!64))];
    if[(cp>2047)&(cp<65536); out:out,(224+(cp div 4096)),(128+((cp div 64)!64)),(128+(cp!64))];
    if[cp>65535; out:out,(240+(cp div 262144)),(128+((cp div 4096)!64)),(128+((cp div 64)!64)),(128+(cp!64))];
    i:i+1;
  ];
  :(ci 0$$out)]}
Qucs::({[x]if[1; t:4:x; :($[(t=3)|(t=(-3)); u8dec x; u8enc x])]};monoerr)

shq::{[s] "'",ssr[s;"'";"'\\''"],"'"}
jl::{[r]if[1; n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; :(o)]}
