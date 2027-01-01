/ primitive function pair globals referenced by compiled gk source
fplus::(fasn;add2)
fminus::(sneg;sub2)
ftimes::(sgnv;mul2)
fdivide::(div1;div2)
fceiling::(apceil;mx)
ffloor::(apfloor;mn)
fabs::(sabs;resv)
fbinom::(factv;chov)
fcircle::({[x] x*3.141592653589793};circ2v)
fand::(monoerr;lcmv)
for::(monoerr;gcdv)
fnand::(monoerr;nand2)
fnor::(monoerr;nor2)
fless::(monoerr;lt2)
fle::(monoerr;le)
fequal::(monoerr;eq2)
fge::(monoerr;ge)
fgreater::(monoerr;gt2)
fneq::(nubmask;neq)
fmatch::(depth;matcheq)
fnotmatch::(tally;{[x;y] 1-matcheq[x;y]})
frho::(shp0;rho2)
fcomma::(ravel;cat2)
fcomma1::(fasn;lam2)
frev::(revlast;rotlast2;revaxm;rotaxd)
frev1::(revfirst;rotfirst2;revaxm;rotaxd)
ftranspose::(trans;trans2;nyi2;nyi2)
ftake::(first1;take2m;nyi2;nyi2)
fdrop::(monoerr;drop2m;nyi2;nyi2)
fenclose::(box;part2)
fpick::(first1;pick2)
findex::(monoerr;index2)
fmember::(enlist1;member2)
ffind::(monoerr;find2)
finterval::(where1;interval2)
fiota::(iota1;iota2)
fgradeup::({[x] sIO+<x};gradeup2)
fgradedown::({[x] sIO+>x};gradedown2)
fformat::({[x] fmtval x};fmt2)
fexecute::(execstr;nyi2)
fdomino::(dom1;dom2)
fdecode::(monoerr;decode2)
fencode::(monoerr;encode2)
floga::({[x] log x};{[x;y] (log y)%log x})
froll::(roll1;roll2)
fpower::({[x] exp x};pow2)
finter::(monoerr;inter2)
funion::(uniq;union2)
fwithout::(without1;without2)
fleft::(hide1;{[x;y] x})
fright::(fasn;{[x;y] y})
fdisplay::(disp;monoerr)

