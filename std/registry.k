/ gkapl primitive and operator registry: the single declaration point.
/ Each entry is keyed by its canonical APL token name and records:
/   k  kind (`fn / `op / `spec / `punct)
/   g  primary display glyph (also used for dfn source display)
/   a  extra accepted glyph spellings (GNU APL aliases)
/ Function entries (`fn) add:
/   p   function pair value (monadic; dyadic) or axis-capable 4-list
/   n   legacy pair-global names kept as aliases (optional)
/   inv 1 marks the pair as its own inverse (optional)
/   im/id  monadic/dyadic inline codegen lambdas (optional)
/   rid reduce identity, rf fast reduce, sf fast scan (optional)
/   em/ed fast each monadic/dyadic handlers (optional)
/   di  dyadic power-inverse lambda (optional)
/   role  fast-path role symbol (`plus / `times) (optional)
/   si scan-inverse pair or `selfscan (optional)
/ Operator entries (`op) add:
/   c   constructor function name (global emitted by the compiler)
/   m   mode: `post (c[base]), `arg (c[base;operand]), `jot (special)
/   dy  value-left dyadic handler name, e.g. "slashd" (optional)
/   bare/bp  bare-operator pair global name and pair value (optional)
/ regbuild derives gd (glyph table), dfnglyph, f<name> globals, inline
/ tables, fast-path tables, inverse entries and operator dispatch from reg.

mkd:{[ps] d:.(); i:0; while[i<#ps; kk:ps@i; vv:ps@(i+1); d[kk]:vv; i+:2]; d}
reg:.()
defreg:{[nm;k;g;a;x] x[`k]:k; x[`g]:g; x[`a]:a; reg::.[reg;(),nm;:;x]; nul}
deffn:{[nm;g;a;p;x] x[`p]:p; defreg[nm;`fn;g;a;x]}
defop:{[nm;g;a;c;m;x] x[`c]:c; x[`m]:m; defreg[nm;`op;g;a;x]}
defsym:{[nm;k;g;a] defreg[nm;k;g;a;.()]}

/ ---- primitive functions ----
deffn[`plus;"+";();(fasn;add2);mkd[(`inv;1;`im;{[e] e};`id;{[l;r] sx[("add2[";l;";";r;"]")]};`rid;0j;`rf;{[x] $[isivec[x]; redplus x; +/x]};`sf;{[x] $[isivec[x]; scanplus x; +\x]};`si;(invscanplus;monoerr);`di;{[x;y] y-x};`role;`plus;`em;{[x] x};`ed;{[x;y] add2[x;y]})]]
deffn[`minus;"-";();(sneg;sub2);mkd[(`inv;1;`im;{[e] sx[("sneg[";e;"]")]};`id;{[l;r] sx[("sub2[";l;";";r;"]")]};`di;{[x;y] x-y};`em;{[x] sneg[x]};`ed;{[x;y] sub2[x;y]})]]
deffn[`times;"×";();(sgnv;mul2);mkd[(`id;{[l;r] sx[("mul2[";l;";";r;"]")]};`rid;1j;`rf;{[x] $[isivec[x]; redtimes x; */x]};`sf;{[x] $[isivec[x]; scantimes x; *\x]};`di;{[x;y] y%x};`role;`times;`ed;{[x;y] mul2[x;y]})]]
deffn[`divide;"÷";();(%;div2);mkd[(`inv;1;`im;{[e] sx[("(%(";e;"))")]};`id;{[l;r] sx[("div2[";l;";";r;"]")]};`di;{[x;y] x%y};`em;{[x] %x};`ed;{[x;y] x%y})]]
deffn[`ceiling;"⌈";();(apceil;mx);mkd[(`n;(,"fceil");`im;{[e] sx[("(apceil (";e;"))")]};`id;{[l;r] sx[("mx[";l;";";r;"]")]};`rf;{[x] |/x};`sf;{[x] |\x};`em;{[x] apceil x};`ed;{[x;y] x|y})]]
deffn[`floor;"⌊";();(apfloor;mn);mkd[(`im;{[e] sx[("(apfloor (";e;"))")]};`id;{[l;r] sx[("mn[";l;";";r;"]")]};`rf;{[x] &/x};`sf;{[x] &\x};`em;{[x] apfloor x};`ed;{[x;y] x&y})]]
deffn[`abs;"|";(,"∣");(sabs;resv);mkd[(`im;{[e] sx[("sabs[";e;"]")]};`em;{[x] sabs[x]})]]
deffn[`binom;"!";();(factv;chov);.()]
deffn[`circle;"○";();({[x] x*3.141592653589793};circ2v);.()]
deffn[`and;"∧";();(monoerr;lcmv);mkd[(`rid;1j;`rf;{[x] lcm/x})]]
deffn[`or;"∨";();(monoerr;gcdv);mkd[(`rid;0j;`rf;{[x] gcd/x})]]
deffn[`nand;"⍲";();(monoerr;nand2);.()]
deffn[`nor;"⍱";();(monoerr;nor2);.()]
deffn[`less;"<";();(monoerr;lt2);mkd[(`n;(,"flt");`id;{[l;r] sx[("lt2[";l;";";r;"]")]};`ed;{[x;y] x<y})]]
deffn[`le;"≤";();(monoerr;le);.()]
deffn[`equal;"=";();(monoerr;eq2);mkd[(`n;(,"feq");`id;{[l;r] sx[("eq2[";l;";";r;"]")]};`ed;{[x;y] x=y})]]
deffn[`ge;"≥";();(monoerr;ge);.()]
deffn[`greater;">";();(monoerr;gt2);mkd[(`n;(,"fgt");`id;{[l;r] sx[("gt2[";l;";";r;"]")]};`ed;{[x;y] x>y})]]
deffn[`neq;"≠";();(nubmask;neq);mkd[(`si;`selfscan)]]
deffn[`match;"≡";();(depth;matcheq);.()]
deffn[`notmatch;"≢";();(tally;{[x;y] 1-matcheq[x;y]});mkd[(`n;(,"ftally"))]]
deffn[`rho;"⍴";(,"ρ");(shp0;rho2);.()]
deffn[`comma;",";();(ravel;cat2);mkd[(`rid;emp)]]
deffn[`comma1;"⍪";();(fasn;lam2);.()]
deffn[`rev;"⌽";();(revlast;rotlast2;revaxm;rotaxd);mkd[(`inv;1)]]
deffn[`rev1;"⊖";();(revfirst;rotfirst2;revaxm;rotaxd);mkd[(`inv;1)]]
deffn[`transpose;"⍉";();(trans;trans2;nyi2;nyi2);mkd[(`inv;1)]]
deffn[`take;"↑";();(first1;take2m;nyi2;nyi2);.()]
deffn[`drop;"↓";();(monoerr;drop2m;nyi2;nyi2);.()]
deffn[`enclose;"⊂";();(box;nyi2);mkd[(`n;(,"fbox"))]]
deffn[`pick;"⊃";();(first1;pick2);mkd[(`n;(,"fdisclose"))]]
deffn[`index;"⌷";();(monoerr;index2);.()]
deffn[`member;"∊";(,"ϵ");(enlist1;member2);.()]
deffn[`find;"⍷";();(monoerr;find2);.()]
deffn[`interval;"⍸";();(where1;interval2);.()]
deffn[`iota;"⍳";(,"ι");(iota1;iota2);.()]
deffn[`gradeup;"⍋";();({[x] sIO+<x};nyi2);mkd[(`n;(,"fgrade"))]]
deffn[`gradedown;"⍒";();({[x] sIO+>x};nyi2);mkd[(`n;(,"fgraded"))]]
deffn[`format;"⍕";();({[x] fmtval x};nyi2);.()]
deffn[`execute;"⍎";();(execstr;nyi2);.()]
deffn[`domino;"⌹";();(dom1;dom2);.()]
deffn[`decode;"⊥";();(monoerr;decode2);.()]
deffn[`encode;"⊤";();(monoerr;encode2);.()]
deffn[`loga;"⍟";();({[x] mo[log;x]};{[x;y] (mo[log;y])%mo[log;x]});.()]
deffn[`roll;"?";();(roll1;roll2);.()]
deffn[`power;"⋆";(,"*");({[x] mo[exp;x]};pow2);.()]
deffn[`inter;"∩";();(monoerr;inter2);.()]
deffn[`union;"∪";();(uniq;union2);.()]
deffn[`without;"∼";(,"~");(monoerr;without2);.()]
deffn[`left;"⊣";();(fasn;{x});mkd[(`inv;1)]]
deffn[`right;"⊢";();(fasn;{y});mkd[(`inv;1)]]
deffn[`display;"⎕←";();(disp;monoerr);.()]

/ ---- primitive operators ----
defop[`each;"¨";();"opeach";`post;.()]
defop[`slash;"/";();"opred";`post;mkd[(`dy;"slashd";`bare;"fslash";`bp;(monoerr;{[x;y] rep2[x;y]}))]]
defop[`slash1;"⌿";();"opred1";`post;mkd[(`dy;"slash1d";`bare;"fslash";`bp;(monoerr;{[x;y] rep2[x;y]}))]]
defop[`bslash;"\\";();"opscan";`post;mkd[(`dy;"bslashd";`bare;"fbslash";`bp;(monoerr;{[x;y] nyi2[x;y]}))]]
defop[`bslash1;"⍀";();"opscan1";`post;mkd[(`dy;"bslash1d";`bare;"fbslash";`bp;(monoerr;{[x;y] nyi2[x;y]}))]]
defop[`dot;".";();"opinner";`arg;.()]
defop[`jot;"∘";();"";`jot;.()]
defop[`rank;"⍤";();"oprank";`arg;.()]
defop[`powerop;"⍣";();"oppow";`arg;.()]
defop[`commute;"⍨";();"opcomm";`post;.()]
defop[`key;"⌸";();"opkey";`post;.()]
defop[`stencil;"⌺";();"opstencil";`arg;.()]
defop[`variant;"⍠";();"opvariant";`arg;.()]

/ ---- special names and punctuation ----
defsym[`alpha;`spec;"⍺";()]
defsym[`omega;`spec;"⍵";()]
defsym[`zilde;`spec;"⍬";()]
defsym[`nabla;`spec;"∇";()]
defsym[`quad;`spec;"⎕";()]
defsym[`alphaop;`spec;"⍺⍺";()]
defsym[`omegaop;`spec;"⍵⍵";()]
defsym[`nablaop;`spec;"∇∇";()]
defsym[`lp;`punct;"(";()]
defsym[`rp;`punct;")";()]
defsym[`lb;`punct;"[";()]
defsym[`rb;`punct;"]";()]
defsym[`lc;`punct;"{";()]
defsym[`rc;`punct;"}";()]
defsym[`semi;`punct;";";()]
defsym[`colon;`punct;":";()]
defsym[`assign;`punct;"←";()]
defsym[`diamond;`punct;"⋄";(,"◊")]
defsym[`comment;`punct;"⍝";()]
defsym[`arrow;`punct;"→";()]
defsym[`highminus;`punct;"¯";()]

/ ---- derive tables and globals from reg ----
regbuild:{[]
  gd::.()
  dfnglyph::.()
  freg::.()
  invreg::()
  redidreg::()
  redfastreg::()
  scanfreg::()
  eachmreg::()
  eachdreg::()
  scaninvreg::()
  dyinvreg::()
  rolereg::.()
  breg::.()
  opreg::.()
  opdy::.()
  opbare::.()
  oplead::.()
  inlmono::.()
  inldyad::.()
  gsrc:""
  ks:!reg
  i:0
  while[i<#ks;
    nm:ks@i; e:reg[nm]; k:e[`k]; g:e[`g]
    dfnglyph::.[dfnglyph;(),nm;:;g]
    gls:,(g)
    aa:e[`a]
    if[~(nul~aa); j:0; while[j<#aa; gls:gls,,aa@j; j+:1]]
    j:0
    while[j<#gls;
      gs:gls@j; bs:tovec ic gs
      if[(#bs)>0; dd:ud[bs;0]; if[(#bs)=(dd@1); gk:`$("p",$dd@0); if[~(nul~gd[gk]); '"REGISTRY ERROR"]; gd::.[gd;gk;:;(k;nm)]]]
      j+:1]
    if[k=`fn;
      p:e[`p]
      if[~(isfn[p]); '"REGISTRY ERROR"]
      freg::.[freg;(),nm;:;p]
      gsrc:gsrc,(".k.gkapl.f",($nm),"::.k.gkapl.freg[`",($nm),"];")
      xn:e[`n]
      if[~(nul~xn);
        j:0
        while[j<#xn;
          gsrc:gsrc,(".k.gkapl.",(xn@j),"::.k.gkapl.freg[`",($nm),"];")
          j+:1]
      ]
    ]
    if[k=`op;
      v:e[`bp]
      if[~(nul~v);
        bn:e[`bare]
        breg::.[breg;(),`$bn;:;v]
        gsrc:gsrc,(".k.gkapl.",bn,"::.k.gkapl.breg[`",bn,"];")
      ]
    ]
    i+:1]
  . gsrc
  i:0
  while[i<#ks;
    nm:ks@i; e:reg[nm]; k:e[`k]
    if[k=`fn;
      p:e[`p]
      v:e[`inv]; if[~(nul~v); invadd[p;p]]
      v:e[`rid]; if[~(nul~v); redidreg::redidreg,,(p;v)]
      v:e[`rf]; if[~(nul~v); redfastreg::redfastreg,,(p;v)]
      v:e[`sf]; if[~(nul~v); scanfreg::scanfreg,,(p;v)]
      v:e[`em]; if[~(nul~v); eachmreg::eachmreg,,(p;v)]
      v:e[`ed]; if[~(nul~v); eachdreg::eachdreg,,(p;v)]
      v:e[`si]; if[~(nul~v); iv:$[(v~`selfscan); opscanraw[p]; v]; scaninvreg::scaninvreg,,(p;iv)]
      v:e[`di]; if[~(nul~v); dyinvreg::dyinvreg,,(p;v)]
      v:e[`role]; if[~(nul~v); rolereg::.[rolereg;(),v;:;p]]
      v:e[`im]; if[~(nul~v); inlmono::.[inlmono;(),`$("f",$nm);:;v]]
      v:e[`id]; if[~(nul~v); inldyad::.[inldyad;(),`$("f",$nm);:;v]]
    ]
    if[k=`op;
      if[(nul~(e[`c]))|(nul~(e[`m])); '"REGISTRY ERROR"]
      opreg::.[opreg;(),nm;:;e]
      v:e[`dy]; if[~(nul~v); opdy::.[opdy;(),nm;:;v]; oplead::.[oplead;(),nm;:;1]]
      v:e[`bare]; if[~(nul~v); opbare::.[opbare;(),nm;:;v]]
    ]
    i+:1]
  nul}
regbuild[]
