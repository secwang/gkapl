/ SQL example engine for gkapl: complete standalone DB/SQL demonstration.
/ Loaded into the gkapl namespace by load.k as source infrastructure.

/ SQL example tables + parser/executor (loaded into the gkapl namespace).
/ Tables are gk dicts (column name -> column vector).

/ ---- tokenizer ----
sqt::,nul
sqp::0
sqop::{[b] if[b=43;:`add]; if[b=45;:`sub]; if[b=42;:`mul]; if[b=47;:`div]; if[b=61;:`eq]; if[b=60;:`lt]; if[b=62;:`gt]; if[b=40;:`lp]; if[b=41;:`rp]; if[b=44;:`comma]; if[b=46;:`dot]; if[b=59;:`semi]; `other}
sqtok::{[s] bs:0j+ic cvec s; n:#bs; ts:,nul; i:0; while[i<n; b:bs@i; if[(b=32)|(b=9)|(b=10)|(b=13); i+:1]; if[~((b=32)|(b=9)|(b=10)|(b=13)); dn:0; if[b=39; j:i+1; o:""; go:1; while[go; if[~(j<n); go:0]; if[go; c:bs@j; if[c=39; q2:0; if[(j+1)<n; if[(bs@(j+1))=39; q2:1]]; if[q2=1; o:o,bmap[39]; j+:2]; if[q2=0; go:0; j+:1]]; if[~(c=39); o:o,bmap[c]; j+:1]]]; ts:ts,,o; i:j; dn:1]; if[(dn=0)&((b>47)&(b<58)); j:i; go:1; isf:0; while[go; if[j<n; c:bs@j; if[(c>47)&(c<58); j+:1]; if[c=46; isf:1; j+:1]; if[((c<48)|(c>57))&(~(c=46)); go:0]]; if[~(j<n); go:0]]; o:bmap[bs@(i+!(j-i))]; v:$[isf=1; 0.0$o; 0j$o]; ts:ts,,v; i:j; dn:1]; if[(dn=0)&(((b>64)&(b<91))|((b>96)&(b<123))|(b=95)); j:i; go:1; while[go; if[j<n; c:bs@j; if[((c>64)&(c<91))|((c>96)&(c<123))|((c>47)&(c<58))|(c=95); j+:1]; if[~(((c>64)&(c<91))|((c>96)&(c<123))|((c>47)&(c<58))|(c=95)); go:0]]; if[~(j<n); go:0]]; o:bmap[bs@(i+!(j-i))]; o:qlc o; ts:ts,,`$o; i:j; dn:1]; if[dn=0; c2:$[((i+1)<n); bs@(i+1); -1]; if[(b=60)&(c2=61); ts:ts,,`le; i+:2; dn:1]; if[(b=62)&(c2=61); ts:ts,,`ge; i+:2; dn:1]; if[(b=60)&(c2=62); ts:ts,,`ne; i+:2; dn:1]; if[dn=0; ts:ts,,sqop[b]; i+:1; dn:1]]]]; 1_ts}

sqhexd::"0123456789abcdef"
sqencnm::{[x] t:4:x; s:$[((t=4)|(t=(-4))); $x; $[((t=3)|(t=(-3))); cvec x; x]]; s:qlc s; bs:0j+ic cvec s; n:#bs; o:""; i:0; while[i<n; b:bs@i; ok:(((b>96)&(b<123))|((b>47)&(b<58))); if[i=0; ok:((b>96)&(b<123))]; if[ok; o:o,bmap[b]]; if[~ok; o:o,"X",(sqhexd@(b div 16)),(sqhexd@(b-16*(b div 16)))]; i+:1]; `$o}
sqhexv::{[b] $[((b>47)&(b<58)); b-48; b-87]}
sqdecnm::{[k] s:$[((4:k)=4)|((4:k)=(-4)); $k; k]; bs:0j+ic cvec s; n:#bs; o:""; i:0; while[i<n; b:bs@i; if[b=88; if[(i+2)<n; h:0j+sqhexv[bs@(i+1)]; l:0j+sqhexv[bs@(i+2)]; o:o,bmap[0j+((16*h)+l)]; i+:2]; if[~((i+2)<n); o:o,"X"]]; if[~(b=88); o:o,bmap[b]]; i+:1]; o}
sqdecsym::{[k] `$sqdecnm[k]}

/ ---- SQL recursive-descent parser (AST) ----
sqpeek::{[] $[(sqp<#sqt); sqt@sqp; nul]}
sqnext::{[] t:sqt@sqp; sqp::sqp+1; t}
sqkw::{[w] t:sqpeek[]; $[((4:t)=4); $[(t~w);1;0]; 0]}
sqeat::{[w] $[sqkw[w]; sqnext[]; '"SQL SYNTAX ERROR"]}
sqinlist::{[x;xs] r:0; i:0; while[i<#xs; if[x~xs@i; r:1]; i+:1]; r}
sqisaliastok::{[t] r:0; if[(4:t)=4; if[~sqinlist[t;`as`where`group`having`order`limit`comma`rp`semi`join`inner`left`right`outer`on`asc`desc]; r:1]]; r}
sqskipparen::{[] sqeat[`lp]; d:1; while[d>0; t:sqpeek[]; if[t~`lp; d+:1]; if[t~`rp; d-:1]; sqnext[]]; nul}
sqskipcons::{[] d:0; tg:1; while[tg; t:sqpeek[]; if[(4:t)=6; tg:0]; if[tg=1; if[t~`comma; if[d=0; tg:0]]]; if[tg=1; if[t~`rp; if[d=0; tg:0]]]; if[tg=1; if[t~`lp; d+:1]; if[t~`rp; d-:1]; sqnext[]]]; nul}
sqparseexpr::{sqor[]}
sqor::{[] l:sqand[]; while[sqkw[`or]; sqnext[]; r:sqand[]; l:(`op;`or;l;r)]; l}
sqand::{[] l:sqcmp[]; while[sqkw[`and]; sqnext[]; r:sqcmp[]; l:(`op;`and;l;r)]; l}
sqcmp::{[] l:sqadd[]; tg:1; while[tg; tg:0; ng:0; if[sqkw[`not]; nt:$[((sqp+1)<#sqt); sqt@(sqp+1); nul]; if[(nt~`like)|(nt~`in)|(nt~`between); sqnext[]; ng:1]]; if[sqkw[`between]; sqnext[]; lo:sqadd[]; sqeat[`and]; hi:sqadd[]; e0:(`op;`and;(`op;`ge;l;lo);(`op;`le;l;hi)); if[ng=1; e0:(`un;`not;e0)]; l:e0; tg:1]; if[(tg=0)&sqkw[`in]; sqnext[]; sqeat[`lp]; xs:sqarglist[]; sqeat[`rp]; e0:(`in;l;xs); if[ng=1; e0:(`un;`not;e0)]; l:e0; tg:1]; if[(tg=0)&sqkw[`like]; sqnext[]; rr:sqadd[]; e0:(`like;l;rr); if[ng=1; e0:(`un;`not;e0)]; l:e0; tg:1]; if[tg=0; t:sqpeek[]; if[sqinlist[t;`eq`lt`gt`le`ge`ne]; sqnext[]; rr:sqadd[]; l:(`op;t;l;rr); tg:1]]]; l}
sqadd::{[] l:sqmul[]; tg:1; while[tg; tg:0; if[sqkw[`add]; sqnext[]; l:(`op;`add;l;sqmul[]); tg:1]; if[sqkw[`sub]; sqnext[]; l:(`op;`sub;l;sqmul[]); tg:1]]; l}
sqmul::{[] l:squnary[]; tg:1; while[tg; tg:0; if[sqkw[`mul]; sqnext[]; l:(`op;`mul;l;squnary[]); tg:1]; if[sqkw[`div]; sqnext[]; l:(`op;`div;l;squnary[]); tg:1]]; l}
squnary::{[] if[sqkw[`sub]; sqnext[]; :(`un;`neg;squnary[])]; if[sqkw[`add]; sqnext[]; :squnary[]]; if[sqkw[`not]; sqnext[]; :(`un;`not;squnary[])]; sqprimary[]}
sqarglist::{[] xs:kv 0#0; if[sqkw[`rp]; :xs]; tg:1; while[tg; xs:xs,,sqparseexpr[]; had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; xs}
sqprimary::{[] t:sqpeek[]; if[(4:t)=6; '"SQL SYNTAX ERROR"]; if[((4:t)=8)|((4:t)=1)|((4:t)=2)|((4:t)=9); sqnext[]; :(`lit;t)]; if[((4:t)=(-3)); sqnext[]; :(`lit;`$t)]; if[sqkw[`lp]; sqnext[]; x:sqparseexpr[]; sqeat[`rp]; :x]; if[sqkw[`mul]; sqnext[]; :`star]; if[((4:t)=4); nm:sqencnm[sqnext[]]; if[sqkw[`lp]; sqnext[]; xs:sqarglist[]; sqeat[`rp]; :(`fn;nm;xs)]; if[sqkw[`dot]; sqnext[]; cc:sqencnm[sqnext[]]; :(`col;nm;cc)]; :(`col;nm)]; '"SQL SYNTAX ERROR"}
sqparseitems::{[] its:kv 0#0; tg:1; while[tg; ast:sqparseexpr[]; al:nul; if[sqkw[`as]; sqnext[]; al:sqencnm[sqnext[]]]; its:its,,(ast;al); had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; its}
sqparseexprlist::{[] xs:kv 0#0; tg:1; while[tg; xs:xs,,sqparseexpr[]; had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; xs}
sqparseorder::{[] ods:kv 0#0; tg:1; while[tg; ast:sqparseexpr[]; dir:0; if[sqkw[`desc]; sqnext[]; dir:1]; if[(dir=0)&sqkw[`asc]; sqnext[]]; ods:ods,,(ast;dir); had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; ods}
sqparseoneref::{[] tn:sqencnm[sqnext[]]; al:tn; if[sqkw[`as]; sqnext[]; al:sqencnm[sqnext[]]]; if[(sqkw[`as]=0)&sqisaliastok[sqpeek[]]; al:sqencnm[sqnext[]]]; (tn;al)}
sqparserefs::{[] rs:kv 0#0; tg:1; while[tg; p:sqparseoneref[]; rs:rs,,p; had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; rs}

/ ---- table storage and context ----
sqltabs::.()
sqlctx::.()
sqctxu::.()
sqn::0
sqlmake::{[ks;vls] .+(ks;vls)}
sqlput::{[d;k;v] d[k]:v; d}
sqlset::{[nm;t] sqltabs::.[sqltabs;(),nm;:;t]; t}
sqlhas::{[nm] sqinlist[nm;!sqltabs]}
sqlget::{[nm] if[~(sqinlist[nm;!sqltabs]); '"SQL NO SUCH TABLE"]; sqltabs[nm]}
sqldel::{[nm] ks:!sqltabs; vls:sqltabs[]; nk:0#`a; nv:kv 0#0; i:0; while[i<#ks; if[~((ks@i)~nm); nk:nk,,ks@i; nv:nv,,vls@i]; i+:1]; sqltabs::sqlmake[nk;nv]}
sqlnames::{[] ks:!sqltabs; o:0#`a; i:0; while[i<#ks; o:o,sqdecsym[ks@i]; i+:1]; o}
sqisat::{[x] ((4:x)>0)}
sqfind::{[v;x] r:v?x; $[(r<#v); r; -1]}
sqdefval::{[col] t:4:col; $[(t=(-8)); 0j; $[(t=(-2)); 0.0; $[(t=(-4)); `$""; 0j]]]}
sqtoi::{[v] t:4:v; $[(t=8)|(t=(-8)); v; $[(t=1)|(t=(-1)); 0j+v; $[(t=2)|(t=(-2)); 0j+_v; $[(t=3)|(t=(-3)); 0j$v; $[(t=4)|(t=(-4)); 0j$$v; v]]]]]}
sqtof::{[v] t:4:v; $[(t=2)|(t=(-2)); v; $[(t=1)|(t=(-1))|(t=8)|(t=(-8)); 0.0+v; $[(t=3)|(t=(-3)); 0.0$v; $[(t=4)|(t=(-4)); 0.0$$v; v]]]]}
sqtos::{[v] t:4:v; $[(t=4)|(t=(-4)); v; $[(t=3)|(t=(-3)); `$v; `$$v]]}
sqcast::{[v;proto] t:4:proto; $[(t=(-8)); sqtoi[v]; $[(t=(-2)); sqtof[v]; $[(t=(-4)); sqtos[v]; v]]]}
sqstr::{[x] t:4:x; $[(t=4)|(t=(-4)); $x; x]}
sqlikem::{[s;p] bs:ic cvec s; bp:ic cvec p; ns:#bs; np:#bp; si:0; pi:0; st:-1; mt:0; go:1;
 while[go;
  if[si<ns;
    cok:0;
    if[pi<np;
      if[(bp@pi)=95; si+:1; pi+:1; cok:1];
      c2:0;
      if[(cok=0)&(pi<np); if[(bp@pi)=37; st:pi; mt:si; pi+:1; cok:1]];
      c3:0;
      if[(cok=0)&(pi<np); if[(bp@pi)=(bs@si); si+:1; pi+:1; cok:1]];
    ];
    if[cok=0; if[st<0; :0]; pi:st+1; mt+:1; si:mt];
  ];
  if[~(si<ns); go:0];
 ];
 go:1;
 while[go;
  if[pi<np;
    if[(bp@pi)=37; pi+:1];
  ];
  if[~(pi<np); go:0];
  if[pi<np;
    if[~((bp@pi)=37); go:0];
  ];
 ];
 $[pi=np;1;0]}
sqlike::{[lv;rv] p:sqstr[rv]; if[sqisat[lv]; :sqlikem[sqstr[lv];p]]; s:sqstr[lv]; o:0#0; i:0; while[i<#s; o:o,sqlikem[s@i;p]; i+:1]; o}
sqrepeach::{[x;m] o:0#x; i:0; while[i<#x; j:0; while[j<m; o:o,(x@i); j+:1]; i+:1]; o}
sqrepvec::{[x;m] o:0#x; i:0; while[i<m; o:o,x; i+:1]; o}
sqcolexp::{[x;bef;aft] y:sqrepeach[x;aft]; $[(bef=1); y; sqrepvec[y;bef]]}
sqfromctx::{[refs] nt:#refs; tbs:kv 0#0; ns:0#0j; als:kv 0#0; i:0; while[i<nt; p:refs@i; tn:p@0; al:p@1; t:sqlget[tn]; vls:t[]; n:#(vls@0); tbs:tbs,,t; ns:ns,,n; als:als,,al; i+:1]; sqn::1; i:0; while[i<nt; sqn::sqn*ns@i; i+:1]; ctx:.(); uc:.(); i:0; while[i<nt; p:refs@i; tn:p@0; al:p@1; t:tbs@i; bef:1; j:0; while[j<i; bef:bef*ns@j; j+:1]; aft:1; j:i+1; while[j<nt; aft:aft*ns@j; j+:1]; ks:!t; vls:t[]; m:#ks; k:0; et:.(); while[k<m; cn:ks@k; ec:sqcolexp[vls@k;bef;aft]; et:sqlput[et;cn;ec]; if[~(sqinlist[cn;!uc]); uc:sqlput[uc;cn;ec]]; k+:1]; ctx:sqlput[ctx;al;et]; if[~(al~tn); ctx:sqlput[ctx;tn;et]]; i+:1]; sqlctx::ctx; sqctxu::uc}

sqjoinctx::{[refs;jts;ons] nt:#refs; p:refs@0; tn:p@0; al:p@1; t:sqlget[tn]; cur:.(); cur:sqlput[cur;al;t]; als:kv 0#0; als:als,,al; atns:kv 0#0; atns:atns,,tn; n:#((t[])@0); i:1;
 while[i<nt;
  p:refs@i; ntn:p@0; nal:p@1; tb:sqlget[ntn]; m:#((tb[])@0); jt:jts@i; on:ons@i;
  cand:.(); uc:.(); j:0;
  while[j<#als; aa:als@j; dt:cur[aa]; ks:!dt; vls:dt[]; et:.(); k:0;
   while[k<#ks; cn:ks@k; ec:sqrepeach[vls@k;m]; et:sqlput[et;cn;ec]; if[~sqinlist[cn;!uc]; uc:sqlput[uc;cn;ec]]; k+:1];
   cand:sqlput[cand;aa;et]; if[~(aa~(atns@j)); cand:sqlput[cand;atns@j;et]];
   j+:1];
  ks:!tb; vls:tb[]; et:.(); k:0;
  while[k<#ks; cn:ks@k; ec:sqrepvec[vls@k;n]; et:sqlput[et;cn;ec]; if[~sqinlist[cn;!uc]; uc:sqlput[uc;cn;ec]]; k+:1];
  cand:sqlput[cand;nal;et]; if[~(nal~ntn); cand:sqlput[cand;ntn;et]];
  sqlctx::cand; sqctxu::uc;
  candrows:!n*m; mask:(n*m)#1;
  if[~((4:on)=6); mk:sqeval[on;candrows]; mask:sqasvec[mk;n*m]];
  li:0#0j; rj:0#0j; rmatch:m#0; a:0;
  while[a<n; any:0; b:0;
   while[b<m; kk:(a*m)+b; if[((mask@kk)=1); li:li,(0j+a); rj:rj,(0j+b); any:1; rmatch[b]:1]; b+:1];
   if[(jt~`left)&(any=0); li:li,(0j+a); rj:rj,(0j+m)]; a+:1];
  if[jt~`right; b:0; while[b<m; if[(rmatch@b)=0; li:li,(0j+n); rj:rj,(0j+b)]; b+:1]];
  ncur:.(); j:0;
  while[j<#als; aa:als@j; dt:cur[aa]; ks:!dt; vls:dt[]; et:.(); k:0;
   while[k<#ks; cn:ks@k; c:vls@k; c2:c,sqdefval[c]; et:sqlput[et;cn;c2@li]; k+:1];
   ncur:sqlput[ncur;aa;et]; j+:1];
  et:.(); ks:!tb; vls:tb[]; k:0;
  while[k<#ks; cn:ks@k; c:vls@k; c2:c,sqdefval[c]; et:sqlput[et;cn;c2@rj]; k+:1];
  ncur:sqlput[ncur;nal;et]; cur:ncur; als:als,,nal; atns:atns,,ntn; n:#li; i+:1];
 fctx:.(); uc:.(); j:0;
 while[j<#refs; p:refs@j; tn:p@0; al:p@1; et:cur[al];
  fctx:sqlput[fctx;al;et]; if[~(al~tn); fctx:sqlput[fctx;tn;et]];
  ks:!et; k:0; while[k<#ks; cn:ks@k; if[~sqinlist[cn;!uc]; uc:sqlput[uc;cn;et[cn]]]; k+:1];
  j+:1];
 sqlctx::fctx; sqctxu::uc; sqn::n}

/ ---- expression evaluation ----
sqbin::{[op;l;r] if[op~`add;:l+r]; if[op~`sub;:l-r]; if[op~`mul;:l*r]; if[op~`div;:l%r]; if[op~`eq;:l=r]; if[op~`lt;:l<r]; if[op~`gt;:l>r]; if[op~`le;:~(l>r)]; if[op~`ge;:~(l<r)]; if[op~`ne;:~(l=r)]; if[op~`and;:l&r]; if[op~`or;:l|r]; '"SQL OP ERROR"}
sqinvec::{[lv;cd] if[sqisat[lv]; :sqinlist[lv;cd]]; r:0#0; i:0; while[i<#lv; r:r,sqinlist[lv@i;cd]; i+:1]; r}
sqfn::{[ast;rows] nm:ast@1; xs:ast@2; if[nm~`count; :#rows]; a0:xs@0; v:sqeval[a0;rows]; if[nm~`sum;:+/v]; if[nm~`min;:&/v]; if[nm~`max;:|/v]; if[nm~`avg;:(+/v)%#v]; '"SQL FN ERROR"}
sqhasagg::{[a] if[a~`star;:0]; tg:a@0; if[tg~`lit;:0]; if[tg~`col;:0]; if[tg~`un;:sqhasagg[a@2]]; if[tg~`op;:sqhasagg[a@2]|sqhasagg[a@3]]; if[tg~`like;:sqhasagg[a@1]|sqhasagg[a@2]]; if[tg~`fn; if[sqinlist[a@1;`sum`min`max`avg`count];:1]; xs:a@2; i:0; r:0; while[i<#xs; r:r|sqhasagg[xs@i]; i+:1]; :r]; if[tg~`in; r:sqhasagg[a@1]; xs:a@2; i:0; while[i<#xs; r:r|sqhasagg[xs@i]; i+:1]; :r]; 0}
sqeval::{[ast;rows] if[ast~`star;:`star]; if[((4:ast)~4); :ast]; tg:ast@0; if[tg~`lit;:ast@1]; if[tg~`col; if[(#ast)=2; nm:ast@1; if[~(sqinlist[nm;!sqctxu]); '"SQL UNKNOWN COLUMN"]; :sqctxu[nm]@rows]; al:ast@1; cn:ast@2; if[~(sqinlist[al;!sqlctx]); '"SQL UNKNOWN COLUMN"]; et:sqlctx[al]; if[~(sqinlist[cn;!et]); '"SQL UNKNOWN COLUMN"]; :et[cn]@rows]; if[tg~`op; :sqbin[ast@1;sqeval[ast@2;rows];sqeval[ast@3;rows]]]; if[tg~`un; if[(ast@1)~`neg; :-sqeval[ast@2;rows]]; :~sqeval[ast@2;rows]]; if[tg~`fn; :sqfn[ast;rows]]; if[tg~`in; lv:sqeval[ast@1;rows]; xs:ast@2; cd:kv 0#0; i:0; while[i<#xs; cd:cd,,sqeval[xs@i;rows]; i+:1]; :sqinvec[lv;cd]]; if[tg~`like; :sqlike[sqeval[ast@1;rows];sqeval[ast@2;rows]]]; '"SQL EVAL ERROR"}

/ ---- selection / aggregation helpers ----
sqasvec::{[v;n] $[sqisat[v]; $[(n=0); 0#v; n#v]; v]}
sqfirstv::{[v] $[sqisat[v]; v; *v]}
sqslicetbl::{[t;idx] ks:!t; vls:t[]; nk:0#`a; nv:kv 0#0; i:0; while[i<#ks; nk:nk,,ks@i; nv:nv,,(vls@i)@idx; i+:1]; sqlmake[nk;nv]}
sqgroups::{[cols] n:#(cols@0); gk:kv 0#0; gr:kv 0#0; i:0; while[i<n; key:kv 0#0; j:0; while[j<#cols; key:key,,(cols@j)@i; j+:1]; fg:-1; g:0; while[g<#gk; if[key~gk@g; fg:g]; g+:1]; if[fg<0; gk:gk,,key; gr:gr,,,i]; if[~(fg<0); gr[fg]:gr[fg],i]; i+:1]; gr}
sqdistincttbl::{[t] ks:!t; vls:t[]; n:#(vls@0); keys:kv 0#0; out:0#0j; i:0; while[i<n; key:kv 0#0; j:0; while[j<#ks; key:key,,(vls@j)@i; j+:1]; seen:0; g:0; while[g<#keys; if[key~keys@g; seen:1]; g+:1]; if[seen=0; keys:keys,,key; out:out,(0j+i)]; i+:1]; sqslicetbl[t;out]}
sqordname::{[a] if[a~`star;:`star]; if[((4:a)=4); :a]; tg:a@0; if[tg~`col; if[(#a)=2; :a@1]; :a@2]; if[tg~`fn; if[((#(a@2))=1); aa:(a@2)@0; if[~((aa~`star)); if[((4:aa)=0)|((4:aa)=(-4)); if[(aa@0)~`col; if[(#aa)=2; :aa@1]; :aa@2]]]]; :a@1]; `c1}
sqsorttbl::{[t;ods] if[(#ods)=0; :t]; n:#((t[])@0); idx:!n; j:(#ods)-1; while[~(j<0); od:ods@j; nm:sqordname[od@0]; if[~(sqinlist[nm;!t]); '"SQL ORDER COLUMN"]; col:t[nm]; if[(od@1)=1; idx:idx@(>(col@idx))]; if[(od@1)=0; idx:idx@(<(col@idx))]; j-:1]; sqslicetbl[t;idx]}
sqlimittbl::{[t;lm] if[(4:lm)=6; :t]; n:#(((t[])@0)); m:$[(lm<n); lm; n]; sqslicetbl[t;!m]}
sqoutname::{[ast;al;i] if[(4:al)=4; :al]; if[ast~`star; :`star]; tg:ast@0; if[tg~`col; if[(#ast)=2; :ast@1]; :ast@2]; if[tg~`fn; xs:ast@2; if[(#xs)=1; a0:xs@0; if[~((a0~`star)); if[((4:a0)=0)|((4:a0)=(-4)); if[(a0@0)~`col; if[(#a0)=2; :a0@1]; :a0@2]]]]; :ast@1]; `$("c",$i)}
sqexecselect::{[dist;items;refs;w;g;h;od;lm;jts;ons] sqjoinctx[refs;jts;ons]; it2:kv 0#0; i:0; while[i<#items; p:items@i; a0:p@0; if[a0~`star; ks:!sqctxu; j:0; while[j<#ks; it2:it2,,((`col;(ks@j));nul); j+:1]]; if[~(a0~`star); it2:it2,,p]; i+:1]; rows:!sqn; if[~((4:w)=6); mk:sqeval[w;rows]; mk:sqasvec[mk;sqn]; rows:rows@(&mk)]; isagg:$[(#g)>0;1;0]; i:0; while[i<#it2; if[sqhasagg[(it2@i)@0]; isagg:1]; i+:1]; if[~((4:h)=6); if[sqhasagg[h]; isagg:1]]; outk:0#`a; i:0; while[i<#it2; nm0:sqoutname[(it2@i)@0;(it2@i)@1;i]; nm:nm0; k2:2; while[sqinlist[nm;outk]; nm:`$(($nm0),($k2)); k2+:1]; outk:outk,,nm; i+:1]; $[isagg=0; res:sqselplain[it2;outk;rows]; res:sqselagg[it2;outk;rows;g;h]]; if[dist=1; res:sqdistincttbl[res]]; od2:kv 0#0; tmpk:0#`a; i:0; while[i<#od; odit:od@i; ast0:odit@0; ast2:ast0; done:0; if[((4:ast0)=0); if[(ast0@0)~`lit; p:ast0@1; if[(4:p)>0; ast2:(`col;outk@(p-1))]]]; jj:-1; j:0; while[j<#it2; if[((it2@j)@0)~ast2; jj:j]; j+:1]; if[~(jj<0); ast2:outk@jj; done:1]; if[(done=0)&(isagg=0)&(dist=0); evr:@[{sqeval[ast2;rows]};0;:]; if[(evr@0)=0; vv2:sqasvec[evr@1;#rows]; tn:`$("zzord",$i); res:sqlput[res;tn;vv2]; tmpk:tmpk,tn; ast2:tn; done:1]]; if[done=0; nmr:sqordname[ast2]; if[sqinlist[nmr;!res]; ast2:nmr]]; od2:od2,,(ast2;odit@1); i+:1]; res:sqsorttbl[res;od2]; if[(#tmpk)>0; res:sqdropcols[res;tmpk]]; res:sqlimittbl[res;lm]; res}
sqselplain::{[its;ks;rows] outv:kv 0#0; n:#rows; i:0; while[i<#its; ast:(its@i)@0; v:sqeval[ast;rows]; outv:outv,,sqasvec[v;n]; i+:1]; sqlmake[ks;outv]}
sqselagg::{[its;ks;rows;g;h] gcols:kv 0#0; i:0; while[i<#g; gcols:gcols,,sqeval[g@i;rows]; i+:1]; grs:$[(#g)>0; sqgroups[gcols]; sqonelist[rows]]; ng:kv 0#0; gi:0; while[gi<#grs; ng:ng,,rows@(grs@gi); gi+:1]; grs:ng; outv:kv 0#0; i:0; while[i<#ks; outv:outv,,kv 0#0; i+:1]; firstg:1; gi:0; while[gi<#grs; grp:grs@gi; keep:1; if[~((4:h)=6); hc:sqeval[h;grp]; hc:sqfirstv[hc]; if[(hc=0); keep:0]]; if[keep=1; j:0; while[j<#its; ast:(its@j)@0; v:sqeval[ast;grp]; vl:sqfirstv[v]; if[firstg=1; outv[j]:,vl]; if[firstg=0; outv[j]:outv[j],vl]; j+:1]; firstg:0]; gi+:1]; sqlmake[ks;outv]}
sqonelist::{[x] l:kv 0#0; l:l,,x; l}
sqdropcols::{[t;ds] ks:!t; vls:t[]; nk:0#`a; nv:kv 0#0; i:0; while[i<#ks; if[~sqinlist[ks@i;ds]; nk:nk,,ks@i; nv:nv,,vls@i]; i+:1]; sqlmake[nk;nv]}

/ ---- DDL / DML ----
sqtypeproto::{[ty] $[sqinlist[ty;`int`integer`bigint`smallint`tinyint`long`short`byte`boolean`bool`serial`bigserial]; 0#0j; $[sqinlist[ty;`float`real`double`numeric`decimal`dec`money]; 0#0.0; 0#`a]]}
sqdocreate::{[] sqeat[`table]; nm:sqencnm[sqnext[]]; sqeat[`lp]; ks:0#`a; vls:kv 0#0; while[~(sqkw[`rp]); cn:sqencnm[sqnext[]]; ty:sqnext[]; if[sqkw[`lp]; sqskipparen[]]; proto:sqtypeproto[ty]; sqskipcons[]; ks:ks,cn; vls:vls,,proto; if[sqkw[`comma]; sqnext[]]]; sqeat[`rp]; t:sqlmake[ks;vls]; sqlset[nm;t]; t}
sqdodrop::{[] sqeat[`table]; nm:sqencnm[sqnext[]]; t:sqlget[nm]; sqldel[nm]; t}
sqdoinsert::{[] sqeat[`into]; nm:sqencnm[sqnext[]]; t:sqlget[nm]; cols:nul; if[sqkw[`lp]; sqnext[]; cs:0#`a; while[~(sqkw[`rp]); cs:cs,sqencnm[sqnext[]]; if[sqkw[`comma]; sqnext[]]]; sqeat[`rp]; cols:cs]; sqeat[`values]; tg:1; while[tg; sqeat[`lp]; vv:,nul; while[~(sqkw[`rp]); ast:sqparseexpr[]; v:sqeval[ast;0#0j]; vv:vv,,v; if[sqkw[`comma]; sqnext[]]]; sqeat[`rp]; vals:1_vv; ks:!t; k:0; while[k<#ks; cn:ks@k; col:t[cn]; ix:-1; if[~((4:cols)=6); ix:sqfind[cols;cn]]; if[(4:cols)=6; ix:k]; vl:$[(ix<0); sqdefval[col]; vals@ix]; cv:sqcast[vl;col]; t:sqlput[t;cn;col,cv]; k+:1]; had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; sqlset[nm;t]; t}
sqdoupdate::{[] nm:sqencnm[sqnext[]]; sqeat[`set]; asgs:kv 0#0; tg:1; while[tg; cn:sqencnm[sqnext[]]; sqeat[`eq]; e:sqparseexpr[]; asgs:asgs,,(cn;e); had:0; if[sqkw[`comma]; sqnext[]; had:1]; if[had=0; tg:0]]; w:nul; if[sqkw[`where]; sqnext[]; w:sqparseexpr[]]; refs:,(nm;nm); sqfromctx[refs]; rows:!sqn; idx:rows; if[~((4:w)=6); mk:sqasvec[sqeval[w;rows];sqn]; idx:rows@(&mk)]; t:sqlget[nm]; i:0; while[i<#asgs; a:asgs@i; cn:a@0; e:a@1; vl:sqeval[e;rows]; vl:sqasvec[vl;sqn]; sval:vl@idx; col:t[cn]; sval:sqcast[sval;col]; if[(#idx)>0; col[idx]:sval]; t:sqlput[t;cn;col]; i+:1]; sqlset[nm;t]; t}
sqdodelete::{[] sqeat[`from]; nm:sqencnm[sqnext[]]; w:nul; if[sqkw[`where]; sqnext[]; w:sqparseexpr[]]; t:sqlget[nm]; if[(4:w)=6; nt:sqslicetbl[t;!0]; sqlset[nm;nt]; :nt]; refs:,(nm;nm); sqfromctx[refs]; rows:!sqn; mk:sqasvec[sqeval[w;rows];sqn]; keep:&(~mk); t:sqlget[nm]; nt:sqslicetbl[t;keep]; sqlset[nm;nt]; nt}
sqparseselect::{[] dist:0; if[sqkw[`distinct]; sqnext[]; dist:1]; items:sqparseitems[]; sqeat[`from]; refs:sqparserefs[]; jts:0#`a; ons:kv 0#0; i:0; while[i<#refs; jts:jts,`inner; ons:ons,,nul; i+:1]; tg:1; while[tg; got:0; jtype:`inner; if[sqkw[`inner]; sqnext[]; jtype:`inner; got:1]; if[sqkw[`left]; sqnext[]; jtype:`left; got:1]; if[sqkw[`right]; sqnext[]; jtype:`right; got:1]; if[sqkw[`join]; got:2]; if[got>0; if[sqkw[`outer]; sqnext[]]; if[sqkw[`join]; sqnext[]]; p:sqparseoneref[]; refs:refs,,p; jts:jts,jtype; sqeat[`on]; on:sqparseexpr[]; ons:ons,,on; tg:1]; if[got=0; tg:0]]; w:nul; if[sqkw[`where]; sqnext[]; w:sqparseexpr[]]; g:kv 0#0; if[sqkw[`group]; sqnext[]; sqeat[`by]; g:sqparseexprlist[]]; h:nul; if[sqkw[`having]; sqnext[]; h:sqparseexpr[]]; od:kv 0#0; if[sqkw[`order]; sqnext[]; sqeat[`by]; od:sqparseorder[]]; lm:nul; if[sqkw[`limit]; sqnext[]; lm:sqnext[]]; sqexecselect[dist;items;refs;w;g;h;od;lm;jts;ons]}
sqexecstmt::{[] t:sqnext[]; if[t~`select; :sqparseselect[]]; if[t~`create; :sqdocreate[]]; if[t~`drop; :sqdodrop[]]; if[t~`insert; :sqdoinsert[]]; if[t~`update; :sqdoupdate[]]; if[t~`delete; :sqdodelete[]]; '"SQL SYNTAX ERROR"}
sqlrun::{[s] sqt::sqtok[cvec s]; sqp::0; r:nul; go:1; while[go; if[sqkw[`semi]; sqnext[]]; if[(4:sqpeek[])=6; go:0]; if[go; r:sqexecstmt[]; if[sqkw[`semi]; sqnext[]]]]; r}

/ ---- persistence / partition primitives ----
sqlmkdir::{[p] r:"" 8:("mkdir -p ",shq[cvec p]); if[~((r@0)=0); '"DB MKDIR ERROR"]; nul}
sqlshlines::{[cmd] r:"" 8:cmd; $[((r@0)=0); r@1; '"DB SHELL ERROR"]}
sqlbase::{[p] bs:0j+ic cvec p; n:#bs; i:n-1; while[(i>0)&(~((bs@i)=47)); i-:1]; st:$[(bs@i)=47; i+1; 0]; o:""; j:st; while[j<n; o:o,bmap[bs@j]; j+:1]; o}
sqlstripk::{[s] n:#s; if[n>2; if[((ic cvec s)@(n-2))=46; if[((ic cvec s)@(n-1))=107; s:(-2)_s]]]; s}
sqlfindk::{[p] ls:sqlshlines["find ",shq[cvec p]," -type f -name '*.k' -print"]; if[((4:ls)=(-3)); ls:,ls]; o:kv 0#0; i:0; while[i<#ls; ln:ls@i; if[(#ln)>0; o:o,,ln]; i+:1]; o}
sqlvstr::{[v] t:4:v; $[((t=4)|(t=(-4))); $v; $[((t=3)|(t=(-3))); cvec v; $v]]}
sqluniqvals::{[col] uv:0#col; i:0; while[i<#col; v:col@i; fd:0; j:0; while[j<#uv; if[(uv@j)=v; fd:1]; j+:1]; if[fd=0; uv:uv,v]; i+:1]; uv}
sqlconcattbl::{[t1;t2] k1:!t1; k2:!t2; if[~((#k1)=#k2); '"DB SCHEMA MISMATCH"]; o:.(); i:0; while[i<#k1; cn:k1@i; if[~(sqinlist[cn;k2]); '"DB SCHEMA MISMATCH"]; o:sqlput[o;cn;(t1[cn]),t2[cn]]; i+:1]; o}
sqlsaveone::{[path;nm] t:sqlget[nm]; sqlmkdir[path]; fn:(cvec path),"/",(sqdecnm nm),".k"; fn 1:t; nm}
sqlsaveall::{[path] sqlmkdir[path]; ks:!sqltabs; i:0; while[i<#ks; sqlsaveone[path;ks@i]; i+:1]; sqlnames[]}
sqlloadall::{[path] fs:sqlfindk[path]; n:#fs; acc:.(); i:0; while[i<n; fn:fs@i; t:1:cvec fn; base:sqlstripk[sqlbase[fn]]; nm:sqencnm[base]; if[sqinlist[nm;!acc]; t:sqlconcattbl[acc[nm];t]]; acc:sqlput[acc;nm;t]; i+:1]; ks:!acc; i:0; while[i<#ks; sqlset[ks@i;acc[ks@i]]; i+:1]; sqlnames[]}
sqlloadone::{[path;nm] fn:(cvec path),"/",(sqdecnm nm),".k"; t:1:cvec fn; sqlset[nm;t]; t}
sqlpart::{[path;nm;col] t:sqlget[nm]; ks:!t; if[~(sqinlist[col;ks]); '"DB NO SUCH COLUMN"]; colv:t[col]; sqlmkdir[path]; if[(#colv)=0; fn:(cvec path),"/",(sqdecnm nm),".k"; fn 1:t; :nm]; uv:sqluniqvals[colv]; i:0; while[i<#uv; v:uv@i; msk:colv=v; sub:sqslicetbl[t;&msk]; pvs:$sqencnm[sqlvstr[v]]; d:(cvec path),"/",(sqdecnm col),"=",pvs; sqlmkdir[d]; fn:d,"/",(sqdecnm nm),".k"; fn 1:sub; i+:1]; nm}

/ ---- APL-facing SQL example entry points (this file loads into gkapl) ----
Ssql::({[s] sqlrun[s]};monoerr)
Ssqlsave::({[p] sqlsaveall[cvec p]};{[nm;p] sqlsaveone[cvec p;sqencnm[cvec nm]]; cvec nm})
Ssqlload::({[p] sqlloadall[cvec p]};{[nm;p] sqlloadone[cvec p;sqencnm[cvec nm]]})
Ssqlpart::({[args] sqlpart[cvec args@2;sqencnm[cvec args@0];sqencnm[cvec args@1]]; cvec args@0};monoerr)
Ssqltabs::({[x] sqlnames[]};monoerr)
