/ gkapl parser + compiler: APL tokens -> gk source (evaluated in gkapl namespace)

/ ---------- token helpers ----------
iskv:{[t;k;v] $[((t@0)=k); $[((t@1)=v);1;0]; 0]}
isp:{[t;v] $[((t@0)=`punct); $[((t@1)=v);1;0]; 0]}
isopent:{[t] $[((t@0)=`punct); ((t@1)=`lp)|((t@1)=`lb)|((t@1)=`lc); 0]}
iscloset:{[t] $[((t@0)=`punct); ((t@1)=`rp)|((t@1)=`rb)|((t@1)=`rc); 0]}
sx:{[xs] joins["";xs]}
joins:{[sep;xs] n:#xs; r:""; i:0; while[i<n; r:$[i=0; xs@i; r,sep,xs@i]; i+:1]; r}

/ extract block starting at an open token -> (inner ; rest after close)
blk:{[ts;o;c] n:#ts; i:1; d:1; while[(i<n)&(d>0); t:ts@i; if[isp[t;o]; d+:1]; if[isp[t;c]; d-:1]; i+:1]; $[(d>0); '"SYNTAX ERROR"; ((ts@(1+!i-2)); (i_ts))]}

/ split token list on punct separator at nesting depth 0
splitby:{[ts;k] res:kv 0#0; cur:kv 0#0; d:0; i:0; n:#ts; while[i<n; t:ts@i; sep:isp[t;k]; if[sep&(d=0); res:res,,cur; cur:kv 0#0]; if[~(sep&(d=0)); cur:cur,,t; if[isopent t; d+:1]; if[iscloset t; d-:1]]; i+:1]; res:res,,cur; res}

/ ---------- context & unified scope ----------
/ ctx is the special-name dict (symbol -> source).  Scope information lives
/ in the single stack sst; each frame is (top?; names dict symbol -> kind).
/ A dfn push creates a frame with top=0; assignments inspect scopetop[] and
/ record local names in the same frame, so scope and locals have one source.
mctx:{[top;spec] spec}
sst:kv 0#0; sst:sst,,(1;.())
scopetop:{f:sst@((#sst)-1); f@0}
scopush:{[top] sst::sst,,(top;.())}
scopop:{sst::(-1)_sst}
putlv:{[nm;kind] n:#sst; f:sst@(n-1); if[(f@0)=0; d:f@1; d[`$(men nm)]:kind; sst::@[sst;(n-1);:;((f@0);d)]]}
getlv:{[nm] k:`$(men nm); n:#sst; r:nul; i:n-1; while[~(i<0); f:sst@i; if[(f@0)=0; v:(f@1)[k]; if[~(nul~v); r:v; i:-1]]; i-:1]; r}
vkind:{[ctx;nm] v:getlv nm; $[nul~v; `glob; v]}
setvar:{[ctx;nm;kind] putlv[nm;kind]; ctx}
setspec:{[ctx;k;v] @[ctx;k;:;v]}
getspec:{[ctx;k] v:ctx[k]; $[nul~v; $[(k=`alpha);'"VALUE ERROR"; $[(k=`omega);'"VALUE ERROR"; $[(k=`alphaop);'"SYNTAX ERROR"; $[(k=`omegaop);'"SYNTAX ERROR"; $[(k=`nabla);'"SYNTAX ERROR"; "0j"]]]]]; v]}

/ global variable lookup (eval inside gkapl namespace)
qlc:{[s] bs:ic s; o:""; i:0; n:#bs; while[i<n; b:bs@i; if[(b>64)&(b<91); b+:32]; o:o,ci b; i+:1]; o}
/ quad spelling -> gk source. qsrcv is the value expression; qsrcn is the
/ name lkg classifies, because Qts[0j] is a call rather than the name Qts.
qkeys:`io`ts`kb`ai`arg`pp`pw`ml`rl`w
qsrcv:("sIO";"Qts[0j]";"Qkb[0j]";"Qai[0j]";"Qarg[0j]";"ppget[]";"sPW";"sML";"sRL";"Qw[0j]")
qsrcn:("sIO";"Qts";"Qkb";"Qai";"Qarg";"sPP";"sPW";"sML";"sRL";"Qw")
qpick:{[tab;q] i:qkeys?`$q; $[i<#qkeys; tab@i; ""]}
qsrc:{[v] q:qlc v; s:qpick[qsrcv;q]; $[s~""; $[((#q)>2); $[(3#q)~"sql"; "S",q; "Q",q]; "Q",q]; s]}
qlnm:{[v] q:qlc v; s:qpick[qsrcn;q]; $[s~""; qsrc v; s]}
qfnstart:{[ts] lkg[qlnm (ts@0)@1]}
qstartsval:{[ts] 1-lkg[qlnm (ts@0)@1]}
lkg:{[qn] r:@[.;qn;:]; $[((r@0)=1); 0; isfn[r@1]]}
lkgv:{[qn] r:@[.;qn;:]; $[((r@0)=1); nul; r@1]}
isopv:{[v] $[((4:v)=0)&((#v)>2); ((v@0)~`dop)&((4:(v@1))=7); 0]}
lkgop:{[qn] r:@[.;qn;:]; $[((r@0)=1); 0; isopv[r@1]]}
isfname:{[nm;ctx] kd:vkind[ctx;nm]; $[(kd=`fn);1; $[(kd=`val);0; lkg[men nm]]]}

/ ---------- expression parser ----------
dspwrap:{[ts;ctx;root] rest:1_ts; if[((#rest)=0); :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; body:sx[("ap1[fdisplay;";(vp@0);"]")]; if[root=1; body:sx[("dspshow[";body;"]")]]; (body; kv 0#0)}
/ Root monadic ⊣ does not display (GNU Hide). ⊣¨ and ⊣/ stay ordinary calls.
hidewrap:{[ts;ctx] rest:1_ts; if[(#rest)=0; :nul]; if[((rest@0)@0)=`op; :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; (sx[("dspshow[ap1[fleft;";(vp@0);"]]")]; kv 0#0)}
/ Root ⍎ of a quiet statement returns the value and does not display it.
execwrap:{[ts;ctx] rest:1_ts; if[(#rest)=0; :nul]; if[((rest@0)@0)=`op; :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; (sx[("execroot[";(vp@0);"]")]; kv 0#0)}
pe:{[ts;ctx] root:rootstmt; rootstmt::0; stmtix::0; $[(#ts)=0; '"SYNTAX ERROR"; 0]; if[((#ts)>1)&((ts@0)@0)=`fn; nm:(ts@0)@1; if[nm=`display; w:dspwrap[ts;ctx;root]; if[~(nul~w); :w]]; if[(root=1)&(nm=`left); w:hidewrap[ts;ctx]; if[~(nul~w); :w]]; if[(root=1)&(nm=`execute); w:execwrap[ts;ctx]; if[~(nul~w); :w]]]; $[assignstart[ts;ctx]; passignany[ts;ctx]; fnstart[ts;ctx]; pefn[ts;ctx]; peval[ts;ctx]]}

fnstart:{[ts;ctx] t:ts@0; k:t@0; r:0; if[(k=`fn)|isp[t;`lc]; r:1]; if[(k=`op); if[~(nul~oplead[t@1]); r:1]]; if[isp[t;`lp]; r:isparenfn[ts;ctx]]; if[k=`name; r:isfname[t@1;ctx]]; if[k=`quad; r:qfnstart[ts]]; if[k=`spec; if[iskv[t;`spec;`alphaop]; r:1]; if[iskv[t;`spec;`omegaop]; r:1]; if[iskv[t;`spec;`nabla]; r:1]; if[iskv[t;`spec;`nablaop]; r:1]]; r}

isparenfn:{[ts;ctx] r:0; if[isp[ts@0;`lp]; br:blk[ts;`lp;`rp]; inner:br@0; rr:@[{ptrain[inner;ctx]};0;:]; if[(rr@0)=0; r:(0=#((rr@1)@1))]]; r}

lhsvar:{[t] $[((t@0)=`name); men t@1; qsrc t@1]}
/ ---- extended assignment: modified, indexed-modified, multiple/destructuring ----
asgseq:0
stmtix:0
newtmp:{[] asgseq::asgseq+1; sx[("Gtmp";($asgseq))]}
findassign:{[ts] n:#ts; d:0; i:0; hit:-1; while[(i<n)&(hit<0); t:ts@i; if[isp[t;`assign]; if[d=0; hit:i]]; if[hit<0; if[isp[t;`lp]|isp[t;`lb]|isp[t;`lc]; d+:1]; if[isp[t;`rp]|isp[t;`rb]|isp[t;`rc]; d-:1]]; i+:1]; hit}
hasasg:{[ts] n:#ts; i:0; r:0; while[(i<n)&(r=0); t:ts@i; if[isp[t;`assign]; r:1]; if[iskv[t;`fn;`display]; r:1]; i+:1]; r}
seqe:{[rs;ls;ct] rv:newtmp[]; lv:newtmp[]; c:ssr[ssr[ct;"@R@";rv];"@L@";lv]; sx[("$[{1}[(";rv;":";rs;");(";lv;":";ls;");1];";c;";0]")]}
tparseone:{[ts] n:#ts; if[n=0; :nul]; t:ts@0; k:t@0;
  if[k=`name;
    if[n>1; if[isp[ts@1;`lb]; br:blk[1_ts;`lb;`rb]; :((`ix;t@1;br@0);br@1)]];
    :((`leaf;t@1);1_ts)];
  if[isp[t;`lp]; br:blk[ts;`lp;`rp]; rg:tparseseq[br@0]; if[nul~rg; :nul]; if[(#rg)=0; :nul]; :((`grp;rg);br@1)];
  nul}
tparseseq:{[ts] r:kv 0#0; rest:ts; ok:1;
  while[(ok=1)&((#rest)>0);
    p:@[{tparseone[x]};rest;:];
    if[(p@0)=1; ok:0];
    if[(p@0)=0; q:p@1; if[nul~q; ok:0]; if[~(nul~q); r:r,,q@0; rest:q@1]]];
  if[ok=0; :nul]; if[(#rest)>0; :nul]; r}
fparse:{[ft;ctx] n:#ft; if[n=0; :nul];
  allname:1; j:0; while[j<n; if[~((((ft@j)@0)=`name)); allname:0]; j+:1];
  if[allname=1; :nul];
  r:@[{pfn[x;ctx]};ft;:]; if[(r@0)=1; :nul]; q:r@1; if[~((#(q@1))=0); :nul]; q@0}
parseassign:{[ts;ctx] ai:findassign[ts]; if[ai<0; :nul]; lhs:ai#ts; rhs:(ai+1)_ts; n:#lhs;
  if[n=0; :nul];
  k:n-1; found:nul;
  while[(k>0)&(nul~found);
    tt:k#lhs; ft:k_lhs;
    fs:fparse[ft;ctx];
    if[~(nul~fs);
      tg:tparseseq[tt];
      if[~(nul~tg); found:(`mod;tg;fs;rhs)]];
    k-:1];
  if[~(nul~found); :found];
  if[((lhs@0)@0)=`name; if[fnstart[lhs;ctx]; :nul]];
  tg:tparseseq[lhs]; if[nul~tg; :nul]; if[(#tg)=0; :nul];
  (`multi;tg;rhs)}
isglassign:{[lhs] if[~((#lhs)=2); :0]; if[~(((lhs@0)@0)=`name); :0]; iskv[lhs@1;`op;`jot]}
assignstart:{[ts;ctx] ai:findassign[ts]; if[ai<0; :0]; lhs:ai#ts; if[(#lhs)=0; :0]; t0:lhs@0;
  if[isglassign[lhs]; :1];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)=1); :1];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)>1)&isp[lhs@1;`lb];
    br:blk[1_lhs;`lb;`rb]; if[(#(br@1))=0; :1]];
  d:parseassign[ts;ctx]; $[nul~d; 0; 1]}
mkidxarg:{[inner;ctx] parts:splitby[inner;`semi]; isrcs:kv 0#0; i:0;
  while[i<#parts; if[((#(parts@i))>0); isrcs:isrcs,,((pe[parts@i;ctx])@0)]; if[((#(parts@i))=0); isrcs:isrcs,,"nul"]; i+:1];
  a:"`ax"; j:0; while[j<#isrcs; a:a,";(",(isrcs@j),")"; j+:1]; sx[("(";a;")")]}
/ Plain name← localises. Modified name f← does not: it updates the global
/ when no enclosing dfn has the name. gk cannot write a captured local.
lvout:{[nm] k:`$(men nm); n:#sst; r:0; i:n-2; while[(~(i<0))&(r=0); f:sst@i; if[(f@0)=0; v:(f@1)[k]; if[~(nul~v); r:1]]; i-:1]; r}
/ 1 when ( ... names ... )← immediately precedes this assign and includes nm.
pw:{[nm;ts;i] j:i-2; dd:1; while[(~(j<0))&(dd>0); q:ts@j; if[isp[q;`rp]; dd+:1]; if[isp[q;`lp]; dd-:1]; j-:1]; a0:j+2; b0:i-2; ok:1; found:0; ii:a0; while[~(b0<ii); if[ok=1; q:ts@ii; if[(q@0)=`name; if[(q@1)~nm; found:1]]; if[~((q@0)=`name); ok:0]]; ii+:1]; (ok=1)&(found=1)}
/ 1 when this dfn plain-assigns nm: name←, (name)←, or (a b)← of only names.
/ Nested braces are skipped. Modified assignment does not count.
plainnm:{[nm] ts:dfninner@cdid; n:#ts; d:0; i:0; hit:0; while[(i<n)&(hit=0); t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; if[d>0; d-:1]]; if[(d=0)&(isp[t;`assign])&(i>0); p:ts@(i-1); if[((p@0)=`name); if[(p@1)~nm; hit:1]]; if[isp[p;`rp]; if[pw[nm;ts;i]; hit:1]]]; i+:1]; hit}
nodeups:{[nd;ve;mod;fs;op;ctx] ty:nd@0; out:kv 0#0;
  if[ty~`leaf;
    nm:men nd@1; opu:op;
    if[(mod=1)&(op~":"); if[~plainnm[nd@1]; if[~lvout[nd@1]; opu:"::"]]];
    if[opu~":"; putlv[nd@1;`val]];
    newv:$[mod=1; sx[("ap2[";fs;";";nm;";";ve;"]")];ve];
    if[opu~"::"; wsrec[nm;""]; out:out,,sx[("gvbump[(";nm;"::";newv;")]")]];
    if[opu~":"; out:out,,sx[("(";nm;":";newv;")")]];
  ];
  if[ty~`ix;
    nm:men nd@1; if[op~":"; putlv[nd@1;`val]];
    idx:mkidxarg[nd@2;ctx]; ie:hasasg[nd@2];
    newv:$[mod=1; $[ie; seqe[idx;nm;sx[("modix[@L@;@R@;";fs;";";ve;"]")]]; sx[("modix[";nm;";";idx;";";fs;";";ve;"]")]]; $[ie; seqe[idx;nm;sx[("setix[@L@;@R@;";ve;"]")]]; sx[("setix[";nm;";";idx;";";ve;"]")]]];
    if[op~"::"; wsrec[nm;""]; out:out,,sx[("gvbump[(";nm;"::";newv;")]")]];
    if[op~":"; out:out,,sx[("(";nm;":";newv;")")]];
  ];
  if[ty~`grp;
    ch:nd@1; n:#ch;
    if[n=1; out:out,nodeups[ch@0;ve;mod;fs;op;ctx]];
    if[n>1; i:0; while[i<n; v2:sx[("mchild[";ve;";";($i);";";($n);"]")]; out:out,nodeups[ch@i;v2;mod;fs;op;ctx]; i+:1]];
  ];
  out}
passigmulti:{[tg;rhsT;ctx;mod;fs] r:pe[rhsT;ctx]; rsrc:r@0; rest:r@1; tmp:newtmp[];
  op:$[(scopetop[])=1;"::";":"];
  ups:kv 0#0; n:#tg; fs2:fs;
  if[(mod=1)&(n>1); fs2:newtmp[]];
  if[n=1; ups:ups,nodeups[tg@0;tmp;mod;fs2;op;ctx]];
  if[n>1; i:0; while[i<n; v2:sx[("mchild[";tmp;";";($i);";";($n);"]")]; ups:ups,nodeups[tg@i;v2;mod;fs2;op;ctx]; i+:1]];
  seq:kv 0#0; seq:seq,,sx[("(";tmp;":";rsrc;")")];
  if[(mod=1)&(n>1); seq:seq,,sx[("(";fs2;":";fs;")")]];
  j:0; while[j<#ups; seq:seq,,sx[("(";ups@j;")")]; j+:1];
  body:joins[";";seq];
  src:sx[("$[{1}[";body;"];";tmp;";0]")];
  (src;rest)}
passignnew:{[d;ctx] ty:d@0;
  if[ty~`mod; :passigmulti[d@1;d@3;ctx;1;d@2]];
  if[ty~`multi; :passigmulti[d@1;d@2;ctx;0;""]];
  '"SYNTAX ERROR"}
passignany:{[ts;ctx] ai:findassign[ts]; if[ai<0; '"SYNTAX ERROR"']; lhs:ai#ts; if[(#lhs)=0; '"SYNTAX ERROR"']; t0:lhs@0;
  if[isglassign[lhs]; :passign[ts;ctx]];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)=1); :passign[ts;ctx]];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)>1)&isp[lhs@1;`lb];
    br:blk[1_lhs;`lb;`rb]; if[(#(br@1))=0; :passign[ts;ctx]]];
  d:parseassign[ts;ctx]; if[nul~d; '"SYNTAX ERROR"'];
  passignnew[d;ctx]}

rhsisfn:{[ts;ctx] if[(#ts)=0; :0]; if[~isp[ts@0;`lc]; :0]; br:blk[ts;`lc;`rc]; r:br@1; go:1; while[(go)&((#r)>0); t:r@0; if[(t@0)=`op; oe:opreg[t@1]; if[~(nul~oe); if[(oe[`m])~`post; r:1_r]; if[~((oe[`m])~`post); go:0]]; if[(t@0)=`op; if[nul~oe; go:0]]]; if[~((t@0)=`op); go:0]]; if[(#r)=0; :1]; if[startsval[r;ctx]; :0]; 1}

/ ⎕pp← sets gk's \p. Indexed and modified forms are not a scalar precision.
ispp:{[t] r:0; if[(t@0)=`quad; if[(qlc t@1)~"pp"; r:1]]; r}
ppasg:{[rest0;ctx] sq:pseq[rest0;ctx]; if[nul~sq; rhs:pe[rest0;ctx]; :(sx[("ppset[";(rhs@0);"]")]; rhs@1)]; (sx[("ppset[";(sq@0);"]")]; kv 0#0)}

/ assignment
pseq:{[ts;ctx] pseq1[ts;ctx]}
pseq1:{[ts;ctx] r:@[{ptrain[x;ctx]};ts;:]; if[(r@0)=1; :nul]; if[~((0=#((r@1)@1))); :nul]; s:(r@1)@0; if[((#s)>2); if[((3#s)~"bap"); :nul]]; r@1}
passign:{[ts;ctx]
  gl:0;
  if[isp[ts@1;`assign]; rest0:2_ts];
  if[((#ts)>2)&iskv[ts@1;`op;`jot]&isp[ts@2;`assign]; gl:1; rest0:3_ts];
  if[((ts@0)@0)=`quad; if[(qlc (ts@0)@1)~"ct"; '"SYNTAX ERROR"]];
  lhs:lhsvar[ts@0]; if[lhs~"sIO"; '"SYNTAX ERROR"];
  if[ispp[ts@0]; if[~((gl=0)&isp[ts@1;`assign]); '"SYNTAX ERROR"]; :ppasg[rest0;ctx]];
  op:$[(gl=1);"::"; $[(scopetop[])=1;"::";":"]];
  r:nul;
  if[gl|isp[ts@1;`assign];
    if[((op~":")&(((ts@0)@0)=`name)); if[rhsisfn[rest0;ctx]; putlv[(ts@0)@1;`fn]]];
    sq:pseq[rest0;ctx]; rsrc:nul; isf:0;
    if[nul~sq;
      rhs:pe[rest0;ctx]; rsrc:rhs@0; isf:0;
      if[op~"::"; wsrec[lhs;rsrc]];
      asrc:sx[("(";lhs;op;rsrc;")")];
      if[op~"::"; asrc:sx[("gvbump[";asrc;"]")]];
      r:(asrc; rhs@1)];
    if[~nul~sq;
      rsrc:sq@0; isf:1;
      if[op~"::"; wsrec[lhs;rsrc]];
      asrc:sx[("(";lhs;op;rsrc;")")];
      if[op~"::"; asrc:sx[("gvbump[";asrc;"]")]];
      r:(asrc; kv 0#0)];
    if[((gl=0)&((ts@0)@0)=`name); ctx:setvar[ctx;(ts@0)@1;$[isf;`fn;`val]]]];
  if[~isp[ts@1;`assign];
    if[~(gl=1); r:passignix[ts;ctx]]];
  r}

passignix:{[ts;ctx] sok:stmtix; stmtix::0; lhs:lhsvar[ts@0]; if[lhs~"sIO"; '"SYNTAX ERROR"]; op:$[(scopetop[])=1;"::";":"]; br:blk[1_ts;`lb;`rb]; idxs:splitby[br@0;`semi]; rest0:1_(br@1); eff:hasasg[rest0]; isrcs:kv 0#0; i:0; while[i<#idxs; if[hasasg[idxs@i]; eff:1]; if[((#(idxs@i))>0); isrcs:isrcs,(,(pe[idxs@i;ctx])@0)]; if[((#(idxs@i))=0); isrcs:isrcs,(,"nul")]; i+:1]; rhs:pe[rest0;ctx]; if[((ts@0)@0)=`name; ctx:setvar[ctx;(ts@0)@1;$[rhsisfn[rest0;ctx];`fn;`val]]]; argstr:"`ax"; j:0; while[j<#isrcs; argstr:argstr,";(",(isrcs@j),")"; j+:1]; src:nul; low:(sok=1)&(~eff)&(((ts@0)@0)=`name)&((#isrcs)=1); if[low; fb:sx[("(";lhs;op;"setix[";lhs;";(`ax;@L@);@R@])")]; nat:sx[("$[{1}[(";lhs;"[@L@]";op;"ixval[";lhs;";@R@]);1];";lhs;";0]")]; ct:sx[("$[ixnat[";lhs;";@L@;@R@];";nat;";";fb;"]")]; src:seqe[(rhs@0);(isrcs@0);ct]]; if[(nul~src)&eff; src:seqe[(rhs@0);sx[("(";argstr;")")];sx[("(";lhs;op;"setix[";lhs;";@L@;@R@])")]]]; if[(nul~src)&(~eff); src:sx[("(";lhs;op;"setix[";lhs;";(";argstr;");";(rhs@0);"])")]]; if[op~"::"; wsrec[lhs;""]; src:sx[("gvbump[";src;"]")]]; (src; rhs@1)}

/ ---- compile-time lowering for statically derived operator forms ----
primbase:{[b] r:nul; if[((#b)>1)&(((ic b)@0)=102); nm:`$1_b; e:reg[nm]; if[~nul~e; if[(e[`k])~`fn; r:nm]]]; r}
cutunit:{[s;oc] r:nul; p:oc,"["; np:#p; n:#s; if[(n>(np+1)); if[((np#s)~p); if[(((ic s)@(n-1))=93); r:s@(np+!((n-np)-1))]]]; r}
dfnvecok:{[ts] n:#ts; ok:1; ow:0; pv:0; i:0; while[(i<n)&ok; t:ts@i; k:t@0; vst:0; ven:0; if[k=`num; vst:1; ven:1]; if[k=`spec; if[~((t@1)~`omega); ok:0]; if[ok; ow:1; vst:1; ven:1]]; if[k=`fn; if[nul~pmeta t@1; ok:0]]; if[k=`punct; if[~(((t@1)=`lp)|((t@1)=`rp)); ok:0]; if[(t@1)=`lp; vst:1]; if[(t@1)=`rp; ven:1]]; if[~((k=`num)|(k=`spec)|(k=`fn)|(k=`punct)); ok:0]; if[(ok=1)&(pv=1)&(vst=1); ok:0]; pv:ven; i+:1]; if[(ok=0)|(ow=0); :0]; c:mctx[1;.()]; c:setspec[c;`omega;"Vztmp"]; r:@[{pe[ts;c]};0;:]; if[(r@0)=1; :0]; q:r@1; if[~((#(q@1))=0); :0]; src:q@0; if[(#ss[src;"ap1[fless;"])>0; :0]; if[(#ss[src;"ap1[fequal;"])>0; :0]; if[(#ss[src;"ap1[fgreater;"])>0; :0]; 1}
cutaxis:{[s] r:nul; p:"opaxis["; np:#p; n:#s; if[(n>np); if[((np#s)~p); if[(((ic s)@(n-1))=93); d:0; i:np; hit:-1; while[(i<n)&(hit<0); b:(ic s)@i; if[b=91; d+:1]; if[b=93; d-:1; if[(d=0)&(i<(n-1)); if[(((ic s)@(i+1))=59); hit:i]]]; i+:1]; if[(hit>np); r:(s@(np+!((hit-np)+1));s@((hit+2)+!((n-1)-(hit+2))))]]]]; r}
pmeta:{[nm] r:nul; e:reg[nm]; if[~nul~e; if[((e[`k])~`fn)&(~(nul~e[`e])); if[(e[`e])=1; r:1]]]; r}
dfnlowpat:{[id] r:nul; if[(id<0)|(~(id<#dfninner)); :nul]; ts:dfninner@id; n:#ts; if[n=1; if[iskv[ts@0;`spec;`omega]; r:(`vecid;"")]]; if[n=2; t0:ts@0; t1:ts@1; if[((t0@0)=`fn)&iskv[t1;`spec;`omega]; nm:t0@1; if[~(nul~pmeta nm); p:reg[nm][`p]; if[~((p@0)~monoerr); pb:"f",$nm; r:(`vecm;pb;inlm[`$pb])]]]]; if[n=3; t0:ts@0; t1:ts@1; t2:ts@2; if[iskv[t0;`spec;`omega]; if[((t1@0)=`fn)&((t2@0)=`num); nm:t1@1; if[~(nul~pmeta nm); pb:"f",$nm; r:(`vecd;pb;inld[`$pb];0;ntok t2)]]]; if[((t0@0)=`num)&((t1@0)=`fn)&iskv[t2;`spec;`omega]; nm:t1@1; if[~(nul~pmeta nm); pb:"f",$nm; r:(`vecd;pb;inld[`$pb];1;ntok t0)]]]; if[nul~r; if[dfnvecok[ts]=1; r:(`vecdfn;id)]]; r}
lowparse1:{[f] r:nul; inner:nul; ca:nul; inner:cutunit[f;"opred"]; if[~nul~inner; r:(`red;inner)]; if[nul~r; inner:cutunit[f;"opred1"]; if[~nul~inner; r:(`redf;inner)]]; if[nul~r; inner:cutunit[f;"opscan"]; if[~nul~inner; r:(`scan;inner)]]; if[nul~r; inner:cutunit[f;"opscan1"]; if[~nul~inner; r:(`scanf;inner)]]; if[nul~r; inner:cutunit[f;"opeach"]; if[~nul~inner; nm:primbase inner; if[~nul~nm; e:reg[nm]; if[~nul~e[`e]; if[(e[`e])=1; r:(`each;inner)]]]; if[nul~nm; pid:fnidscan[inner;"dfncallm["]; if[~(pid<0); m:dfnlowpat[pid]; if[~nul~m; r:m]]]; if[nul~r; r:(`eachdyn;inner)]]]; if[nul~r; ca:cutaxis[f]; if[~nul~ca; inner:cutunit[ca@0;"opred"]; if[~nul~inner; r:(`redax;inner;ca@1)]]; if[nul~r; inner:cutunit[ca@0;"opred1"]; if[~nul~inner; r:(`redax;inner;ca@1)]]; if[nul~r; inner:cutunit[ca@0;"opscan"]; if[~nul~inner; r:(`scanax;inner;ca@1)]]; if[nul~r; inner:cutunit[ca@0;"opscan1"]; if[~nul~inner; r:(`scanax;inner;ca@1)]]]; r}
lowcall1:{[f;x] m:lowparse1 f; r:nul; if[~nul~m; k:m@0; pb:m@1; if[k~`red; r:sx[("redlast[";pb;";";x;"]")]]; if[k~`redf; r:sx[("redfirst[";pb;";";x;"]")]]; if[k~`scan; r:sx[("scanlast[";pb;";";x;"]")]]; if[k~`scanf; r:sx[("scanfirst[";pb;";";x;"]")]]; if[k~`redax; r:sx[("axred[";pb;";";(m@2);";";x;"]")]]; if[k~`scanax; r:sx[("axscan[";pb;";";(m@2);";";x;"]")]]; if[k~`each; im:inlm[`$pb]; if[(nul~im)|((#im)=0); r:sx[("ap1[";pb;";";x;"]")]]; if[~((nul~im)|((#im)=0)); r:sx[(im;"[";x;"]")]]]; if[k~`eachdyn; r:sx[("eachmrt[";pb;";";x;"]")]]; if[k~`vecdfn; r:sx[("dfnappmV[";($(m@1));";";x;"]")]]; if[k~`vecid; r:x]; if[k~`vecm; im:m@2; if[(nul~im)|((#im)=0); r:sx[("ap1[";pb;";";x;"]")]]; if[~((nul~im)|((#im)=0)); r:sx[(im;"[";x;"]")]]]; if[k~`vecd; idv:m@2; sd:m@3; lit:m@4; if[~((nul~idv)|((#idv)=0)); if[sd=0; r:sx[(idv;"[";x;";";lit;"]")]]; if[sd=1; r:sx[(idv;"[";lit;";";x;"]")]]]; if[(nul~idv)|((#idv)=0); if[sd=0; r:sx[("ap2[";pb;";";x;";";lit;"]")]]; if[sd=1; r:sx[("ap2[";pb;";";lit;";";x;"]")]]]]]; r}
lowcall2:{[f;l;r] m:lowparse1 f; o:nul; if[~nul~m; k:m@0; pb:m@1; if[k~`each; o:sx[("evecdf[";pb;";";l;";";r;"]")]]; if[k~`eachdyn; o:sx[("eachdrt[";pb;";";l;";";r;"]")]]; if[k~`vecdfn; o:sx[("dfnappmd[";($(m@1));";";l;";";r;"]")]]; if[((k~`vecid)|(k~`vecm)|(k~`vecd)); pid:fnidscan[f;"dfncallm["]; if[~(pid<0); o:sx[("dfnappmd[";($pid);";";l;";";r;"]")]]]]; o}
fncall1src:{[f;x] r:nul; if[f~"zzself"; :nul]; r:lowcall1[f;x]; if[nul~r; mf:inlm[`$f]; if[nul~mf; r:sx[("ap1[";f;";";x;"]")]]; if[~nul~mf; r:sx[(mf;"[";x;"]")]]]; r}
fncall2src:{[f;l;r] o:nul; if[f~"zzself"; :nul]; o:lowcall2[f;l;r]; if[nul~o; mf:inld[`$f]; if[nul~mf; o:sx[("ap2[";f;";";l;";";r;"]")]]; if[~nul~mf; o:sx[(mf;"[";l;";";r;"]")]]]; o}
ltrwrap:{[t;x;body] sx[("$[{1}[(";t;":";x;");1];";body;";0]")]}
lowtrain1:{[fs;x] n:#fs; r:nul; if[n=2; a:fncall1src[fs@1;x]; if[~nul~a; r:fncall1src[fs@0;a]]]; if[(n>2)&((n!2)=0); a:lowtrain1[1_fs;x]; if[~nul~a; r:fncall1src[fs@0;a]]]; if[n=3; t:newtmp[]; fa:fncall1src[fs@0;t]; ha:fncall1src[fs@2;t]; if[(~nul~fa)&(~nul~ha); ga:fncall2src[fs@1;fa;ha]; if[~nul~ga; r:ltrwrap[t;x;ga]]]]; if[(n>3)&((n!2)=1); t:newtmp[]; fa:fncall1src[fs@0;t]; ha:lowtrain1[2_fs;t]; if[(~nul~fa)&(~nul~ha); ga:fncall2src[fs@1;fa;ha]; if[~nul~ga; r:ltrwrap[t;x;ga]]]]; r}
lowtrain2:{[fs;l;r] n:#fs; o:nul; if[n=2; a:fncall2src[fs@1;l;r]; if[~nul~a; o:fncall1src[fs@0;a]]]; if[(n>2)&((n!2)=0); a:lowtrain2[1_fs;l;r]; if[~nul~a; o:fncall1src[fs@0;a]]]; if[n=3; fa:fncall2src[fs@0;"@L@";"@R@"]; ha:fncall2src[fs@2;"@L@";"@R@"]; if[(~nul~fa)&(~nul~ha); g:fncall2src[fs@1;fa;ha]; if[~nul~g; o:seqe[r;l;g]]]]; if[(n>3)&((n!2)=1); fa:fncall2src[fs@0;"@L@";"@R@"]; ha:lowtrain2[2_fs;"@L@";"@R@"]; if[(~nul~fa)&(~nul~ha); g:fncall2src[fs@1;fa;ha]; if[~nul~g; o:seqe[r;l;g]]]]; o}

/ expression starting with a function
pefn:{[ts;ctx] pr:ptrainpref[ts;ctx]; fs:pr@0; rest:pr@1; ftoks:((#ts)-(#rest))#ts; f:$[((#fs)=1); fs@0; sx[("tralist[(";joins[";";fs];")]")]]; out:nul; if[(#rest)=0; out:(f;rest)]; if[(#rest)>0; e:pe[rest;ctx]; es:e@0; if[((#fs)=1)&(f~"zzself"); out:((sx[("zzm[";es;"]")]); e@1)]; if[nul~out; if[((#fs)>1)&(hasasg[ftoks]=0); lc:lowtrain1[fs;es]; if[~nul~lc; out:(lc;e@1)]]]; if[nul~out; if[((#fs)=1)&(hasasg[ftoks]=0); lc:lowcall1[f;es]; if[~nul~lc; out:(lc;e@1)]]]; if[nul~out; if[hasasg[ftoks]; out:((seqe[es;f;sx[("ap1[@L@;@R@]")]]); e@1)]]; if[nul~out; mf:nul; if[((#fs)=1); mf:inlm[`$f]]; if[nul~mf; out:((sx[("ap1[";f;";";es;"]")]); e@1)]; if[~(nul~mf); out:((sx[(mf;"[";es;"]")]); e@1)]]]; out}

/ expression starting with a value
pbindl:{[v;le;rest;ctx] r2:pfoperand[rest;ctx]; rest2:r2@1; ftoks:((#rest)-(#rest2))#rest; be:le|hasasg[ftoks]; bs:nul; if[be; bs:seqe[(r2@0);v;sx[("opbindl[@R@;@L@]")]]]; if[~be; bs:sx[("opbindl[";(r2@0);";";v;"]")]]; out:nul; if[(#rest2)=0; out:(bs;rest2)]; if[(#rest2)>0; e:pe[rest2;ctx]; if[be|hasasg[rest]; out:((seqe[(e@0);bs;sx[("ap1[@L@;@R@]")]]); e@1)]; if[~(be|hasasg[rest]); out:((sx[("ap1[";bs;";";(e@0);"]")]); e@1)]]; out}
peval:{[ts;ctx] r:pval[ts;ctx]; v:r@0; rest:r@1; lts:((#ts)-(#rest))#ts; le:hasasg[lts]; out:nul; done:0; if[(#rest)=0; out:(v;rest); done:1]; if[~done; t:rest@0; if[iskv[t;`op;`jot]; if[((#rest)>1)&iskv[rest@1;`op;`dot]; fo:pfoperand[2_rest;ctx]; rts:fo@1; ftoks:((#rest)-(#rts))#rest; e:pe[rts;ctx]; frs:sx[("opouter[";(fo@0);"]")]; ef:le|hasasg[rts]|hasasg[ftoks]; if[ef; out:((seqe[(e@0);v;sx[("ap2[";frs;";@L@;@R@]")]]); e@1)]; if[~ef; out:((sx[("ap2[";frs;";";v;";";(e@0);"]")]); e@1)]; done:1]; if[(~done)&((#rest)>1); if[fnstart[1_rest;ctx]; out:pbindl[v;le;1_rest;ctx]; done:1]]]; if[(~done)&((t@0)=`op); if[iskv[t;`op;`at]; r2:pfoperand[1_rest;ctx]; rts:r2@1; gtoks:((#(1_rest))-(#rts))#(1_rest); be:le|hasasg[gtoks]; base:nul; if[be; base:seqe[(r2@0);v;sx[("(opat[@L@;@R@])")]]]; if[~be; base:sx[("opat[";v;";";(r2@0);"]")]]; rest2:rts; pr:pfnops[base;rest2;ctx]; base:pr@0; rest2:pr@1; if[(#rest2)=0; out:(base;rest2); done:1]; if[((#rest2)>0); e:pe[rest2;ctx]; if[be; out:((seqe[(e@0);base;sx[("ap1[@L@;@R@]")]]); e@1)]; if[~be; out:((sx[("ap1[";base;";";(e@0);"]")]); e@1)]; done:1]]]; if[(~done)&((t@0)=`op); opv:t@1; h:opdy[opv]; if[nul~h; h:""]; if[~(h~""); cm:0; if[((#rest)>1); if[iskv[rest@1;`op;`commute]; cm:1]]; rts:$[cm=1; 2_rest; 1_rest]; e:pe[rts;ctx]; if[(le|hasasg[rts])&(cm=1); out:((seqe[(e@0);v;sx[("(";h;"[@R@;@L@])")]]); e@1)]; if[(le|hasasg[rts])&(cm=0); out:((seqe[(e@0);v;sx[("(";h;"[@L@;@R@])")]]); e@1)]; if[~((le|hasasg[rts])); if[cm=1; out:((sx[("(";h;"[";(e@0);";";v;"])")]); e@1)]; if[cm=0; out:((sx[("(";h;"[";v;";";(e@0);"])")]); e@1)]]; done:1]; if[h~""; '"SYNTAX ERROR"]]; if[~done; if[fnstart[rest;ctx]; fr:pfn[rest;ctx]; rts:fr@1; ftoks:((#rest)-(#rts))#rest; e:pe[rts;ctx]; es:e@0; ef:le|hasasg[rts]|hasasg[ftoks]; if[(fr@0)~"zzself"; if[ef; out:((seqe[es;v;sx[("ap2[zzself;@L@;@R@]")]]); e@1)]; if[~ef; out:((sx[("zzd[";v;";";es;"]")]); e@1)]]; if[~((fr@0)~"zzself"); fsrc:fr@0; if[~ef; lc:lowcall2[fsrc;v;es]; if[~nul~lc; out:(lc;e@1)]]; if[nul~out; mf:inld[`$fsrc]; if[ef; out:((seqe[es;v;sx[("ap2[";fsrc;";@L@;@R@]")]]); e@1)]; if[~ef; if[nul~mf; out:((sx[("ap2[";fsrc;";";v;";";es;"]")]); e@1)]; if[~(nul~mf); out:((sx[(mf;"[";v;";";es;"]")]); e@1)]]]]; done:1]; if[~done; '"SYNTAX ERROR"]]]; out}

/ ---------- value parsing (strand) ----------
numvecsrc:{[srcs] hasf:0; i:0; while[i<#srcs; s:srcs@i; if[("." in s)|("e" in s); hasf:1]; i+:1]; out:joins[" ";srcs]; if[hasf>0; o:kv 0#0; i:0; while[i<#srcs; s:srcs@i; if[~(("." in s)|("e" in s)); s:((-1)_s),".0"]; o:o,,s; i+:1]; out:joins[" ";o]]; out}
papp1src:{[a;b] sx[("papp1[";a;";";b;"]")]}
pappnsrc:{[a;b] sx[("pappn[";a;";(";b;")]")]}
pval:{[ts;ctx] r:pprim[ts;ctx]; srcs:,(r@0); rest:r@1; allnum:(((ts@0)@0)=`num); go:1; while[(go)&((#rest)>0); isval:startsval[rest;ctx]; if[isval; if[~(((rest@0)@0)=`num); allnum:0]; r2:pprim[rest;ctx]; srcs:srcs,(,r2@0); rest:r2@1]; if[~isval; go:0]]; if[(#srcs)=1; :((srcs@0); rest)]; if[isp[ts@0;`lp]; if[((#srcs)=2); :((papp1src[(srcs@0);(srcs@1)]); rest)]; :((pappnsrc[(srcs@0);joins[";";1_srcs]]); rest)]; if[allnum; :((numvecsrc srcs); rest)]; ((sx[("(";joins[";";srcs];")")]); rest)}

startsval:{[ts;ctx] t:ts@0; k:t@0; $[(k=`num);1; $[(k=`str);1; $[(k=`quad); qstartsval[ts]; $[(k=`name); $[isfname[t@1;ctx];0;1]; $[(isp[t;`lp]); $[isparenfn[ts;ctx];0;1]; $[(k=`spec); ((iskv[t;`spec;`zilde])|(iskv[t;`spec;`alpha])|(iskv[t;`spec;`omega])); 0]]]]]]}

pixpost:{[src;rest;ctx] go:1; while[(go)&((#rest)>0); if[isp[rest@0;`lb]; br:blk[rest;`lb;`rb]; parts:splitby[br@0;`semi]; isrcs:kv 0#0; j:0; while[j<#parts; if[((#(parts@j))>0); isrcs:isrcs,(,(pe[parts@j;ctx])@0)]; if[((#(parts@j))=0); isrcs:isrcs,(,"nul")]; j+:1]; argstr:"`ax"; j:0; while[j<#isrcs; argstr:argstr,";(",(isrcs@j),")"; j+:1]; src:sx[("ix[";src;";(";argstr;")]")]; rest:br@1]; if[(#rest)=0; go:0]; if[((#rest)>0); if[~isp[rest@0;`lb]; go:0]]]; (src;rest)}
isminint:{[s] zs:$[((4:s)=3); ,s; s]; bs:ic zs; n:#bs; neg:0; i:0; if[n>0; if[(bs@0)=45; neg:1; i:1]]; go:1; while[(i<n)&go; if[(bs@i)=48; i+:1]; if[i<n; if[~((bs@i)=48); go:0]]]; if[neg=0; :0]; if[((n-i)=19); :(ci bs@(i+!19))~"9223372036854775808"]; 0}
ntok:{[t] v:t@1; t4:4:v; s:t@2; $[((t4=2)|(t4=9)); $[((s@0)="."); "0",s; $[((s@0)="-")&(((#s)>1)&((s@1)=".")); "-0",1_s; s]]; ((t4=1)|(t4=8)); $[(isminint s); "0Nj"; s,"j"]; s]}
pprim:{[ts;ctx] t:ts@0; k:t@0; v:t@1; r:nul; if[k=`num; r:((ntok t);1_ts)]; if[k=`str; r:((escs v);1_ts)]; if[k=`name; r:((men v);1_ts)]; if[k=`quad; r:((qsrc v);1_ts)]; if[iskv[t;`spec;`zilde]; r:("emp";1_ts)]; if[iskv[t;`spec;`alpha]; r:((getspec[ctx;`alpha]);1_ts)]; if[iskv[t;`spec;`omega]; r:((getspec[ctx;`omega]);1_ts)]; if[isp[t;`lp]; r:pparenv[ts;ctx]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; pixpost[r@0;r@1;ctx]}

pparenv:{[ts;ctx] br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; e:pe[inner;ctx]; $[(#(e@1))=0; ((sx[("(";(e@0);")")]); rest); '"SYNTAX ERROR"]}

/ ---------- function unit parsing ----------
trainarr:0
ptrainpref:{[ts;ctx] fs:kv 0#0; r:pfn[ts;ctx]; fs:fs,,r@0; rest:r@1; go:1; while[(go)&((#rest)>0); isf:fnstart[rest;ctx]; if[isf; r2:pfn[rest;ctx]; s2:r2@0; ok2:1; if[((#s2)>4)&((5#s2)~"bapb["); ok2:0]; if[ok2=1; fs:fs,,s2; rest:r2@1]; if[ok2=0; go:0]]; if[~isf; took:0; if[trainarr=1; if[startsval[rest;ctx]; pv:pval[rest;ctx]; if[((#(pv@1))>0); if[fnstart[pv@1;ctx]; fs:fs,,sx[("constfn[(";(pv@0);")]")]; rest:pv@1; took:1]]]]; if[took=0; go:0]]]; (fs;rest)}
ptrainv:{[ts;ctx] pv:pval[ts;ctx]; asrc:pv@0; rest0:pv@1; fs:kv 0#0; rest:rest0; done:0; if[(#rest0)>1; if[iskv[rest0@0;`op;`jot]; if[~iskv[rest0@1;`op;`dot]; if[fnstart[1_rest0;ctx]; r2:pfoperand[1_rest0;ctx]; fs:,(sx[("opbindl[";(r2@0);";";asrc;"]")]); rest:r2@1; if[(#rest)>0; if[fnstart[rest;ctx]; r3:ptrainpref[rest;ctx]; fs:fs,r3@0; rest:r3@1]]; done:1]]]];
if[done=0; if[((#rest0)>0)&iskv[rest0@0;`op;`at]; r2:pfoperand[1_rest0;ctx]; fs:,(sx[("opat[";asrc;";";(r2@0);"]")]); rest:r2@1; if[(#rest)>0; if[fnstart[rest;ctx]; r3:ptrainpref[rest;ctx]; fs:fs,r3@0; rest:r3@1]]; done:1]];
if[done=0; if[~fnstart[rest0;ctx]; '"SYNTAX ERROR"]; r2:ptrainpref[rest0;ctx]; f2:r2@0; fs:(,sx[("constfn[";asrc;"]")]),f2; rest:r2@1; if[~((#f2)=2); '"SYNTAX ERROR"]]; (fs;rest)}
ptrain0:{[ts;ctx] fs:kv 0#0; rest:ts; if[fnstart[ts;ctx]; r:ptrainpref[ts;ctx]; fs:r@0; rest:r@1]; if[~fnstart[ts;ctx]; r:ptrainv[ts;ctx]; fs:r@0; rest:r@1]; $[(#fs)=1; (fs@0;rest); ((sx[("tralist[(";joins[";";fs];")]")]);rest)]}
ptrain:{[ts;ctx] old:trainarr; trainarr::1; r:@[{ptrain0[x@0;x@1]};(ts;ctx);:]; trainarr::old; $[(r@0)=1; ' (r@1); r@1]}
pfn:{[ts;ctx] r:pfnbase[ts;ctx]; pfnops[r@0;r@1;ctx]}

pfnbase:{[ts;ctx] t:ts@0; k:t@0; v:t@1; r:nul; if[k=`fn; r:(("f",$v);1_ts)]; if[(k=`op); bv:opbare[t@1]; if[~(nul~bv); r:(bv;1_ts)]]; if[iskv[t;`spec;`nabla]; r:((getspec[ctx;`nabla]);1_ts)]; if[iskv[t;`spec;`alphaop]; r:("f";1_ts)]; if[iskv[t;`spec;`omegaop]; r:("g";1_ts)]; if[iskv[t;`spec;`nablaop]; r:("oop";1_ts)]; if[iskv[t;`op;`jot]; if[((#ts)>1); if[iskv[ts@1;`op;`dot]; r:obase[ts;ctx]]]]; if[k=`name; if[isfname[v;ctx]; r:((men v);1_ts)]]; if[k=`quad; if[lkg[qlnm v]; r:((qsrc v);1_ts)]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[isp[t;`lp]; r:pfparen[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; r}

obase:{[ts;ctx] r2:pfoperand[2_ts;ctx]; ((sx[("opouter[";(r2@0);"]")]); r2@1)}

pfparen:{[ts;ctx] br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; r:ptrain[inner;ctx]; $[(#(r@1))=0; ((r@0); rest); '"SYNTAX ERROR"]}

pfnops:{[base;rest;ctx] go:1; while[(go)&((#rest)>0); t:rest@0; k:t@0; done:0; if[(~done)&(k=`op); oe:opreg[t@1]; if[~(nul~oe); om:oe[`m]; oc:oe[`c]; if[om~`post; base:sx[(oc;"[";base;"]")]; rest:1_rest; done:1]; if[om~`arg; r2:pfopr[1_rest;ctx]; base:sx[(oc;"[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[om~`jot; if[(#rest)>1; if[fnstart[1_rest;ctx]; r2:pfoperand[1_rest;ctx]; base:sx[("opcompose[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[~done; if[~iskv[rest@1;`op;`dot]; r2:poprim[1_rest;ctx]; base:sx[("opbindr[";base;";";(r2@0);"]")]; rest:r2@1; done:1]]]; if[~done; '"SYNTAX ERROR"]; done:1]]]; if[(~done)&isp[t;`lc]&(isdop[rest;ctx]); opd:blk[rest;`lc;`rc]; dy:scanhas[opd@0;`omegaop]; dopsrc:dfnmake[opd@0;ctx;1]; if[dy; r2:pfoperand[opd@1;ctx]; base:sx[("doprun[";dopsrc;";";base;";";(r2@0);"]")]; rest:r2@1]; if[~dy; base:sx[("doprun[";dopsrc;";";base;";nopair]")]; rest:opd@1]; done:1]; if[(~done)&(k=`name); if[lkgop[men t@1]; gv:lkgv[men t@1]; dar:$[((4:gv)=0)&((#gv)>2); gv@2; 2]; if[dar=2; r2:pfoperand[1_rest;ctx]; base:sx[("doprun[";men t@1;";";base;";";(r2@0);"]")]; rest:r2@1]; if[dar=1; base:sx[("doprun[";men t@1;";";base;";nopair]")]; rest:1_rest]; done:1]]; if[(~done)&isp[t;`lb]; br:blk[rest;`lb;`rb]; rest2:br@1; if[(#rest2)=0; base:bapb[base;br@0;ctx]; rest:rest2; done:1]; if[(#rest2)>0; ax:paxis[br@0;ctx]; base:sx[("opaxis[";base;";";ax;"]")]; rest:rest2; done:1]]; if[~done; go:0]]; (base;rest)}

isdop:{[ts;ctx] r:0; if[((#ts)>0); if[isp[ts@0;`lc]; br:blk[ts;`lc;`rc]; r:scanhas[br@0;`alphaop]|scanhas[br@0;`omegaop]]]; r}

poprim:{[ts;ctx] $[((ts@0)@0)=`num; pnums[ts;ctx]; pprim[ts;ctx]]}
pnums:{[ts;ctx] srcs:kv 0#0; rest:ts; go:1; while[(go)&((#rest)>0); t:rest@0; if[(t@0)=`num; srcs:srcs,(,(ntok t)); rest:1_rest]; if[~((t@0)=`num); go:0]]; $[((#srcs)=1); ((srcs@0);rest); ((sx[("(";joins[";";srcs];")")]);rest)]}
pfoperand:{[ts;ctx] $[(#ts)=0; '"SYNTAX ERROR"; 0]; $[fnstart[ts;ctx]; pfn[ts;ctx]; poprim[ts;ctx]]}
pfopr:{[ts;ctx] $[(#ts)=0; '"SYNTAX ERROR"; 0]; $[fnstart[ts;ctx]; pfnbase[ts;ctx]; poprim[ts;ctx]]}

bapb:{[base;inner;ctx] parts:splitby[inner;`semi]; srcs:kv 0#0; i:0; while[i<#parts; srcs:srcs,,\,(pe[parts@i;ctx])@0; i+:1]; sx[("bap[";base;";(";joins[";";srcs];")]")]}

paxis:{[inner;ctx] (pe[inner;ctx])@0}

fnumtxt:{[s] s:$[((4:s)=3); ,s; s]; $[((#s)>0)&((ic s@0)=45); "¯",1_s; s]}
tokstr:{[t] k:t@0; v:t@1; r:""; if[k=`num; r:fnumtxt[t@2]]; if[k=`str; r:"'",(ssr[cvec v;"'";"''"]),"'"]; if[k=`name; r:cvec v]; if[k=`quad; r:"⎕",cvec v]; if[(k=`fn)|(k=`op)|(k=`spec)|(k=`punct); r:dfnglyph[v]; if[nul~r; r:$v]]; r}
wordt:{[t] k:t@0; (k=`num)|(k=`str)|(k=`name)|(k=`quad)}
dfntxt:{[id] ts:dfninner@id; n:#ts; o:""; prev:nul; i:0; while[i<n; t:ts@i; s:tokstr t; if[~(nul~prev); if[(wordt prev)&wordt t; o:o," "]; if[(prev@0)=`punct; if[(prev@1)=`diamond; o:o," "]]; if[(t@0)=`punct; if[(t@1)=`diamond; o:o," "]]]; o:o,s; prev:t; i+:1]; "{",o,"}"}
cltxt:{[ts] n:#ts; o:""; prev:nul; i:0; while[i<n; t:ts@i; s:tokstr t; if[~(nul~prev); if[(wordt prev)&wordt t; o:o," "]; if[(prev@0)=`punct; if[(prev@1)=`diamond; o:o," "]]; if[(t@0)=`punct; if[(t@1)=`diamond; o:o," "]]]; o:o,s; prev:t; i+:1]; o}
fnidscan:{[src;m] p:ss[src;m]; if[((#p)=0); :-1]; bs:ic src; i:(p@0)+#m; n:#bs; v:0; go:1; while[(i<n)&go; b:bs@i; if[(b>47)&(b<58); v:(v*10)+(b-48); i+:1]; if[~((b>47)&(b<58)); go:0]]; v}
/ tag >= 0 is the dfn id. tag <= -2 marks a nested wrapper (id = -2-tag)
/ whose body closes over outer locals and must run inside that wrapper.
isinta:{[x] t:4:x; (t=1)|(t=8)}
dfntag:{[x] h:0; n:-1; if[isfn x; if[(#x)>2; if[isinta x@2; h:1; n:x@2]]]; if[h=0; if[((4:x)=0)&((#x)>3); if[((x@0)~`dop); if[isinta x@3; h:1; n:x@3]]]]; n}
fnidof:{[x] n:dfntag x; $[~(n<0); n; $[n<(-1); (-2)-n; -1]]}
fncap:{[x] (dfntag x)<(-1)}

/ ---------- dfn compilation ----------
scanhas:{[ts;sym] d:0; i:0; n:#ts; hit:0; while[i<n; t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; d-:1]; if[d=0; if[(t@0)=`spec; if[(t@1)=sym; hit:1]]]; i+:1]; hit}

pdfnpair:{[ts;ctx] br:blk[ts;`lc;`rc]; inner:br@0; rest:br@1; ((sx[("(";dfnmake[inner;ctx;0];")")]); rest)}

/ op=0: function dfn -> (monadic; dyadic; tag)
/ op=1: operator dfn -> (`dop;lambda;arity;tag)
dfl:0
valmode:0
dfninner:()
dfnctx:()
dfnisop:()
dfnar:()
dfnep:()
dfnval:()
dfnouter:()
dfnsrc:()
elcur:0
dfnstack:()
dfnwarnids:()
frpush:{[v] dfnstack::dfnstack,,v; 0j}
frpop:{[] if[((#dfnstack)>0); dfnstack::(-1)_dfnstack]; 0j}
dfnwarnseen:{[id] i:0; r:0; while[i<#dfnwarnids; if[(dfnwarnids@i)=id; r:1]; i+:1]; r}
dfnwarn:{[]
  if[~(nul~getenv "GKAPL_NOWARN_DFN"); :0];
  if[dfnwarnseen[cdid]=1; :0];
  dfnwarnids::dfnwarnids,,cdid;
  senderr (erloc,"warning: unreachable dfn clause after committing expression; assign side effects to a temporary (e.g. z←⎕sleep 100); set GKAPL_NOWARN_DFN=1 to silence");
  0}
cdid:0
mkcl:{[i] sx[("elcur::";($(((cdid+1)*10000)+(i+1))))]}
outerframes:{[] o:(); i:0; while[i<#sst; fr:sst@i; if[(fr@0)=0; o:o,,(fr@0;fr@1)]; i+:1]; o}
dfnreg:{[inner;ctx;isop;ar] id:#dfninner; dfninner::dfninner,,inner; dfnctx::dfnctx,,ctx; dfnisop::dfnisop,,isop; dfnar::dfnar,,ar; dfnep::dfnep,,-1j; dfnval::dfnval,,nul; dfnouter::dfnouter,,outerframes[]; dfnsrc::dfnsrc,,nul; id}
dfnrestore:{[n] dfninner::n#dfninner; dfnctx::n#dfnctx; dfnisop::n#dfnisop; dfnar::n#dfnar; dfnep::n#dfnep; dfnval::n#dfnval; dfnouter::n#dfnouter; dfnsrc::n#dfnsrc; 1}
dfnsrcgen:{[id] old:cdid; cdid::id; r:@[{pdfnstart[dfninner@id;dfnctx@id;0]};0;:]; cdid::old; if[(r@0)=1; ' (r@1)]; r@1}
dfnsrcon:{[id]
  if[(dfnep@id)=gz; :dfnsrc@id];
  zzold:#sst; zzof:dfnouter@id; zzi:0; while[zzi<#zzof; sst::sst,,zzof@zzi; zzi+:1];
  zzr:@[{[q] dfnsrcgen[q]};id;:];
  sst::zzold#sst;
  if[(zzr@0)=1; ' (zzr@1)];
  zzsrc:zzr@1;
  dfnsrc::@[dfnsrc;id;:;zzsrc];
  dfnep::@[dfnep;id;:;gz];
  zzsrc}
dfnmake:{[inner;ctx;op]
  isop:$[(op=1)|(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]);1;0];
  ar:$[scanhas[inner;`omegaop];2;1];
  id:dfnreg[inner;ctx;isop;ar];
  oldvm:valmode; valmode::1;
  r:@[{dfnsrcgen[x]};id;:];
  valmode::oldvm;
  dfnrestore[id+1];
  if[(r@0)=1; ' (r@1)];
  if[valmode=1; :"0j"];
  tag:$[dfl=0; $id; $((-2)-id)];
  if[dfl=0;
    if[isop; :sx[("(`dop;{[f;g] dfndopcall[";($id);";f;g]};";($ar);";";tag;")")]];
    :sx[("({[x] dfncallm[";($id);";x]};{[x;y] dfncalld[";($id);";x;y]};";tag;")")]];
  if[isop; :sx[("(`dop;{[f;g] zzov:elcur; zzpf:frpush[zzov]; zzds:dfnsrcon[";($id);"]; zzdf:. zzds; zzrv:(zzdf@1)[f;g]; zzpf:frpop[]; elcur::zzov; zzrv};";($ar);";";tag;")")]];
  sx[("({[x] zzov:elcur; zzpf:frpush[zzov]; zzds:dfnsrcon[";($id);"]; zzdf:. zzds; zzrv:(zzdf@0)[x]; zzpf:frpop[]; elcur::zzov; zzrv};{[x;y] zzov:elcur; zzpf:frpush[zzov]; zzds:dfnsrcon[";($id);"]; zzdf:. zzds; zzrv:(zzdf@1)[x;y]; zzpf:frpop[]; elcur::zzov; zzrv};";tag;")")]}
dfnbuild:{[id]
  if[(dfnep@id)=gz; :dfnval@id];
  zzv:. dfnsrcgen[id];
  dfnval::@[dfnval;id;:;zzv];
  dfnep::@[dfnep;id;:;gz];
  zzv}
dfncallm:{[id;x] old:elcur; zzv:dfnbuild[id]; zzp:frpush[old]; r:call1[zzv@0;x]; zzp:frpop[]; elcur::old; r}
dfncalld:{[id;x;y] old:elcur; zzv:dfnbuild[id]; zzp:frpush[old]; r:call2[zzv@1;x;y]; zzp:frpop[]; elcur::old; r}
dfndopcall:{[id;f;g] old:elcur; zzv:dfnbuild[id]; zzp:frpush[old]; r:call2[zzv@1;f;g]; zzp:frpop[]; elcur::old; r}
/ Every dfn compilation pushes a top=0 scope frame, so a plain assignment
/ inside a dfn emits local `:`. Modified assignment emits `::` only when this
/ dfn does not plain-assign the name and no enclosing frame has it. gk cannot
/ update a captured local, so a recursive call still cannot overwrite a
/ caller's local when the right-hand side is evaluated first.
pdfnstart:{[inner;ctx;op] scopush[0]; dfl::dfl+1; r:@[{pdfncore[inner;ctx;op]};0;:]; dfl::dfl-1; scopop[]; $[((r@0)=1); ' (r@1); r@1]}
pdfncore:{[inner;ctx;op] $[op=1; pdfndop[inner;ctx]; $[(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]); pdfndop[inner;ctx]; pdfndplain[inner;ctx]]]}

pdfndplain:{[inner;ctx] if[valmode=1; cdd:setspec[ctx;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; cdd:setspec[cdd;`nabla;"zzself"]; pdfnbody[inner;cdd;1]; :""]; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; cdm:setspec[ctx;`omega;"x"]; cdd:setspec[ctx;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; cdd:setspec[cdd;`nabla;"zzself"]; cdm:setspec[cdm;`nabla;"zzself"]; mbody:$[(halpha)&(~had); sx[("'";escs "VALUE ERROR")]; pdfnbody[inner;cdm;0]]; dbody:pdfnbody[inner;cdd;1]; msrc:sx[("{[x]";mbody;"}")]; dsrc:sx[("{[x;y]";dbody;"}")]; $[hnabla; sx[("({zzm0:";msrc;"; zzd0:";dsrc;"; zzm:{[x] zzov:elcur; zzpf:frpush[zzov]; zzrv:zzm0[x]; zzpf:frpop[]; elcur::zzov; zzrv}; zzd:{[x;y] zzov:elcur; zzpf:frpush[zzov]; zzrv:zzd0[x;y]; zzpf:frpop[]; elcur::zzov; zzrv}; zzself:(zzm;zzd); zzself} 0)")]; sx[("(";msrc;";";dsrc;")")]]}

pdfndop:{[inner;ctx] if[valmode=1; base:setspec[ctx;`alphaop;"f"]; base:setspec[base;`omegaop;"g"]; base:setspec[base;`nabla;"self"]; base:setspec[base;`omega;"y"]; base:setspec[base;`alpha;"x"]; pdfnbody[inner;base;1]; :""]; ar:1+$[scanhas[inner;`omegaop];1;0]; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; base:setspec[ctx;`alphaop;"f"]; base:setspec[base;`omegaop;"g"]; base:setspec[base;`nabla;"self"]; cdm:setspec[base;`omega;"x"]; cdd:setspec[base;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; mbody:$[(halpha)&(~had); sx[("'";escs "VALUE ERROR")]; pdfnbody[inner;cdm;0]]; dbody:pdfnbody[inner;cdd;1]; msrc:sx[("{[x]";mbody;"}")]; dsrc:sx[("{[x;y]";dbody;"}")]; oplam:$[hnabla; sx[("{[f;g] self:(0;0); m:";msrc;"; d:";dsrc;"; self[0]:m; self[1]:d; (m;d)}")]; sx[("{[f;g] m:";msrc;"; d:";dsrc;"; (m;d)}")]]; sx[("(`dop;";oplam;";";$ar;")")]}

/ compile one plain statement; returns source string (rest must be empty)
pstmt:{[ts;ctx] stmtix::1; r:$[assignstart[ts;ctx]; passignany[ts;ctx]; pe[ts;ctx]]; stmtix::0; $[(#(r@1))=0; r@0; '"SYNTAX ERROR"]}

/ ---- branch arrow / labels in dfn bodies ----
isarrow:{[cl] $[((#cl)>0); isp[cl@0;`arrow]; 0]}
labprefix:{[cl] r:nul; if[(#cl)>1; if[(((cl@0)@0)=`name); if[isp[cl@1;`colon]; r:`$qlc (cl@0)@1]]]; r}
labcl:{[cl;ctx;tg] nm:labprefix cl; if[nul~nm; :0]; if[(#cl)=2; :1]; if[~(nul~tg[nm]); :1]; rest:2_ cl; if[(#rest)>0; if[isp[rest@0;`arrow]; :1]]; if[(#rest)>1; if[assignstart[rest;ctx]; :1]]; 0}
islabcl:{[cl] $[((#cl)=2); ((~(nul~labprefix cl))&1); 0]}
hasbranch:{[cls;ctx] tg:arrowtargs cls; r:0; i:0; while[i<#cls; cl:cls@i; if[~((nul~labprefix cl)); if[labcl[cl;ctx;tg]; r:1]]; j:0; while[j<#cl; if[isp[cl@j;`arrow]; r:1]; j+:1]; i+:1]; r}
arrowslash:{[ts] n:#ts; d:0; idx:-1; i:0; while[i<n; t:ts@i; if[(d=0)&(idx<0)&iskv[t;`op;`slash]; idx:i]; if[isp[t;`lp]|isp[t;`lb]|isp[t;`lc]; d+:1]; if[isp[t;`rp]|isp[t;`rb]|isp[t;`rc]; d-:1]; i+:1]; idx}
arrowtargs:{[cls] tg:.(); i:0; while[i<#cls; cl:cls@i; j:0; while[j<#cl; if[isp[cl@j;`arrow]; rest:(j+1)_cl; si:arrowslash rest; tt:$[si<0; rest; (si+1)_rest]; if[(#tt)>0; if[((tt@0)@0)=`name; tg[`$qlc (tt@0)@1]:1]]]; j+:1]; i+:1]; tg}
arrtarget:{[tt;labs]
  if[(#tt)=0; :-1];
  t:tt@0;
  if[(t@0)=`num; if[(t@1)=0; :-1]; '"SYNTAX ERROR"];
  if[(t@0)=`name; k:`$qlc t@1; v:labs[k]; if[nul~v; '"VALUE ERROR"]; :v];
  '"SYNTAX ERROR"}
parrowt:{[tid;idx;nxt;cs;has] $[has=0; sx[("if[zzbp=";($idx);";zzbp:";($tid);"]")]; sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbc:gcond[";cs;"];if[zzbc;zzbp:";($tid);"];if[~zzbc;zzbp:";($nxt);"]]")]]}
parrow:{[cl;idx;labs;ctx;nxt]
  rest:1_cl;
  si:arrowslash[rest];
  cond:kv 0#0; tt:kv 0#0; hasc:0;
  if[si<0; tt:rest];
  if[~(si<0); cond:si#rest; tt:(si+1)_rest; hasc:1];
  tid:arrtarget[tt;labs];
  cs:$[(hasc=1); (pe[cond;ctx])@0; ""];
  parrowt[tid;idx;nxt;cs;hasc]}
pbranchcl:{[cl;idx;labs;ctx;dy]
  nxt:idx+1;
  if[islabcl cl; :sx[("if[zzbp=";($idx);";zzbp:";($nxt);"]")]];
  if[isarrow cl; :parrow[cl;idx;labs;ctx;nxt]];
  isa:assignstart[cl;ctx];
  if[isa; src:pstmt[cl;ctx]; :sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbr:";src;";zzbp:";($nxt);"]")]];
  parts:splitby[cl;`colon];
  if[(#parts)>1;
    c0:pe[parts@0;ctx];
    vpart:parts@1;
    if[isarrow[vpart];
      vrest:1_vpart; s2:arrowslash[vrest]; cond:kv 0#0; tt:kv 0#0; hasc:0;
      if[s2<0; tt:vrest];
      if[~(s2<0); cond:s2#vrest; tt:(s2+1)_vrest; hasc:1];
      tid:arrtarget[tt;labs];
      if[hasc=0;
        q0:sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbc:gcond[";(c0@0);"];if[zzbc;zzbp:";($tid);"];if[~zzbc;zzbp:";($nxt);"]]")];
        :q0];
      c2:pe[cond;ctx];
      q1:sx[("if[zzbp=";($idx);";";(mkcl idx);";if[gcond[";(c0@0);"];if[gcond[";(c2@0);"];zzbp:";($tid);"];if[~gcond[";(c2@0);"];zzbp:";($nxt);"]];if[~gcond[";(c0@0);"];zzbp:";($nxt);"]]")];
      :q1];
    v0:pe[parts@1;ctx];
    q2:sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbc:gcond[";(c0@0);"];if[zzbc;zzbr:";(v0@0);";zzbp:-1];if[~zzbc;zzbp:";($nxt);"]]")];
    :q2];
  src:pstmt[cl;ctx];
  sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbr:";src;";zzbp:-1]")]}
pdfnbranch:{[inner;ctx;dy] cls:splitcls inner; n:#cls; tg:arrowtargs cls; labs:.(); strp:kv(n#0); labonly:kv(n#0); i:0;
  while[i<n;
    cl:cls@i; cl2:cl; lbl:0; go:1;
    while[go;
      nm:labprefix cl2;
      if[nul~nm; go:0];
      if[~(nul~nm);
        ok:labcl[cl2;ctx;tg];
        if[ok; lbl:1; labs[nm]:i; cl2:2_ cl2];
        if[~ok; go:0]
      ]
    ];
    strp[i]:cl2; labonly[i]:(lbl=1)&((#cl2)=0);
    i+:1];
  init:""; ctx2:ctx; i:0;
  while[i<n;
    cl:cls@i;
    if[aldefstart[cl]; if[dy=0; r0:adbind[cl;ctx]; init:$[((#init)=0); r0; sx[(init,";";r0)]]; ctx2:setspec[ctx2;`alpha;"ad"]]];
    i+:1];
  stmts:kv 0#0; i:0;
  while[i<n;
    cl:strp@i; corig:cls@i; nx:i+1;
    if[labonly@i; src:sx[("if[zzbp=";($i);";zzbp:";($nx);"]")]];
    if[~labonly@i; if[aldefstart[corig]; src:sx[("if[zzbp=";($i);";zzbp:";($nx);"]")]]];
    if[~labonly@i; if[~aldefstart[corig]; src:pbranchcl[cl;i;labs;ctx2;dy]]];
    stmts:stmts,,src;
    i+:1];
  rinit:$[dy=1;"y";"x"];
  head:sx[("zzbp:0;zzbr:";rinit;";")];
  if[((#init)>0); head:sx[(head;init;";")]];
  joins["";(head;"while[~(zzbp<0);";joins[";";stmts];"];zzbr")]}


/ compile dfn body (clauses separated by diamond/newline)
/ dy=0 monadic body, dy=1 dyadic body. Standard dfn order: assignments and
/ guards interleave; the first unguarded expression returns immediately.
/ ⍺←expr binds the default left argument only in the monadic body.
aldefstart:{[ts] $[((#ts)>1); iskv[ts@0;`spec;`alpha]&isp[ts@1;`assign]; 0]}
splitcls:{[inner] cls0:splitby[inner;`diamond]; cls:kv 0#0; i:0; while[i<#cls0; if[((#(cls0@i))>0); cls:cls,,cls0@i]; i+:1]; cls}
hasaldef:{[cls] r:0; i:0; while[i<#cls; if[aldefstart[cls@i]; r:1]; i+:1]; r}
adbind:{[cl;ctx] r:pe[2_cl;ctx]; $[((#(r@1))=0); sx[("(ad:";(r@0);")")]; '"SYNTAX ERROR"]}
pgrd:{[parts;ctx] c0:pe[parts@0;ctx]; $[((#(c0@1))=0); 0; '"SYNTAX ERROR"]; v0:pe[parts@1;ctx]; $[((#(v0@1))=0); 0; '"SYNTAX ERROR"]; sx[("if[gcond[";(c0@0);"]; :";(v0@0);"]")]}
prelocf:{[cls] i:0; n:#cls; while[i<n; cl:cls@i; if[((#cl)>2); if[((((cl@0)@0)=`name)); if[isp[cl@1;`assign]; if[isp[cl@2;`lc]; putlv[(cl@0)@1;`fn]]]]]; i+:1]; 1}
pdfnbody:{[inner;ctx;dy] cls:splitcls inner; prelocf cls; n:#cls; $[(n=0); "0j"; $[hasbranch[cls;ctx]; pdfnbranch[inner;ctx;dy]; pdfnwalk[cls;n;ctx;dy]]]}
pdfnwalk:{[cls;n;ctx;dy] st:kv 0#0; res:""; hasg:0; lastok:0; go:1; i:0; while[(i<n)&go; cl:cls@i; parts:splitby[cl;`colon]; ad:aldefstart[cl]; mk:mkcl i; if[go&ad; if[dy=0; src:adbind[cl;ctx]; st:st,,mk; st:st,,src; lastok:1; ctx:setspec[ctx;`alpha;"ad"]]; if[dy=1; tmp:adbind[cl;ctx]]; i+:1]; if[go&(~ad); isa:assignstart[cl;ctx]; if[isa; src:pstmt[cl;ctx]; st:st,,mk; st:st,,src; lastok:1; i+:1]; if[~isa; if[(#parts)>1; src:pgrd[parts;ctx]; st:st,,mk; st:st,,src; hasg:1; lastok:0; i+:1]; if[(#parts)=1; st:st,,mk; res:pstmt[cl;ctx]; if[(i+1)<n; zzww:dfnwarn[]]; go:0; i+:1]]]]; if[go; if[hasg&(~lastok); res:sx[("'";escs "DOMAIN ERROR")]]; if[~((hasg)&(~lastok)); if[(#st)>0; res:st@((#st)-1); st:(-1)_st]; if[(#st)=0; if[res~""; res:"0j"]]]]; out:res; if[(#st)>0; out:sx[((joins[";";st]);";";res)]]; out}