/ flat registry rows: (name; kind; glyph; aliases; data...)
regr:((`plus;`fn;"+";();(`inv;1;`rid;0j;`rf;`rfplus;`rr;`rfrowplus;`sf;`sfplus;`si;(invscanplus;monoerr);`di;diadd;`role;`plus;`e;1));(`minus;`fn;"-";();(`inv;1;`rid;0j;`di;disub;`e;1));(`times;`fn;"×";();(`rid;1j;`rf;`rftimes;`rr;`rfrowtimes;`sf;`sftimes;`di;dimul;`role;`times;`e;1));(`divide;`fn;"÷";();(`inv;1;`rid;1j;`di;didiv;`e;1));(`ceiling;`fn;"⌈";();(`rid;0j;`rf;`rfmax;`rr;`rfrowmax;`sf;`sfmax;`e;1));(`floor;`fn;"⌊";();(`rid;0j;`rf;`rfmin;`rr;`rfrowmin;`sf;`sfmin;`e;1));(`abs;`fn;"|";(,"∣");());(`binom;`fn;"!";();());(`circle;`fn;"○";();());(`and;`fn;"∧";();(`rid;1j;`rf;`rflcm));(`or;`fn;"∨";();(`rid;0j;`rf;`rfgcd));(`nand;`fn;"⍲";();());(`nor;`fn;"⍱";();());(`less;`fn;"<";();(`e;1));(`le;`fn;"≤";();());(`equal;`fn;"=";();(`e;1));(`ge;`fn;"≥";();());(`greater;`fn;">";();(`e;1));(`neq;`fn;"≠";();(`si;`selfscan));(`match;`fn;"≡";();());(`notmatch;`fn;"≢";();());(`rho;`fn;"⍴";(,"ρ");());(`comma;`fn;",";();(`rid;emp));(`comma1;`fn;"⍪";();());(`rev;`fn;"⌽";();(`inv;1));(`rev1;`fn;"⊖";();(`inv;1));(`transpose;`fn;"⍉";();(`inv;1));(`take;`fn;"↑";();());(`drop;`fn;"↓";();());(`enclose;`fn;"⊂";();());(`pick;`fn;"⊃";();());(`index;`fn;"⌷";();());(`member;`fn;"∊";(,"ϵ");());(`find;`fn;"⍷";();());(`interval;`fn;"⍸";();());(`iota;`fn;"⍳";(,"ι");());(`gradeup;`fn;"⍋";();());(`gradedown;`fn;"⍒";();());(`format;`fn;"⍕";();());(`execute;`fn;"⍎";();());(`domino;`fn;"⌹";();());(`decode;`fn;"⊥";();());(`encode;`fn;"⊤";();());(`loga;`fn;"⍟";();());(`roll;`fn;"?";();());(`power;`fn;"⋆";(,"*");());(`inter;`fn;"∩";();());(`union;`fn;"∪";();());(`without;`fn;"∼";(,"~");());(`left;`fn;"⊣";();());(`right;`fn;"⊢";();(`inv;1));(`display;`fn;"⎕←";();());(`each;`op;"¨";();"opeach";`post;());(`slash;`op;"/";();"opred";`post;(`dy;"slashd";`bare;"fslash"));(`slash1;`op;"⌿";();"opred1";`post;(`dy;"slash1d";`bare;"fslash"));(`bslash;`op;"\\";();"opscan";`post;(`dy;"bslashd";`bare;"fbslash"));(`bslash1;`op;"⍀";();"opscan1";`post;(`dy;"bslash1d";`bare;"fbslash"));(`dot;`op;".";();"opinner";`arg;());(`jot;`op;"∘";();"";`jot;());(`rank;`op;"⍤";();"oprank";`arg;());(`powerop;`op;"⍣";();"oppow";`arg;());(`commute;`op;"⍨";();"opcomm";`post;());(`key;`op;"⌸";();"opkey";`post;());(`stencil;`op;"⌺";();"opstencil";`arg;());(`variant;`op;"⍠";();"opvariant";`arg;());(`over;`op;"⍥";();"opover";`arg;());(`at;`op;"@";();"opat";`arg;());(`alpha;`spec;"⍺";());(`omega;`spec;"⍵";());(`zilde;`spec;"⍬";());(`nabla;`spec;"∇";());(`quad;`spec;"⎕";());(`alphaop;`spec;"⍺⍺";());(`omegaop;`spec;"⍵⍵";());(`nablaop;`spec;"∇∇";());(`lp;`punct;"(";());(`rp;`punct;")";());(`lb;`punct;"[";());(`rb;`punct;"]";());(`lc;`punct;"{";());(`rc;`punct;"}";());(`semi;`punct;";";());(`colon;`punct;":";());(`assign;`punct;"←";());(`diamond;`punct;"⋄";(,"◊"));(`comment;`punct;"⍝";());(`arrow;`punct;"→";());(`highminus;`punct;"¯";()))

/ inline implementation globals: canonical name -> (monadic; dyadic)
inlr:((`plus;("fasn";"add2"));(`minus;("sneg";"sub2"));(`times;("sgnv";"mul2"));(`divide;("div1";"div2"));(`ceiling;("apceil";"mx"));(`floor;("apfloor";"mn"));(`abs;("sabs";"resv"));(`rho;("shp0";"rho2"));(`comma;("ravel";"cat2"));(`iota;("iota1";"iota2"));(`less;("";"lt2"));(`le;("";"le"));(`equal;("";"eq2"));(`ge;("";"ge"));(`greater;("";"gt2"));(`neq;("";"neq"));(`nand;("";"nand2"));(`nor;("";"nor2"));(`and;("";"lcmv"));(`or;("";"gcdv"));(`decode;("";"decode2"));(`encode;("";"encode2"));(`match;("depth";"matcheq"));(`notmatch;("tally";""));(`interval;("where1";"interval2"));(`find;("";"find2"));(`without;("without1";"without2"));(`union;("uniq";"union2"));(`member;("enlist1";"member2"));(`inter;("";"inter2"));(`take;("first1";"take2m"));(`drop;("";"drop2m"));(`rev;("revlast";"rotlast2"));(`rev1;("revfirst";"rotfirst2"));(`transpose;("trans";"trans2"));(`enclose;("box";"part2"));(`pick;("first1";"pick2"));(`index;("";"index2"));(`power;("";"pow2"));(`circle;("";"circ2v"));(`binom;("factv";"chov"));(`roll;("roll1";"roll2"));(`domino;("dom1";"dom2")))

