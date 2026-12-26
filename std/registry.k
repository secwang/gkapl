/ gkapl primitive and operator registry: the single declaration point.
/ Simplicity comes first: each entry declares only the primitive data.
/   k  kind (`fn / `op / `spec / `punct)
/   g  primary display glyph (also used for dfn source display)
/   a  extra accepted glyph spellings (GNU APL aliases)
/ Function entries (`fn) add:
/   p    function pair value (monadic; dyadic) or axis-capable 4-list
/   inv  1 marks the pair as its own inverse (optional)
/   di   dyadic power-inverse lambda (optional)
/   si   scan-inverse pair or `selfscan (optional)
/   rid  reduce identity (optional)
/   rf   fast reduce handler (optional)
/   sf   fast scan handler (optional)
/ Operator entries (`op) add:
/   c    constructor function name (global emitted by the compiler)
/   m    mode: `post (c[base]), `arg (c[base;operand]), `jot (special)
/   dy   value-left dyadic handler name, e.g. "slashd" (optional)
/   bare bare-operator pair name, e.g. "fslash" (optional)
/ regbuild derives gd (glyph table), dfnglyph, f<name> globals, reduce/scan
/ tables, inverse entries and operator dispatch from reg.

mkd:{[ps] d:.(); i:0; while[i<#ps; kk:ps@i; vv:ps@(i+1); d[kk]:vv; i+:2]; d}
reg:.()
defreg:{[nm;k;g;a;x] x[`k]:k; x[`g]:g; x[`a]:a; reg::.[reg;(),nm;:;x]; nul}
deffn:{[nm;g;a;p;s] x:mkd s; x[`p]:p; defreg[nm;`fn;g;a;x]}
defp:{[nm;g;p] deffn[nm;g;();p;()]}
defa:{[nm;g;a;p] deffn[nm;g;a;p;()]}
defi:{[nm;g;p] deffn[nm;g;();p;(`inv;1)]}
defop:{[nm;g;a;c;m;s] x:mkd s; x[`c]:c; x[`m]:m; defreg[nm;`op;g;a;x]}
defsym:{[nm;k;g;a] defreg[nm;k;g;a;.()]}

/ ---- primitive functions ----
deffn[`plus;"+";();(fasn;add2);(`inv;1;`rid;0j;`rf;rfplus;`sf;sfplus;`si;(invscanplus;monoerr);`di;diadd)]
deffn[`minus;"-";();(sneg;sub2);(`inv;1;`di;disub)]
deffn[`times;"×";();(sgnv;mul2);(`rid;1j;`rf;rftimes;`sf;sftimes;`di;dimul)]
deffn[`divide;"÷";();(%;div2);(`inv;1;`di;didiv)]
deffn[`ceiling;"⌈";();(apceil;mx);(`rf;rfmax;`sf;sfmax)]
deffn[`floor;"⌊";();(apfloor;mn);(`rf;rfmin;`sf;sfmin)]
defa[`abs;"|";(,"∣");(sabs;resv)]
defp[`binom;"!";(factv;chov)]
defp[`circle;"○";({[x] x*3.141592653589793};circ2v)]
deffn[`and;"∧";();(monoerr;lcmv);(`rid;1j;`rf;rflcm)]
deffn[`or;"∨";();(monoerr;gcdv);(`rid;0j;`rf;rfgcd)]
defp[`nand;"⍲";(monoerr;nand2)]
defp[`nor;"⍱";(monoerr;nor2)]
defp[`less;"<";(monoerr;lt2)]
defp[`le;"≤";(monoerr;le)]
defp[`equal;"=";(monoerr;eq2)]
defp[`ge;"≥";(monoerr;ge)]
defp[`greater;">";(monoerr;gt2)]
deffn[`neq;"≠";();(nubmask;neq);(`si;`selfscan)]
defp[`match;"≡";(depth;matcheq)]
defp[`notmatch;"≢";(tally;{[x;y] 1-matcheq[x;y]})]
defa[`rho;"⍴";(,"ρ");(shp0;rho2)]
deffn[`comma;",";();(ravel;cat2);(`rid;emp)]
defp[`comma1;"⍪";(fasn;lam2)]
defi[`rev;"⌽";(revlast;rotlast2;revaxm;rotaxd)]
defi[`rev1;"⊖";(revfirst;rotfirst2;revaxm;rotaxd)]
defi[`transpose;"⍉";(trans;trans2;nyi2;nyi2)]
defp[`take;"↑";(first1;take2m;nyi2;nyi2)]
defp[`drop;"↓";(monoerr;drop2m;nyi2;nyi2)]
defp[`enclose;"⊂";(box;nyi2)]
defp[`pick;"⊃";(first1;pick2)]
defp[`index;"⌷";(monoerr;index2)]
defa[`member;"∊";(,"ϵ");(enlist1;member2)]
defp[`find;"⍷";(monoerr;find2)]
defp[`interval;"⍸";(where1;interval2)]
defa[`iota;"⍳";(,"ι");(iota1;iota2)]
defp[`gradeup;"⍋";({[x] sIO+<x};nyi2)]
defp[`gradedown;"⍒";({[x] sIO+>x};nyi2)]
defp[`format;"⍕";({[x] fmtval x};nyi2)]
defp[`execute;"⍎";(execstr;nyi2)]
defp[`domino;"⌹";(dom1;dom2)]
defp[`decode;"⊥";(monoerr;decode2)]
defp[`encode;"⊤";(monoerr;encode2)]
defp[`loga;"⍟";({[x] mo[log;x]};{[x;y] (mo[log;y])%mo[log;x]})]
defp[`roll;"?";(roll1;roll2)]
defa[`power;"⋆";(,"*");({[x] mo[exp;x]};pow2)]
defp[`inter;"∩";(monoerr;inter2)]
defp[`union;"∪";(uniq;union2)]
defa[`without;"∼";(,"~");(without1;without2)]
defi[`left;"⊣";(fasn;{x})]
defi[`right;"⊢";(fasn;{y})]
defp[`display;"⎕←";(disp;monoerr)]

/ ---- primitive operators ----
defop[`each;"¨";();"opeach";`post;()]
defop[`slash;"/";();"opred";`post;(`dy;"slashd";`bare;"fslash")]
defop[`slash1;"⌿";();"opred1";`post;(`dy;"slash1d";`bare;"fslash")]
defop[`bslash;"\\";();"opscan";`post;(`dy;"bslashd";`bare;"fbslash")]
defop[`bslash1;"⍀";();"opscan1";`post;(`dy;"bslash1d";`bare;"fbslash")]
defop[`dot;".";();"opinner";`arg;()]
defop[`jot;"∘";();"";`jot;()]
defop[`rank;"⍤";();"oprank";`arg;()]
defop[`powerop;"⍣";();"oppow";`arg;()]
defop[`commute;"⍨";();"opcomm";`post;()]
defop[`key;"⌸";();"opkey";`post;()]
defop[`stencil;"⌺";();"opstencil";`arg;()]
defop[`variant;"⍠";();"opvariant";`arg;()]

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
  scaninvreg::()
  dyinvreg::()
  opreg::.()
  opdy::.()
  opbare::.()
  oplead::.()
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
      v:e[`si]; if[~(nul~v); iv:$[(v~`selfscan); opscanraw[p]; v]; scaninvreg::scaninvreg,,(p;iv)]
      v:e[`di]; if[~(nul~v); dyinvreg::dyinvreg,,(p;v)]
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
