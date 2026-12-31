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
/   e    1 marks an elementwise primitive for fast each (optional)
/   role fast-path role: `plus / `times for native inner product (optional)
/ Operator entries (`op) add:
/   c    constructor function name (global emitted by the compiler)
/   m    mode: `post (c[base]), `arg (c[base;operand]), `jot (special)
/   dy   value-left dyadic handler name, e.g. "slashd" (optional)
/   bare bare-operator pair name, e.g. "fslash" (optional)
/ regbuild derives gd (glyph table), dfnglyph, f<name> globals, reduce/scan
/ tables, inverse entries and operator dispatch from reg.

mkd:{[ps]if[1; d:.(); i:0; while[i<#ps; kk:ps@i; vv:ps@(i+1); d[kk]:vv; i+:2]; :(d)]}
reg:.()
defreg:{[nm;k;g;a;x]if[1; x[`k]:k; x[`g]:g; x[`a]:a; reg[nm]:x; :(nul)]}
deffn:{[nm;g;a;p;s]if[1; x:mkd s; x[`p]:p; :(defreg[nm;`fn;g;a;x])]}
defp:{[nm;g;p] deffn[nm;g;();p;()]}
defa:{[nm;g;a;p] deffn[nm;g;a;p;()]}
defi:{[nm;g;p] deffn[nm;g;();p;(`inv;1)]}
defop:{[nm;g;a;c;m;s]if[1; x:mkd s; x[`c]:c; x[`m]:m; :(defreg[nm;`op;g;a;x])]}
defsym:{[nm;k;g;a] defreg[nm;k;g;a;.()]}

/ ---- primitive functions ----
deffn[`plus;"+";();(fasn;add2);(`inv;1;`rid;0j;`rf;`rfplus;`rr;`rfrowplus;`sf;`sfplus;`si;(invscanplus;monoerr);`di;diadd;`role;`plus;`e;1)]
deffn[`minus;"-";();(sneg;sub2);(`inv;1;`rid;0j;`di;disub;`e;1)]
deffn[`times;"×";();(sgnv;mul2);(`rid;1j;`rf;`rftimes;`rr;`rfrowtimes;`sf;`sftimes;`di;dimul;`role;`times;`e;1)]
deffn[`divide;"÷";();(div1;div2);(`inv;1;`rid;1j;`di;didiv;`e;1)]
deffn[`ceiling;"⌈";();(apceil;mx);(`rid;0j;`rf;`rfmax;`rr;`rfrowmax;`sf;`sfmax;`e;1)]
deffn[`floor;"⌊";();(apfloor;mn);(`rid;0j;`rf;`rfmin;`rr;`rfrowmin;`sf;`sfmin;`e;1)]
defa[`abs;"|";(,"∣");(sabs;resv)]
defp[`binom;"!";(factv;chov)]
defp[`circle;"○";({[x] x*3.141592653589793};circ2v)]
deffn[`and;"∧";();(monoerr;lcmv);(`rid;1j;`rf;`rflcm)]
deffn[`or;"∨";();(monoerr;gcdv);(`rid;0j;`rf;`rfgcd)]
defp[`nand;"⍲";(monoerr;nand2)]
defp[`nor;"⍱";(monoerr;nor2)]
deffn[`less;"<";();(monoerr;lt2);(`e;1)]
defp[`le;"≤";(monoerr;le)]
deffn[`equal;"=";();(monoerr;eq2);(`e;1)]
defp[`ge;"≥";(monoerr;ge)]
deffn[`greater;">";();(monoerr;gt2);(`e;1)]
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
defp[`enclose;"⊂";(box;part2)]
defp[`pick;"⊃";(first1;pick2)]
defp[`index;"⌷";(monoerr;index2)]
defa[`member;"∊";(,"ϵ");(enlist1;member2)]
defp[`find;"⍷";(monoerr;find2)]
defp[`interval;"⍸";(where1;interval2)]
defa[`iota;"⍳";(,"ι");(iota1;iota2)]
defp[`gradeup;"⍋";({[x] sIO+<x};gradeup2)]
defp[`gradedown;"⍒";({[x] sIO+>x};gradedown2)]
defp[`format;"⍕";({[x] fmtval x};fmt2)]
defp[`execute;"⍎";(execstr;nyi2)]
defp[`domino;"⌹";(dom1;dom2)]
defp[`decode;"⊥";(monoerr;decode2)]
defp[`encode;"⊤";(monoerr;encode2)]
defp[`loga;"⍟";({[x] log x};{[x;y] (log y)%log x})]
defp[`roll;"?";(roll1;roll2)]
defa[`power;"⋆";(,"*");({[x] exp x};pow2)]
defp[`inter;"∩";(monoerr;inter2)]
defp[`union;"∪";(uniq;union2)]
defa[`without;"∼";(,"~");(without1;without2)]
deffn[`left;"⊣";();(hide1;{[x;y] x});()]
defi[`right;"⊢";(fasn;{[x;y] y})]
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
defop[`over;"⍥";();"opover";`arg;()]
defop[`at;"@";();"opat";`arg;()]

/ ---- inline implementation globals: canonical name -> (monadic; dyadic) ----
inl:.()
inl[`plus]:("fasn";"add2")
inl[`minus]:("sneg";"sub2")
inl[`times]:("sgnv";"mul2")
inl[`divide]:("div1";"div2")
inl[`ceiling]:("apceil";"mx")
inl[`floor]:("apfloor";"mn")
inl[`abs]:("sabs";"resv")
inl[`rho]:("shp0";"rho2")
inl[`comma]:("ravel";"cat2")
inl[`iota]:("iota1";"iota2")
inl[`less]:("";"lt2")
inl[`le]:("";"le")
inl[`equal]:("";"eq2")
inl[`ge]:("";"ge")
inl[`greater]:("";"gt2")
inl[`neq]:("";"neq")
inl[`nand]:("";"nand2")
inl[`nor]:("";"nor2")
inl[`and]:("";"lcmv")
inl[`or]:("";"gcdv")
inl[`decode]:("";"decode2")
inl[`encode]:("";"encode2")
inl[`match]:("depth";"matcheq")
inl[`notmatch]:("tally";"")
inl[`interval]:("where1";"interval2")
inl[`find]:("";"find2")
inl[`without]:("without1";"without2")
inl[`union]:("uniq";"union2")
inl[`member]:("enlist1";"member2")
inl[`inter]:("";"inter2")
inl[`take]:("first1";"take2m")
inl[`drop]:("";"drop2m")
inl[`rev]:("revlast";"rotlast2")
inl[`rev1]:("revfirst";"rotfirst2")
inl[`transpose]:("trans";"trans2")
inl[`enclose]:("box";"part2")
inl[`pick]:("first1";"pick2")
inl[`index]:("";"index2")
inl[`power]:("";"pow2")
inl[`circle]:("";"circ2v")
inl[`binom]:("factv";"chov")
inl[`roll]:("roll1";"roll2")
inl[`domino]:("dom1";"dom2")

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
regbuild:{[]if[1;
  gd::.();
  dfnglyph::.();
  freg::.();
  invreg::();
  redidreg::();
  scaninvreg::();
  dyinvreg::();
  rolereg::.();
  inlm::.();
  inld::.();
  opreg::.();
  opdy::.();
  opbare::.();
  oplead::.();
  lrf:"";
  lrr:"";
  lsf:"";
  lev:"";
  ks:!reg;
  i:0;
  while[i<#ks;
    nm:ks@i; e:reg[nm]; k:e[`k]; g:e[`g]
    dfnglyph[nm]:g
    gls:,(g)
    aa:e[`a]
    if[~(nul~aa); j:0; while[j<#aa; gls:gls,,aa@j; j+:1]]
    j:0
    while[j<#gls;
      gs:gls@j; bs:tovec ic gs
      if[(#bs)>0; dd:ud[bs;0]; if[(#bs)=(dd@1); gk:`$("p",$dd@0); if[~(nul~gd[gk]); '"REGISTRY ERROR"]; gd[gk]:(k;nm)]]
      j+:1]
    if[k=`fn;
      p:e[`p]
      if[~(isfn[p]); '"REGISTRY ERROR"]
      freg[nm]:p
      @[`.k.gkapl;`$("f",$nm);:;p]
    ]
    i+:1];
  i:0;
  while[i<#ks;
    nm:ks@i; e:reg[nm]; k:e[`k]
    if[k=`fn;
      p:e[`p]
      v:e[`inv]; if[~(nul~v); invadd[p;p]]
      v:e[`rid]; if[~(nul~v); redidreg::redidreg,,(p;v)]
      v:e[`rf]; if[~(nul~v); lrf:lrf,("if[f~f",($nm),";:",($v),"];")]
      v:e[`rr]; if[~(nul~v); lrr:lrr,("if[f~f",($nm),";:",($v),"];")]
      v:e[`sf]; if[~(nul~v); lsf:lsf,("if[f~f",($nm),";:",($v),"];")]
      v:e[`si]; if[~(nul~v); iv:$[(v~`selfscan); opscanraw[p]; v]; scaninvreg::scaninvreg,,(p;iv)]
      v:e[`di]; if[~(nul~v); dyinvreg::dyinvreg,,(p;v)]
      v:e[`e]; if[~(nul~v); lev:lev,("if[f~f",($nm),";:1];")]
      v:e[`role]; if[~(nul~v); rolereg[v]:p]
    ]
    if[k=`op;
      if[(nul~(e[`c]))|(nul~(e[`m])); '"REGISTRY ERROR"]
      opreg[nm]:e
      v:e[`dy]; if[~(nul~v); opdy[nm]:v; oplead[nm]:1]
      v:e[`bare]; if[~(nul~v); opbare[nm]:v]
    ]
    i+:1];
  lsrc:".k.gkapl.redfastget::{ [f] ",lrf,"nul}\n.k.gkapl.redrowget::{ [f] ",lrr,"nul}\n.k.gkapl.scanfget::{ [f] ",lsf,"nul}\n.k.gkapl.evecget::{ [f] ",lev,"nul}";
  . lsrc;
  ks:!inl; i:0;
  while[i<#ks;
    nm:ks@i; mc:inl[nm]; key:`$("f",$nm)
    if[((#(mc@0))>0); inlm[key]:mc@0]
    if[((#(mc@1))>0); inld[key]:mc@1]
    i+:1];
  :(nul)]}
regbuild[]