/ ---- derive tables and globals from regr / inlr ----
regbuild:{[]if[1;
  gdt::.();
  dfnglyph::.();
  invreg::();
  redidreg::();
  scaninvreg::();
  dyinvreg::();
  rolereg::.();
  inl::.();
  inlm::.();
  inld::.();
  opreg::.();
  opdy::.();
  opbare::.();
  oplead::.();
  elem::.();
  nr:#regr;
  dn:(nr#`a);
  dg:kv(nr#0);
  gcp:();
  gkk:();
  gnn:();
  maxcp:-1;
  lrf:();
  lrr:();
  lsf:();
  lev:();
  i:0;
  while[i<nr;
    r:regr@i;
    nm:r@0;
    k:r@1;
    g:r@2;
    aa:r@3;
    dn[i]:nm;
    dg[i]:g;
    gls:,(g);
    if[~((#aa)=0); j:0; while[j<#aa; gls:gls,,aa@j; j+:1]];
    j:0;
    while[j<#gls;
      gs:gls@j;
      bs:tovec ic gs;
      if[(#bs)>0;
        dd:ud[bs;0];
        if[(#bs)=(dd@1);
          cp:dd@0;
          gcp:gcp,,cp;
          gkk:gkk,,k;
          gnn:gnn,,nm;
          if[cp>maxcp; maxcp:cp];
        ];
      ];
      j+:1;
    ];
    if[k=`fn;
      props:r@4;
      pidx:0;
      while[pidx<#props;
        pk:props@pidx;
        v:props@(pidx+1);
        if[(pk=`inv)|(pk=`rid)|(pk=`si)|(pk=`di); pr:@[.;("f",$nm);:]; if[(pr@0)=1; '"REGISTRY ERROR"']; p:pr@1];
        if[pk=`inv; invadd[p;p]];
        if[pk=`rid; redidreg::redidreg,,(p;v)];
        if[pk=`rf; lrf:lrf,,("if[f~f",($nm),";:",($v),"];")];
        if[pk=`rr; lrr:lrr,,("if[f~f",($nm),";:",($v),"];")];
        if[pk=`sf; lsf:lsf,,("if[f~f",($nm),";:",($v),"];")];
        if[pk=`si; iv:$[(v~`selfscan); opscanraw[p]; v]; scaninvreg::scaninvreg,,(p;iv)];
        if[pk=`di; dyinvreg::dyinvreg,,(p;v)];
        if[pk=`e; lev:lev,,("if[f~f",($nm),";:1];"); elem[nm]:1];
        if[pk=`role; rolereg[v]:p];
        pidx:pidx+2;
      ];
    ];
    if[k=`op;
      opreg[nm]:.((`c;r@4);(`m;r@5));
      props:r@6;
      pidx:0;
      while[pidx<#props;
        pk:props@pidx;
        v:props@(pidx+1);
        if[pk=`dy; opdy[nm]:v; oplead[nm]:1];
        if[pk=`bare; opbare[nm]:v];
        pidx:pidx+2;
      ];
    ];
    i+:1;
  ];
  dfnglyph::.+(dn;dg);
  gdt::((maxcp+1)#nul);
  i:0;
  while[i<#gcp;
    cp:gcp@i;
    if[~(nul~gdt[cp]); '"REGISTRY ERROR"];
    gdt[cp]:(gkk@i;gnn@i);
    i+:1;
  ];
  lsrc:(".k.gkapl.redfastget::{ [f] ",(,/lrf),"nul}\n.k.gkapl.redrowget::{ [f] ",(,/lrr),"nul}\n.k.gkapl.scanfget::{ [f] ",(,/lsf),"nul}\n.k.gkapl.evecget::{ [f] ",(,/lev),"nul}");
  . lsrc;
  ni:#inlr;
  inlk:(ni#`a);
  inlv:kv(ni#0);
  imk:(ni#`a);
  imv:kv(ni#0);
  idk:(ni#`a);
  idv:kv(ni#0);
  i:0;
  while[i<ni;
    row:inlr@i;
    nm:row@0;
    mc:row@1;
    key:`$("f",$nm);
    inlk[i]:nm;
    inlv[i]:mc;
    imk[i]:key;
    imv[i]:mc@0;
    idk[i]:key;
    idv[i]:mc@1;
    i+:1;
  ];
  inl::.+(inlk;inlv);
  inlm::.+(imk;imv);
  inld::.+(idk;idv);
  :(nul);
]}
regbuild[];
