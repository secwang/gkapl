/ gkapl database core: q/kdb-style table operations in its own gkapldb namespace.
/ Tables are gk dictionaries (column name -> typed column vector).
/ All identifiers are lowercase kstyle names (gk has no underscore identifiers).
cvec::{[x] $[((4:x)=3); ,x; x]}
emp::kv[0#0]
appendl::{[l;x] l,,x}
cnt::{[v] #v}
wherev::{[v] &v}
allv::{[v] &/v}
atv::{[v;i] v@i}
bcast::{[n;v] $[isat[v]; n#v; v]}
firstofl::{[v] $[isat[v]; v; *v]}
esym::0#`a
tcols::{[t;ks] tcolsgo[t;ks;emp;0]}
tcolsgo::{[t;ks;cols;i] $[i=#ks; cols; tcolsgo[t;ks;appendl[cols;t[ks@i]];i+1]]}
encgo::{[ns;out;i] $[i=#ns; out; encgo[ns;appendl[out;encnm[ns@i]];i+1]]}
encnames::{[ns] encgo[ns;esym;0]}
extcol::{[c;idx] (c,defsc[c])@idx}
excols::{[t;ks;idx] excolsgo[t;ks;idx;emp;0]}
excolsgo::{[t;ks;idx;cols;i] $[i=#ks; cols; excolsgo[t;ks;idx;appendl[cols;extcol[t[ks@i];idx]];i+1]]}


lc::{[s] bs:0j+ic cvec s; o:""; i:0; n:#bs; while[i<n; b:bs@i; if[(b>64)&(b<91); b-:32]; o:o,bmap[b]; i+:1]; o}
bmap::ci !256
hexd::"0123456789abcdef"
hexv::{[b] $[((b>47)&(b<58)); b-48; b-87]}
shq::{[s] "'",ssr[s;"'";"'\\''"],"'"}
jl::{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
inlist::{[x;xs] x in xs}
isat::{[x] ((4:x)>0)}
isnone::{[x] $[(4:x)=6;1; $[((4:x)=0)|((4:x)<0); ((#x)=0); 0]]}
issym::{[x] ((4:x)=4)}

/ ---- identifier encoding (gk dict keys are alphanumeric only) ----
encnm::{[x] t:4:x; s:$[((t=4)|(t=(-4))); $x; $[((t=3)|(t=(-3))); cvec x; x]]; ck:`$s; vz:nmc[ck]; if[~(nul~vz); :vz]; bs:0j+ic cvec s; n:#bs; okall:1; i:0; while[i<n; b:bs@i; ok:(((b>96)&(b<123))|((b>47)&(b<58))); if[i=0; ok:((b>96)&(b<123))]; if[~ok; okall:0]; i+:1]; if[okall; v:`$s; nmc::@[nmc;ck;:;v]; :v]; s:lc[s]; bs:0j+ic cvec s; n:#bs; o:""; i:0; while[i<n; b:bs@i; ok:(((b>96)&(b<123))|((b>47)&(b<58))); if[i=0; ok:((b>96)&(b<123))]; if[ok; o:o,bmap[b]]; if[~ok; o:o,"X",(hexd@(b div 16)),(hexd@(b-16*(b div 16)))]; i+:1]; v:`$o; nmc::@[nmc;ck;:;v]; v}
decnm::{[k] s:$[((4:k)=4)|((4:k)=(-4)); $k; k]; bs:0j+ic cvec s; n:#bs; o:""; i:0; while[i<n; b:bs@i; if[b=88; if[(i+2)<n; h:0j+hexv[bs@(i+1)]; l:0j+hexv[bs@(i+2)]; o:o,bmap[0j+((16*h)+l)]; i+:2]; if[~((i+2)<n); o:o,"X"]]; if[~(b=88); o:o,bmap[b]]; i+:1]; o}
decsym::{[k] `$decnm[k]}
declist::{[ks] o:0#`a; i:0; while[i<#ks; o:o,decsym[ks@i]; i+:1]; o}

/ ---- table registry ----
tbls::.()
nmc::.()
tabs::{[] declist[!tbls]}
has::{[nm] inlist[encnm[nm];!tbls]}
get::{[nm] k:encnm[nm]; if[~(inlist[k;!tbls]); '"GDB NO SUCH TABLE"]; tbls[k]}
set::{[nm;t] tbls::@[tbls;encnm[nm];:;t]; t}
dtab::{[nm] k:encnm[nm]; if[~(inlist[k;!tbls]); '"GDB NO SUCH TABLE"]; t:tbls[k]; ks:!tbls; vls:tbls[]; nk:0#`a; nv:kv 0#0; i:0; while[i<#ks; if[~((ks@i)~k); nk:nk,,ks@i; nv:nv,,vls@i]; i+:1]; tbls::mk[nk;nv]; t}

/ ---- table primitives ----
mk::{[ks;vls] .+(ks;vls)}
mkcolsk::{[ks] t:4:ks; l:$[((t=3)|(t=(-3))|(t=4)); ,ks; ks]; o:0#`a; i:0; while[i<#l; o:o,,encnm[l@i]; i+:1]; o}
cols::{[t] declist[ckeys[t]]}
nrows::{[t] nrows1[t;ckeys[t]]}
nrows1::{[t;ks] $[(#ks)=0; 0; #(t[ks@0])]}
firstrow::{[t] firstrowgo[ckeys[t];t;emp;0]}
firstrowgo::{[ks;t;o;i] $[i=#ks; 0.0+o; firstrowgo[ks;t;appendl[o;firstval[t[ks@i]]];i+1]]}
firstval::{[c] $[(#c)>0; c@0; defsc[c]]}

atcol::{[t;c] t[encnm[c]]}
putcol::{[t;c;v] @[t;encnm[c];:;v]}
putraw::{[d;k;v] @[d;k;:;v]}
getraw::{[k] if[~(inlist[k;!tbls]); '"GDB NO SUCH TABLE"]; tbls[k]}
mkey::`zzmeta
ckeys::{[t] ((!t)@&~((!t)=mkey))}
schof::{[t] if[inlist[mkey;!t]; :t[mkey]]; .()}
hasty::{[t] ((#(!schof[t]))>0)}
tyof::{[t;ck] tyof1[schof[t];ck]}
tyof1::{[sc;ck] $[inlist[ck;!sc]; sc[ck]; `]}
withsch::{[t;sc] $[((#(!sc))=0); t; @[t;mkey;:;sc]]}
tycol::{[t;ck] tycol1[tyof[t;ck];t;ck]}
tycol1::{[ty;t;ck] $[(ty~`); ctype[t[ck]]; ty]}
stripmeta::{[t] if[~inlist[mkey;!t]; :t]; o:.(); ks:ckeys[t]; i:0; while[i<#ks; o:putraw[o;ks@i;t[ks@i]]; i+:1]; o}
tystd::{[x] s:lc[cvec $[((4:x)=4); $x; x]]; $[inlist[s;(cvec "date";cvec "d")]; `d; $[inlist[s;(cvec "time";cvec "t")]; `t; $[inlist[s;(cvec "timestamp";cvec "ts";cvec "p")]; `p; $[inlist[s;(cvec "int";cvec "i")]; `i; $[inlist[s;(cvec "float";cvec "f")]; `f; $[inlist[s;(cvec "sym";cvec "symbol";cvec "s")]; `s; `i]]]]]]}
castty::{[ty;v] $[(ty=`d); date[v]; $[(ty=`t); time[v]; $[(ty=`p); ts[v]; $[(ty=`i); toi[v]; $[(ty=`f); tof[v]; $[(ty=`s); tos[v]; v]]]]]]}
coercety::{[ty;v] t:4:v; $[((t=3)|(t=(-3))); $[(ty=`d); date[v]; $[(ty=`t); time[v]; $[(ty=`p); ts[v]; v]]]; $[(t=0); {coercety[ty;x]}'v; $[(ty=`i); toi[v]; $[(ty=`f); tof[v]; $[(ty=`s); tos[v]; v]]]]]}
mkty::{[ks;tys;vls] ks2:0#`a; sc:.(); vals:kv 0#0; i:0; while[i<#ks; ck:encnm[ks@i]; ty:tystd[tys@i]; ks2:ks2,,ck; sc:putraw[sc;ck;ty]; vals:vals,,castty[ty;vls@i]; i+:1]; withsch[mk[ks2;vals];sc]}
emptyty::{[ks;tys] ks2:0#`a; sc:.(); vals:kv 0#0; i:0; while[i<#ks; ck:encnm[ks@i]; ty:tystd[tys@i]; ks2:ks2,,ck; sc:putraw[sc;ck;ty]; emp:$[(ty=`i);0#0j;$[(ty=`f);0#0.0;$[(ty=`t);0#0j;$[(ty=`d);0#0j;$[(ty=`p);0#0j;0#`a]]]]]; vals:vals,,emp; i+:1]; withsch[mk[ks2;vals];sc]}
setraw::{[k;t] tbls::@[tbls;k;:;t]; t}
slice::{[t;idx] slicen[nrows[t];t;idx]}
slicen::{[n;t;idx] $[(n=0); t; $[((#idx)=n); $[(&/(idx=!n)); t; slicen0[t;idx]]; slicen0[t;idx]]]}
slicen0::{[t;idx] $[(#idx)=0; slice0[t;ckeys[t]]; slicecols[t;ckeys[t];idx;emp;0]]}
slicev::{[t;ck;idx] t[ck]@idx}
slice0::{[t;ks] slice0go[t;ks;emp;0]}
slice0go::{[t;ks;vls;i] $[i=#ks; withsch[mk[ks;vls];schof[t]]; slice0go[t;ks;appendl[vls;0#t[ks@i]];i+1]]}
slicecols::{[t;ks;idx;vls;i] $[i=#ks; withsch[mk[ks;vls];schof[t]]; slicecols[t;ks;idx;appendl[vls;slicev[t;ks@i;idx]];i+1]]}
isfn::{[v] $[((4:v)=7); 1; $[((4:v)=0)&(((#v)=2)|((#v)=3)|((#v)=4)); (((4:(v@0))=7)&((4:(v@1))=7)); 0]]}
call1::{[f;x] $[((4:f)=7); f[x]; .k.gkapl.ap1[f;x]]}

/ ---- expression / mask helpers ----
isname::{[e] t:4:e; ((t=4)|(t=3)|(t=(-3)))}
isepair::{[e] r:0; if[((4:e)=0)&((#e)=2); if[isname[e@0]; if[(issym[e@0])|(isfn[e@1])|((4:e@1)=7); r:1]]]; r}
expr::{[e;t] $[(4:e)=7; e[t]; $[isfn[e]; call1[e;t]; $[isname[e]; atcol[t;e]; e]]]}
mask::{[t;w] $[isnone[w]; (nrows[t])#1; $[isname[w]; atcol[t;w]; $[(isfn[w])|((4:w)=7); call1[w;t]; $[isat[w]; (nrows[t])#w; w]]]]}
uniqnm::{[nm;used] r:nm; j:2; while[inlist[r;used]; r:`$((($nm)),($j)); j+:1]; r}

/ ---- spec normalization ----
specitems::{[ag] if[(4:ag)=5; :((!ag);ag[])]; if[(isfn[ag])|((4:ag)=7); :(1#,nul;1#,ag)]; if[isname[ag]; :(1#,ag;1#,ag)]; if[(4:ag)=(-4); ns:0#`a; xs:kv 0#0; i:0; while[i<#ag; ns:ns,,ag@i; xs:xs,,ag@i; i+:1]; :(ns;xs)]; if[isepair[ag]; :(1#,ag@0;1#,ag@1)]; nms:kv 0#0; exs:kv 0#0; i:0; while[i<#ag; e:ag@i; if[isepair[e]; nms:nms,,e@0; exs:exs,,e@1]; if[~isepair[e]; nms:nms,,nul; exs:exs,,e]; i+:1]; (nms;exs)}
normex::{[ag] if[((4:ag)=0)&((#ag)>0); ok:1; i:0; while[i<#ag; t:4:(ag@i); if[~((t=4)|(t=3)|(t=(-3))); ok:0]; i+:1]; if[ok; on:0#`a; ox:kv 0#0; i:0; while[i<#ag; e:ag@i; nm:encnm[e]; if[(#on)>0; if[(on?nm)<(#on); nm:uniqnm[nm;on]]]; on:on,,nm; ox:ox,,e; i+:1]; :(on;ox)]]; sp:specitems[ag]; nms:sp@0; exs:sp@1; on:0#`a; ox:kv 0#0; c:0; i:0; while[i<#exs; e:exs@i; nm:$[((nms@i)~nul); $[isname[e]; encnm[e]; `$("c",$c)]; encnm[nms@i]]; if[(nms@i)~nul; c+:1]; nm:uniqnm[nm;on]; on:on,,nm; ox:ox,,e; i+:1]; (on;ox)}
normby::{[by] if[isnone[by]; :(0#`a;kv 0#0)]; if[isname[by]; :(,(encnm[by]);,by)]; if[(isfn[by])|((4:by)=7); :(1#`k1;1#,,by)]; if[(4:by)=(-4); ns:0#`a; xs:kv 0#0; i:0; while[i<#by; ns:ns,,encnm[by@i]; xs:xs,,by@i; i+:1]; :(ns;xs)]; if[isepair[by]; :(,(encnm[by@0]);,(by@1))]; ns:0#`a; xs:kv 0#0; i:0; while[i<#by; e:by@i; if[isepair[e]; ns:ns,,encnm[e@0]; xs:xs,,e@1]; if[~isepair[e]; ns:ns,,$[isname[e]; encnm[e]; `$("k",$i+1)]; xs:xs,,e]; i+:1]; (ns;xs)}

/ ---- grouping ----
grp::{[ks] $[(#ks)=1; grpq[ks@0]; grpm[ks]]}
grpq::{[k0] $[((#k0)=0); (emp;emp); grpq1[?k0;=k0]]}
grpq1::{[uv;gr] (,uv;gr)}
gkt::{[gk0;nk;ng] o:kv 0#0; j:0; while[j<nk; col:kv 0#0; g:0; while[g<ng; col:col,,(gk0@g)@j; g+:1]; o:o,,col; j+:1]; o}
grpm::{[ks] n:#(ks@0); gk:kv 0#0; gr:kv 0#0; i:0; while[i<n; key:kv 0#0; j:0; while[j<#ks; key:key,,(ks@j)@i; j+:1]; fg:-1; g:0; while[g<#gk; if[key~gk@g; fg:g]; g+:1]; if[fg<0; gk:gk,,key; gr:gr,,,i]; if[~(fg<0); gr[fg]:gr[fg],i]; i+:1]; (gkt[gk;#ks;#gk];gr)}

/ ---- select / exec ----
selplain::{[ft;an;ae] outcols[ft;0;an;ae;1;nrows[ft]]}
outcols::{[t;idx;an;ae;allr;n] outc[t;idx;an;ae;allr;n;hasty[t];schof[t];0;cnt[an];emp;emp]}
outc::{[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv] $[i=nn; outmk[an;outv;tyv;hn]; outv1[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;ae@i;an@i]]}
outv1::{[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck] $[isname[e]; outv2[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck;t[ck]]; outv2[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck;expr[e;t]]]}
selv::{[v;idx;allr;n] $[isat[v]; n#v; $[allr; v; v@idx]]}
appendty::{[hn;tyv;sct;e;ck;v] $[hn; appendl[tyv;outty[sct;e;ck;v]]; tyv]}
outv2::{[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck;v] outv3[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck;selv[v;idx;allr;n]]}
outv3::{[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck;v] outc[t;idx;an;ae;allr;n;hn;sct;i+1;nn;appendl[outv;v];appendty[hn;tyv;sct;e;ck;v]]}
outty::{[sct;e;ck;v] outty1[tylookup[sct;e;ck];v]}
tylookup::{[sct;e;ck] $[isname[e]; sct[ck]; `]}
outty1::{[ty;v] $[(ty~`); ctype[v]; $[(nul~ty); ctype[v]; ty]]}
outmk::{[an;outv;tyv;hn] outmk1[hn;mk[an;outv];an;tyv]}
outmk1::{[hn;o;an;tyv] $[hn; withsch[o;mk[an;tyv]]; o]}
gcolbuild::{[gk;ng;j;src] gk@j}
acolbuild::{[ft;ae;gr;ng] $[ng=0; kv[0#0]; acolgo[ft;ae;gr;ng;emp;0]]}
acolgo::{[ft;ae;gr;ng;col;g] $[g=ng; col; acolgo[ft;ae;gr;ng;appendl[col;acolval[ft;ae;atv[gr;g]]];g+1]]}
acolval::{[ft;ae;idxs] acolval1[slice[ft;idxs];ae]}
acolval1::{[ftg;ae] $[isname[ae]; acolval2[atcol[ftg;ae]]; acolval2[expr[ae;ftg]]]}
acolval2::{[v] firstofl[v]}
byknm::{[bnm;i] $[i<#bnm; bnm@i; `$('k',$(i+1))]}
bykgn::{[i;j] `$((('k',$(i+1)),'x',$j))}
bykraw::{[ft;bex;i] $[isname[bex@i]; atcol[ft;bex@i]; expr[bex@i;ft]]}
bykeys::{[ft;bn] byk[ft;bn@0;bn@1;nrows[ft];emp;emp;0]}
byk::{[ft;bnm;bex;n;kg;kon;i] $[(i=#bex); (kg;kon); byk1[ft;bnm;bex;n;kg;kon;i;bykraw[ft;bex;i]]]}
byk1::{[ft;bnm;bex;n;kg;kon;i;v] $[(4:v)=0; bykl[ft;bnm;bex;n;kg;kon;i;v;0]; byk2[ft;bnm;bex;n;kg;kon;i;bcast[n;v]]]}
byk2::{[ft;bnm;bex;n;kg;kon;i;v] byk[ft;bnm;bex;n;appendl[kg;v];appendl[kon;uniqnm[byknm[bnm;i];kon]];i+1]}
bykl::{[ft;bnm;bex;n;kg;kon;i;v;j] $[j=#v; byk[ft;bnm;bex;n;kg;kon;i+1]; bykl[ft;bnm;bex;n;appendl[kg;bcast[n;v@j]];appendl[kon;uniqnm[bykgn[i;j];kon]];i;v;j+1]]}
esym::0#`a
expr1::{[e;t] firstofl[expr[e;t]]}
eval1::{[e;t] expr1[e;t]}
ravelv::{[l] ,/l}
catl::{[a;b] a,b}
unqg::{[ns;used;i] $[i=#ns; used; unqg[ns;appendl[used;uniqnm[ns@i;used]];i+1]]}
uniqnames::{[ns] unqg[ns;esym;0]}
uniqfrom::{[ns;used] unqg[ns;used;0]}
acolsgo::{[slices;ae;acols;j] $[j=#ae; acols; acolsgo[slices;ae;appendl[acols;ravelv[(eval1[atv[ae;j];])' slices]];j+1]]}
selgrpfast::{[ft;by;an;ae] selgrp2[ft;an;ae;bykeys[ft;normby[by]]]}
selgrp2::{[ft;an;ae;bks] selgrp3[ft;an;ae;bks@0;bks@1;grp[bks@0]]}
selgrp3::{[ft;an;ae;kg;kon;gs] selgrp4[ft;kon;an;ae;gs@0;gs@1]}
selgrp4::{[ft;kon;an;ae;gk;gr] $[((#ae)=0); selgrp6[uniqfrom[an;uniqnames[kon]];emp;gk]; selgrp5[ft;kon;an;ae;gk;gr;mkslices[ft;gr]]]}
mkslices::{[ft;gr] (slice[ft;])' gr}
selgrp5::{[ft;kon;an;ae;gk;gr;slices] selgrp6[uniqfrom[an;uniqnames[kon]];acolsgo[slices;ae;emp;0];gk]}
selgrp6::{[outk;acols;gk] mk[outk;catl[gk;acols]]}
selgrp::{[ft;by;an;ae] $[hasty[ft]; selgrpold[ft;by;an;ae]; selgrpfast[ft;by;an;ae]]}
selgrpold::{[ft;by;an;ae] bn:normby[by]; bks:bykeys[ft;bn]; kg:bks@0; kon:bks@1; gs:grp[kg]; gk:gs@0; gr:gs@1; ng:#gr; outk:0#`a; outv:kv 0#0; j:0; while[j<#kon; nm:uniqnm[kon@j;outk]; outk:outk,,nm; outv:outv,,gcolbuild[gk;ng;j;kg]; j+:1]; j:0; while[j<#ae; nm:uniqnm[an@j;outk]; outk:outk,,nm; outv:outv,,acolbuild[ft;ae@j;gr;ng]; j+:1]; o:mk[outk;outv]; if[hasty[ft]; sc:.(); j:0; while[j<#outk; ck:outk@j; ty:$[(j<#kon); tyof[ft;ck]; $[(j-#kon)<#ae; $[isname[ae@(j-#kon)]; tyof[ft;encnm[ae@(j-#kon)]]; `]; `]]; if[(ty~`); ty:ctype[o[ck]]]; sc:putraw[sc;ck;ty]; j+:1]; o:withsch[o;sc]]; o}
projsel::{[t;idx;an;ae] outcols[t;idx;an;ae;0;cnt[idx]]}
mnorm::{[t;mt] $[isat[mt]; (nrows[t])#mt; mt]}
maybeslice::{[t;mt] $[((#mt)=0)|allv[mt=1]; t; slice[t;wherev[mt]]]}
sel::{[t;w;by;ag] $[isnone[by]; selnb[t;w;ag]; selby[t;w;by;ag]]}
selnb::{[t;w;ag] selnb2[t;w;normex[ag]]}
selnb2::{[t;w;ex] $[isnone[w]; selplain[t;ex@0;ex@1]; selnb3[t;w;ex]]}
selnb3::{[t;w;ex] selnb4[t;w;ex;mask[t;w]]}
selnb4::{[t;w;ex;mt] selnb5[t;w;ex;mnorm[t;mt]]}
selnb5::{[t;w;ex;mt] $[((~(isat mt))&((#mt)=(nrows[t]))); selnb6[t;ex;mt]; selnb8[t;ex;mt]]}
selnb6::{[t;ex;mt] $[(#mt)=0; selplain[t;ex@0;ex@1]; selnb7[t;ex;wherev[mt]]]}
selnb7::{[t;ex;idx] $[(#idx)=(nrows[t]); selplain[t;ex@0;ex@1]; projsel[t;idx;ex@0;ex@1]]}
selnb8::{[t;ex;mt] selnull[maybeslice[t;mt];ex@0;ex@1]}
selnull::{[ft;an;ae] selplain[ft;an;ae]}
selby::{[t;w;by;ag] selby2[t;w;by;normex[ag]]}
selby2::{[t;w;by;ex] selby3[t;by;ex;mask[t;w]]}
selby3::{[t;by;ex;mt] selby4[t;by;ex;mnorm[t;mt]]}
selby4::{[t;by;ex;mt] selgrp[maybeslice[t;mt];by;ex@0;ex@1]}
exec::{[t;w;by;e] $[isnone[by]; $[isnone[w]; $[isname[e]; atcol[t;e]; expr[e;t]]; execw[t;w;e]]; execg[t;w;by;e]]}
execw::{[t;w;e] execw2[t;e;mask[t;w]]}
execw2::{[t;e;mt] execw3[t;e;mnorm[t;mt]]}
execw3::{[t;e;mt] execnull[maybeslice[t;mt];e]}
execnull::{[ft;e] $[isname[e]; atcol[ft;e]; expr[e;ft]]}
execg::{[t;w;by;e] execg2[t;by;e;mask[t;w]]}
execg2::{[t;by;e;mt] execg3[t;by;e;mnorm[t;mt]]}
execg3::{[t;by;e;mt] selgrp[maybeslice[t;mt];by;1#`x;,e]}

/ ---- casts / update / delete / insert ----
toi::{[v] t:4:v; $[(t=8)|(t=(-8)); v; $[(t=1)|(t=(-1)); 0j+v; $[(t=2)|(t=(-2)); 0j+_v; $[(t=3)|(t=(-3)); 0j$v; $[(t=4)|(t=(-4)); 0j$$v; v]]]]]}
tof::{[v] t:4:v; $[(t=2)|(t=(-2)); v; $[(t=1)|(t=(-1))|(t=8)|(t=(-8)); 0.0+v; $[(t=3)|(t=(-3)); 0.0$v; $[(t=4)|(t=(-4)); 0.0$$v; v]]]]}
tos::{[v] t:4:v; $[(t=4)|(t=(-4)); v; $[(t=3)|(t=(-3)); `$v; `$$v]]}
castv::{[v;c] t:4:c; $[(t=(-8)); toi[v]; $[(t=(-2)); tof[v]; $[(t=(-4)); tos[v]; v]]]}
defsc::{[c] $[((4:c)=(-8)); 0j; $[((4:c)=(-2)); 0.0; $[((4:c)=(-4)); `$""; 0j]]]}
normprops::{[pr] if[(4:pr)=5; :((!pr);pr[])]; if[((4:pr)=0)&((#pr)=2)&isname[pr@0]; :(1#,(pr@0);1#,(pr@1))]; ns:kv 0#0; xs:kv 0#0; i:0; while[i<#pr; e:pr@i; ns:ns,,e@0; xs:xs,,e@1; i+:1]; (ns;xs)}
isupdscalar::{[pr] $[((4:pr)=0); $[((#pr)=2); (isname[pr@0])&(isat[pr@1]); 0]; 0]}
castcol::{[pv;c;ty] $[(ty~`); castv[pv;c]; coercety[ty;pv]]}
updcol::{[c;idx;nv] d:c; d[idx]:nv; d}
updsc8::{[t;w;pr;cn;pv;ck;idx;c;nv] putcol[t;cn;updcol[c;idx;nv]]}
updsc7::{[t;w;pr;cn;pv;ck;idx;c;nv] updsc8[t;w;pr;cn;pv;ck;idx;c;$[isat[nv]; bcast[cnt[idx];nv]; nv]]}
updsc6::{[t;w;pr;cn;pv;ck;idx;c;ty] updsc7[t;w;pr;cn;pv;ck;idx;c;castcol[pv;c;ty]]}
updsc5::{[t;w;pr;cn;pv;ck;idx] $[(#idx)=0; t; updsc6[t;w;pr;cn;pv;ck;idx;atv[t;ck];tyof[t;ck]]]}
updsc4::{[t;w;pr;cn;pv;ck;mt] updsc5[t;w;pr;cn;pv;ck;wherev[mt]]}
updsc3::{[t;w;pr;cn;pv;ck;mt] updsc4[t;w;pr;cn;pv;ck;mnorm[t;mt]]}
updsc2::{[t;w;pr;cn;pv;ck] $[inlist[ck;ckeys[t]]; updsc3[t;w;pr;cn;pv;ck;mask[t;w]]; updold[t;w;pr]]}
updsc1::{[t;w;pr;cn;pv] updsc2[t;w;pr;cn;pv;encnm[cn]]}
updscalar::{[t;w;pr] updsc1[t;w;pr;atv[pr;0];atv[pr;1]]}
upd::{[t;w;pr] $[isupdscalar[pr]; updscalar[t;w;pr]; updold[t;w;pr]]}
updold::{[t;w;pr] if[((4:pr)=0)&((#pr)=2)&isname[pr@0]&isat[pr@1]; cn:pr@0; ck:encnm[cn]; kcols:ckeys[t]; if[inlist[ck;kcols]; mt:mask[t;w]; mt:$[isat[mt]; (nrows[t])#mt; mt]; idx:&mt; if[(#idx)=0; :t]; c:t[ck]; ty:tyof[t;ck]; nv:$[(ty~`); castv[pr@1;c]; coercety[ty;pr@1]]; if[isat[nv]; nv:(#idx)#nv]; c[idx]:nv; :putcol[t;cn;c]]]; mt:mask[t;w]; idx:&mt; ft:slice[t;idx]; np:normprops[pr]; ns:np@0; xs:np@1; i:0; while[i<#xs; cn:ns@i; e:xs@i; v:$[isname[e]; ft[ck]; expr[e;ft]]; if[isat[v]; v:(#idx)#v]; ck:encnm[cn]; kcols:ckeys[t]; if[inlist[ck;kcols]; c:t[ck]; ty:tyof[t;ck]; nv:$[(ty~`); castv[v;c]; coercety[ty;v]]; if[(#idx)>0; c[idx]:nv]; t:putcol[t;cn;c]]; if[~(inlist[ck;kcols]); tt:4:v; def:$[(tt=(-2)); 0.0; $[(tt=(-4)); `$""; $[(tt=1)|(tt=(-1)); 0; 0j]]]; base:(nrows[t])#def; if[(#idx)>0; base[idx]:v]; t:putcol[t;cn;base]; if[hasty[t]; sc:schof[t]; sc:putraw[sc;ck;ctype[base]]; t:withsch[t;sc]]]; i+:1]; t}
dlt::{[t;w] dlt1[t;mask[t;w]]}
dlt1::{[t;mt] dlt2[t;mnorm[t;mt]]}
dlt2::{[t;mt] slice[t;wherev[notv[mt]]]}
notv::{[v] ~v}
vlen::{[v] t:4:v; $[((t=4)|(t=3)|(t=(-3))); 1; $[((t=0)|(t=1)|(t=2)|(t=8)|(t=(-1))|(t=(-2))|(t=(-8))|(t=(-4))); #v; 1]]}
dgetd::{[d;k] d[k]}
tyfor::{[hn;sc;ck] $[hn; dgetd[sc;ck]; `]}
tynorm::{[ty] $[nul~ty; `; ty]}
maxi::{[a;b] $[a>b; a; b]}
maxlen::{[vls] maxl[vls;0;0]}
maxl::{[vls;m;i] $[i=#vls; m; maxl[vls;maxi[m;vlen[vls@i]];i+1]]}
catv::{[a;b] a,b}
inscast::{[vl;c;ty] $[(ty~`); castv[vl;c]; coercety[ty;vl]]}
insfin::{[t;ks;cols;hn;sc] $[hn; withsch[mk[ks;cols];sc]; mk[ks;cols]]}
enlistatom::{[x] $[isat[x]; ,x; x]}
insrow::{[vls;pos;nv;c] $[pos<#vls; bcast[nv;atv[vls;pos]]; nv#defsc[c]]}
insdictcol::{[t;ck;vks;vls;nv;hn;sc] insdc1[atv[t;ck];ck;vks;vls;nv;hn;sc]}
insdc1::{[c;ck;vks;vls;nv;hn;sc] insdc2[c;vks?ck;vls;nv;hn;sc;ck]}
insdc2::{[c;pos;vls;nv;hn;sc;ck] catv[c;inscast[insrow[vls;pos;nv;c];c;tynorm[tyfor[hn;sc;ck]]]]}
insdk::{[ks;t;vks;vls;nv;hn;sc;cols;i] $[i=#ks; insfin[t;ks;cols;hn;sc]; insdk[ks;t;vks;vls;nv;hn;sc;appendl[cols;insdictcol[t;atv[ks;i];vks;vls;nv;hn;sc]];i+1]]}
insdict2::{[ks;t;vks;vls;nv;hn;sc] insdk[ks;t;vks;vls;nv;hn;sc;emp;0]}
insdict1::{[ks;t;vks;vls;hn;sc] insdict2[ks;t;vks;vls;maxi[1;maxlen[vls]];hn;sc]}
insdict::{[t;v;hn;sc] insdict1[ckeys[t];t;ckeys[v];tcols[v;ckeys[v]];hn;sc]}
insrowv::{[v;i;c] enlistatom[$[i<#v; atv[v;i]; defsc[c]]]}
insvc2::{[c;vl;hn;sc;ck] catv[c;inscast[vl;c;tynorm[tyfor[hn;sc;ck]]]]}
insveccol::{[t;ck;v;i;hn;sc] insvc2[atv[t;ck];insrowv[v;i;atv[t;ck]];hn;sc;ck]}
insvecgo::{[ks;t;v;hn;sc;cols;i] $[i=#ks; insfin[t;ks;cols;hn;sc]; insvecgo[ks;t;v;hn;sc;appendl[cols;insveccol[t;atv[ks;i];v;i;hn;sc]];i+1]]}
insvec::{[t;v;hn;sc] insvecgo[ckeys[t];t;v;hn;sc;emp;0]}
ins::{[t;v] $[((4:v)=5); insdict[t;v;hasty[t];schof[t]]; insvec[t;v;hasty[t];schof[t]]]}
/ ---- joins / sorting / metadata ----
keylist::{[k] if[(4:k)=6; :0#`a]; if[isname[k]; :1#,encnm[k]]; if[(4:k)=(-4); o:0#`a; i:0; while[i<#k; o:o,,encnm[k@i]; i+:1]; :o]; o:0#`a; i:0; while[i<#k; o:o,,encnm[k@i]; i+:1]; o}
rowkey::{[t;ks;i] o:kv 0#0; j:0; while[j<#ks; o:o,,(t[ks@j])@i; j+:1]; o}
findrow::{[t;ks;kv0] m:(nrows[t])#1; j:0; while[j<#ks; m:m&((t[ks@j])=kv0@j); j+:1]; idx:&m; $[(#idx)>0; idx@0; -1]}
lookup::{[tv;qv] tv?/qv}
lookupv::{[k2;k1] n2:#k2; n1:#k1; res:(n1)#n2; if[n2=0; :res]; ord:<k2; sk:k2@ord; pos:binl[sk;k1]; hh:&(pos<n2); if[(#hh)>0; pp:pos@hh; kk:k1@hh; ok:&((sk@pp)=kk); if[(#ok)>0; h2:hh@ok; res[h2]:ord@(pp@ok)]]; res}
mkeys::{[t1;t2;ks] c1:kv 0#0; c2:kv 0#0; uv:kv 0#0; uu:0#0j; prod:1.0; j:0; while[j<#ks; a:t1[ks@j]; b:t2[ks@j]; u:?(a,b); nu:#u; prod:prod*nu; uv:uv,,u; uu:uu,0j+nu; c1:c1,,(0j+lookup[u;a]); c2:c2,,(0j+lookup[u;b]); j+:1]; if[prod>1000000000000000.0; :`ovf]; k1:(nrows[t1])#0j; k2:(nrows[t2])#0j; j:0; while[j<#ks; k1:(k1*(uu@j))+(c1@j); k2:(k2*(uu@j))+(c2@j); j+:1]; (k1;k2)}
joinmeta::{[out;t1;t2;ok2;sk2] if[~((hasty[t1])|(hasty[t2])); :out]; sc:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; ck:ks1@i; sc:putraw[sc;ck;tycol[t1;ck]]; i+:1]; j:0; while[j<#ok2; ok:ok2@j; sk:sk2@j; ty:tyof[t2;sk]; if[(ty~`); ty:ctype[out[ok]]]; sc:putraw[sc;ok;ty]; j+:1]; withsch[out;sc]}
t2extras::{[t1;t2;ks] ks1:ckeys[t1]; ks2:ckeys[t2]; outk:0#`a; src:0#`a; used:ks1; i:0; while[i<#ks2; ck:ks2@i; if[~(inlist[ck;ks]); nm:uniqnm[ck;used]; used:used,,nm; outk:outk,,nm; src:src,,ck]; i+:1]; (outk;src)}
lj::{[t1;t2;ks0] ks:keylist[ks0]; t2e:t2extras[t1;t2;ks]; ok2:t2e@0; sk2:t2e@1; idxs:nul; if[(#ks)=1; idxs:lookup[t2[ks@0];t1[ks@0]]]; if[(#ks)>1; mk:mkeys[t1;t2;ks]; if[~(mk~`ovf); idxs:lookupv[mk@1;mk@0]]]; if[~(nul~idxs); : $[((hasty[t1])|(hasty[t2])); ljmeta[t1;t2;ok2;sk2;idxs]; ljout[t1;t2;ok2;sk2;idxs]]]; n:nrows[t1]; li:kv 0#0; js:kv 0#0; i:0; while[i<n; kv0:rowkey[t1;ks;i]; j:findrow[t2;ks;kv0]; li:li,,i; js:js,,j; i+:1]; out:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; ck:ks1@i; col:kv 0#0; r:0; while[r<#li; col:col,,(t1[ck])@(li@r); r+:1]; out:putraw[out;ck;$[(#col)=0; 0#(t1[ck]); col]]; i+:1]; j:0; while[j<#sk2; ck:sk2@j; col:kv 0#0; r:0; while[r<#js; jj:js@r; if[jj>(-1); col:col,,(t2[ck])@jj]; if[~(jj>(-1)); col:col,,defsc[t2[ck]]]; r+:1]; out:putraw[out;ok2@j;$[(#col)=0; 0#(t2[ck]); col]]; j+:1]; joinmeta[out;t1;t2;ok2;sk2]}
ij::{[t1;t2;ks0] ks:keylist[ks0]; t2e:t2extras[t1;t2;ks]; ok2:t2e@0; sk2:t2e@1; idxs:nul; if[(#ks)=1; idxs:lookup[t2[ks@0];t1[ks@0]]]; if[(#ks)>1; mk:mkeys[t1;t2;ks]; if[~(mk~`ovf); idxs:lookupv[mk@1;mk@0]]]; if[~(nul~idxs); n2:nrows[t2]; keep:&(idxs<n2); out:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; out:putraw[out;ks1@i;(t1[ks1@i])@keep]; i+:1]; j:0; while[j<#sk2; c:t2[sk2@j]; out:putraw[out;ok2@j;c@(idxs@keep)]; j+:1]; :joinmeta[out;t1;t2;ok2;sk2]]; n:nrows[t1]; li:kv 0#0; js:kv 0#0; i:0; while[i<n; kv0:rowkey[t1;ks;i]; j:findrow[t2;ks;kv0]; if[~(j<0); li:li,,i; js:js,,j]; i+:1]; out:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; ck:ks1@i; col:kv 0#0; r:0; while[r<#li; col:col,,(t1[ck])@(li@r); r+:1]; out:putraw[out;ck;$[(#col)=0; 0#(t1[ck]); col]]; i+:1]; j:0; while[j<#sk2; ck:sk2@j; col:kv 0#0; r:0; while[r<#js; col:col,,(t2[ck])@(js@r); r+:1]; out:putraw[out;ok2@j;$[(#col)=0; 0#(t2[ck]); col]]; j+:1]; joinmeta[out;t1;t2;ok2;sk2]}
rj::{[t1;t2;ks0] ks:keylist[ks0]; idxs:nul; if[(#ks)=1; idxs:lookup[t1[ks@0];t2[ks@0]]]; if[(#ks)>1; mk:mkeys[t2;t1;ks]; if[~(mk~`ovf); idxs:lookupv[mk@1;mk@0]]]; if[~(nul~idxs); t2e:t2extras[t1;t2;ks]; ok2:t2e@0; sk2:t2e@1; out:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; ck:ks1@i; c:t1[ck]; c2:c,defsc[c]; out:putraw[out;ck;c2@idxs]; i+:1]; j:0; while[j<#sk2; out:putraw[out;ok2@j;t2[sk2@j]]; j+:1]; :joinmeta[out;t1;t2;ok2;sk2]]; n:nrows[t2]; li:kv 0#0; js:kv 0#0; j:0; while[j<n; kv0:rowkey[t2;ks;j]; i:findrow[t1;ks;kv0]; li:li,,i; js:js,,j; j+:1]; ks1:ckeys[t1]; ks2:ckeys[t2]; outk:0#`a; src:0#`a; used:0#`a; j:0; while[j<#ks2; ck:ks2@j; if[~(inlist[ck;ks]); nm:uniqnm[ck;used]; used:used,,nm; outk:outk,,nm; src:src,,ck]; j+:1]; out:.(); i:0; while[i<#ks1; ck:ks1@i; col:kv 0#0; r:0; while[r<#li; jj:li@r; if[jj>(-1); col:col,,(t1[ck])@jj]; if[~(jj>(-1)); col:col,,defsc[t1[ck]]]; r+:1]; out:putraw[out;ck;$[(#col)=0; 0#(t1[ck]); col]]; i+:1]; j:0; while[j<#src; ck:src@j; col:kv 0#0; r:0; while[r<#js; col:col,,(t2[ck])@(js@r); r+:1]; out:putraw[out;outk@j;$[(#col)=0; 0#(t2[ck]); col]]; j+:1]; joinmeta[out;t1;t2;outk;src]}
ajrows::{[t1;t2;tc;sc;hs] tt:4:t1[tc]; uu:4:t2[tc]; if[~(((tt=(-8))|(tt=(-1))|(tt=8)|(tt=1))&((uu=(-8))|(uu=(-1))|(uu=8)|(uu=1))); n:nrows[t1]; js:kv 0#0; i:0; while[i<n; bt:t1[tc]@i; best:-1; t2n:nrows[t2]; j:0; while[j<t2n; ok:1; if[hs; if[~((t2[sc]@j)=(t1[sc]@i)); ok:0]]; if[ok=1; if[~(((t2[tc])@j)>bt); if[best<0; best:j]; if[~(best<0); if[((t2[tc])@j)>((t2[tc])@best); best:j]]]]; j+:1]; js:js,,best; i+:1]; :js]; n1:nrows[t1]; js:(n1)#-1; if[hs=0; idx2:!nrows[t2]; sidx:<(t2[tc]@idx2); st:(t2[tc]@idx2)@sidx; orig:idx2@sidx; yt:t1[tc]; pos:binl[st;yt+1]; hh:&(pos>0); if[(#hh)>0; js[hh]:orig@((pos@hh)-1)]; :js]; uv2:?t2[sc]; gr2: =t2[sc]; uv1:?t1[sc]; gr1: =t1[sc]; ng:#gr1; g:0; while[g<ng; idx1:gr1@g; h:uv2?(uv1@g); if[h<#gr2; idx2:gr2@h; sidx:<(t2[tc]@idx2); st:(t2[tc]@idx2)@sidx; orig:idx2@sidx; yt:t1[tc]@idx1; pos:binl[st;yt+1]; res:(#idx1)#-1; hh:&(pos>0); if[(#hh)>0; res[hh]:orig@((pos@hh)-1)]; js[idx1]:res]; g+:1]; js}
ajout::{[t1;t2;ok2;sk2;ji] mk[catl[ckeys[t1];ok2];catl[tcols[t1;ckeys[t1]];excols[t2;sk2;ji]]]}
ljout::{[t1;t2;ok2;sk2;idxs] mk[catl[ckeys[t1];ok2];catl[tcols[t1;ckeys[t1]];excols[t2;sk2;idxs]]]}
ljmeta::{[t1;t2;ok2;sk2;idxs] out:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; out:putraw[out;ks1@i;t1[ks1@i]]; i+:1]; j:0; while[j<#sk2; c:t2[sk2@j]; c2:c,defsc[c]; out:putraw[out;ok2@j;c2@idxs]; j+:1]; joinmeta[out;t1;t2;ok2;sk2]}
aj::{[t1;t2;tc0;sc0] tc:encnm[tc0]; sc:$[(4:sc0)=6; `; encnm[sc0]]; excl:$[(4:sc0)=6; ,(tc); (tc;sc)]; t2e:t2extras[t1;t2;excl]; ok2:t2e@0; sk2:t2e@1; hs:$[((4:sc0)=6);0;1]; js:ajrows[t1;t2;tc;sc;hs]; n2:nrows[t2]; ji:@[js;&(js<0);:;n2]; $[((hasty[t1])|(hasty[t2])); ajold[t1;t2;ok2;sk2;ji]; ajout[t1;t2;ok2;sk2;ji]]}
ajold::{[t1;t2;ok2;sk2;ji] out:.(); ks1:ckeys[t1]; i:0; while[i<#ks1; out:putraw[out;ks1@i;t1[ks1@i]]; i+:1]; j:0; while[j<#sk2; ck:sk2@j; c:t2[ck]; c2:c,defsc[c]; out:putraw[out;ok2@j;c2@ji]; j+:1]; joinmeta[out;t1;t2;ok2;sk2]}
sortedup::{[c] &/(~((1_c)<((-1)_c)))}
sorteddn::{[c] &/(~((1_c)>((-1)_c)))}
sortedcol::{[c;desc] $[desc=1; sorteddn[c]; sortedup[c]]}
allsort::{[t;cs;desc] allsort0[t;cs;desc;0]}
allsort0::{[t;cs;desc;i] $[i=#cs; 1; sortedcol[atv[t;atv[cs;i]];desc]&allsort0[t;cs;desc;i+1]]}
enumv::{[n] !n}
dec::{[x] x-1}
sortkey::{[c;idx;desc] $[desc=1; idx@(>(c@idx)); idx@(<(c@idx))]}
xsortidx::{[t;cs;desc;idx;j] $[j<0; idx; xsortidx[t;cs;desc;sortkey[atv[t;atv[cs;j]];idx;desc];j-1]]}
xsortgo1::{[t;cs;desc;nk] $[allsort[t;cs;desc]; t; slice[t;xsortidx[t;cs;desc;enumv[nrows[t]];dec[nk]]]]}
xsortgo::{[t;cs;desc] xsortgo1[t;cs;desc;cnt[cs]]}
xsort2::{[t;cs;desc;n] $[n<2; t; xsortgo[t;cs;desc]]}
xsort::{[t;cs0;desc] xsort2[t;keylist[cs0];desc;nrows[t]]}
xasc::{[t;cs] xsort[t;cs;0]}
xdesc::{[t;cs] xsort[t;cs;1]}
xcols::{[t;cs0] cs:keylist[cs0]; o:.(); kt:ckeys[t]; i:0; while[i<#cs; if[inlist[cs@i;kt]; o:putraw[o;cs@i;t[cs@i]]]; i+:1]; if[hasty[t]; sc:.(); j:0; while[j<#!o; ck:(!o)@j; sc:putraw[sc;ck;tycol[t;ck]]; j+:1]; o:withsch[o;sc]]; o}
ctype::{[c] tt:4:c; $[(tt=(-8))|(tt=1)|(tt=8)|(tt=(-1)); `i; $[(tt=(-2))|(tt=2); `f; $[(tt=(-4))|(tt=(-3))|(tt=4)|(tt=3); `s; `x]]]}
meta::{[t] ks:ckeys[t]; ty:0#`a; i:0; while[i<#ks; ty:ty,,tycol[t;ks@i]; i+:1]; mk[`col`typ`cnt;(declist[ks];ty;nrows[t])]}
fby::{[t;by;e] fby1[t;e;bykeys[t;normby[by]]]}
fby1::{[t;e;bks] $[((#(bks@0))=1); fbyk[t;e;bks;grp[bks@0]]; fbyold[t;e;bks]]}
fbyk::{[t;e;bks;gs] fbygo[t;e;atv[bks@0;0];atv[gs@0;0];gs@1]}
fbygo::{[t;e;keycol;uv;gr] fbyout[acolbuild[t;e;gr;cnt[gr]];lookup[uv;keycol]]}
fbyout::{[vals;gid] ((,/vals)@gid)}
fbyold::{[t;e;bks] gs:grp[bks@0]; gr:gs@1; n:nrows[t]; vals:acolbuild[t;e;gr;#gr]; out:kv(n#0); g:0; while[g<#gr; idx:gr@g; v:vals@g; vv:(#idx)#v; out[idx]:vv; g+:1]; ,/out}

/ ---- persistence / partitions ----
mkdir::{[p] r:"" 8:("mkdir -p ",shq[cvec p]); if[~((r@0)=0); '"GDB MKDIR ERROR"]; nul}
sbase::{[p] bs:0j+ic cvec p; n:#bs; i:n-1; while[(i>0)&(~((bs@i)=47)); i-:1]; st:$[(bs@i)=47; i+1; 0]; o:""; j:st; while[j<n; o:o,bmap[bs@j]; j+:1]; o}
sstripk::{[s] n:#s; r:s; if[n>2; if[((0j+ic cvec s)@(n-2))=46; if[((0j+ic cvec s)@(n-1))=107; r:(-2)_s]]]; r}
dfindk::{[p] p:cvec p; r:@[{[q] !q};p;:]; if[(r@0)=1; '"GDB FIND ERROR"]; ns:r@1; o:kv 0#0; i:0; while[i<#ns; fq:(p,"/"),ns@i; rr:@[{[q] !q};fq;:]; if[(rr@0)=0; o:o,dfindk[fq]]; if[(rr@0)=1; if[(((-2)#fq)~".k"); o:o,,fq]]; i+:1]; o}
findk::{[p] dfindk[cvec p]}
vstr::{[v] t:4:v; $[((t=4)|(t=(-4))); $v; $[((t=3)|(t=(-3))); cvec v; $v]]}
uniqv::{[col] uv:0#col; i:0; while[i<#col; v:col@i; fd:0; j:0; while[j<#uv; if[(uv@j)=v; fd:1]; j+:1]; if[fd=0; uv:uv,v]; i+:1]; uv}
concat::{[t1;t2] k1:ckeys[t1]; k2:ckeys[t2]; if[~((#k1)=#k2); '"GDB SCHEMA MISMATCH"]; sc:.(); o:.(); i:0; while[i<#k1; cn:k1@i; if[~(inlist[cn;k2]); '"GDB SCHEMA MISMATCH"]; o:putraw[o;cn;(t1[cn]),t2[cn]]; sc:putraw[sc;cn;tycol[t1;cn]]; i+:1]; if[(hasty[t1])|(hasty[t2]); o:withsch[o;sc]]; o}
savekey::{[path;k] t:tbls[k]; fn:(cvec path),"/",(decnm k),".k"; fn 1:t; k}
saveone::{[path;nm] k:encnm[nm]; mkdir[path]; savekey[path;k]}
saveall::{[path] mkdir[path]; ks:!tbls; i:0; while[i<#ks; savekey[path;ks@i]; i+:1]; tabs[]}
loadall::{[path] fs:findk[path]; n:#fs; acc:.(); i:0; while[i<n; fn:fs@i; t:1:cvec fn; base:sstripk[sbase[fn]]; nm:encnm[base]; if[inlist[nm;!acc]; t:concat[acc[nm];t]]; acc:putraw[acc;nm;t]; i+:1]; / acc is dict of tables keyed by encoded name
 ks:!acc; i:0; while[i<#ks; tbls::@[tbls;ks@i;:;acc[ks@i]]; i+:1]; tabs[]}
loadone::{[path;nm] k:encnm[nm]; fn:(cvec path),"/",(decnm k),".k"; t:1:cvec fn; setraw[k;t]}
part::{[path;nm;col0] k:encnm[nm]; col:encnm[col0]; t:getraw[k]; ks:ckeys[t]; if[~(inlist[col;ks]); '"GDB NO SUCH COLUMN"]; colv:t[col]; mkdir[path]; if[(#colv)=0; fn:(cvec path),"/",(decnm k),".k"; fn 1:t; :k]; uv:uniqv[colv]; i:0; while[i<#uv; v:uv@i; msk:colv=v; sub:slice[t;&msk]; pvs:$encnm[vstr[v]]; d:(cvec path),"/",(decnm col),"=",pvs; mkdir[d]; fn:d,"/",(decnm k),".k"; fn 1:sub; i+:1]; k}

/ ---- APL bridge dispatcher ----
opnorm::{[op] `$lc[cvec $[((4:op)=4); $op; op]]}
selop::{[args] $[((4:args)=0)&((#args)=4); sel[args@0;args@1;args@2;args@3]; sel[args@0;(args@1)@0;(args@1)@1;(args@1)@2]]}
execop::{[args] $[((4:args)=0)&((#args)=4); exec[args@0;args@1;args@2;args@3]; exec[args@0;(args@1)@0;(args@1)@1;(args@1)@2]]}
updop::{[args] $[((4:args)=0)&((#args)=3); upd[args@0;args@1;args@2]; upd[args@0;(args@1)@0;(args@1)@1]]}
fbyop::{[args] $[((4:args)=0)&((#args)=3); fby[args@0;args@1;args@2]; fby[args@0;(args@1)@0;(args@1)@1]]}
mkop::{[args] mk[mkcolsk[args@0];args@1]}
emptyop::{[args] emptyty[mkcolsk[args@0];args@1]}
mktyop::{[args] mkty[mkcolsk[args@0];args@1;args@2]}
ljop::{[args] $[((4:args)=0)&((#args)=3); lj[args@0;args@1;args@2]; lj[args@0;(args@1)@0;(args@1)@1]]}
ijop::{[args] $[((4:args)=0)&((#args)=3); ij[args@0;args@1;args@2]; ij[args@0;(args@1)@0;(args@1)@1]]}
rjop::{[args] $[((4:args)=0)&((#args)=3); rj[args@0;args@1;args@2]; rj[args@0;(args@1)@0;(args@1)@1]]}
ajop::{[args] $[((4:args)=0)&((#args)=4); aj[args@0;args@1;args@2;args@3]; aj[args@0;(args@1)@0;(args@1)@1;(args@1)@2]]}
opdo2::{[o;args] if[o~`tabs; :tabs[]]; if[o~`firstrow; :firstrow[args]]; if[o~`get; :get[args]]; if[o~`set; :set[args@0;args@1]]; if[o~`dtab; :dtab[args]]; if[o~`sel; :selop[args]]; if[o~`exec; :execop[args]]; if[o~`upd; :updop[args]]; if[o~`dlt; :dlt[args@0;args@1]]; if[o~`ins; :ins[args@0;args@1]]; if[o~`lj; :ljop[args]]; if[o~`ij; :ijop[args]]; if[o~`rj; :rjop[args]]; if[o~`aj; :ajop[args]]; if[o~`xasc; :xasc[args@0;args@1]]; if[o~`xdesc; :xdesc[args@0;args@1]]; if[o~`xcols; :xcols[args@0;args@1]]; if[o~`mk; :mkop[args]]; if[o~`emptyty; :emptyop[args]]; if[o~`mkty; :mktyop[args]]; if[o~`meta; :meta[args]]; if[o~`fby; :fbyop[args]]; if[o~`wj; :wj[args@0;args@1;args@2;args@3;args@4;args@5]]; if[o~`saveall; :saveall[cvec args]]; :opdoold[o;args]}
opdo::{[op;args] $[((4:args)=0); $[((#args)=2); $[isnone[args@0]; opdo2[opnorm[op];args@1]; opdo2[opnorm[op];args]]; opdo2[opnorm[op];args]]; opdo2[opnorm[op];args]]}
opdoold::{[op;args] if[(4:args)=0; if[(#args)=2; if[isnone[args@0]; args:args@1]]]; o:`$lc[cvec $[((4:op)=4); $op; op]]; if[o~`tabs; :tabs[]]; if[o~`firstrow; :firstrow[args]]; if[o~`get; :get[args]]; if[o~`set; :set[args@0;args@1]]; if[o~`dtab; :dtab[args]]; if[o~`saveall; :saveall[cvec args]]; if[o~`saveone; :saveone[cvec args@1;args@0]]; if[o~`loadall; :loadall[cvec args]]; if[o~`loadone; :loadone[cvec args@1;args@0]]; if[o~`part; :part[cvec args@2;args@0;args@1]]; if[(o~`sel)|(o~`exec); a:args; if[((4:a)=0)&((#a)=4); t:a@0; w:a@1; b:a@2; e:a@3; if[o~`sel; :sel[t;w;b;e]]; :exec[t;w;b;e]]; if[((4:a)=0)&((#a)=2)&((4:a@1)=0)&((#(a@1))=3); t:a@0; s:a@1; w:s@0; b:s@1; e:s@2; if[o~`sel; :sel[t;w;b;e]]; :exec[t;w;b;e]]; '"GDB ARGS ERROR" ]; if[o~`upd; a:args; if[((4:a)=0)&((#a)=3); t:a@0; w:a@1; pr:a@2; :upd[t;w;pr]]; if[((4:a)=0)&((#a)=2)&((4:a@1)=0)&((#(a@1))=2); t:a@0; s:a@1; :upd[t;s@0;s@1]]; '"GDB ARGS ERROR" ]; if[o~`dlt; :dlt[(args@0);(args@1)]]; if[o~`ins; :ins[(args@0);(args@1)]]; if[(o~`lj)|(o~`ij)|(o~`rj); a:args; if[((4:a)=0)&((#a)=3); t1:a@0; t2:a@1; ks:a@2; if[o~`lj; :lj[t1;t2;ks]]; if[o~`ij; :ij[t1;t2;ks]]; :rj[t1;t2;ks]]; if[((4:a)=0)&((#a)=2)&((4:a@1)=0)&((#(a@1))=2); t1:a@0; s:a@1; ks:s@1; if[o~`lj; :lj[t1;s@0;ks]]; if[o~`ij; :ij[t1;s@0;ks]]; :rj[t1;s@0;ks]]; '"GDB ARGS ERROR" ]; if[o~`aj; a:args; if[((4:a)=0)&((#a)=4); :aj[a@0;a@1;a@2;a@3]]; if[((4:a)=0)&((#a)=2)&((4:a@1)=0)&((#(a@1))=3); s:a@1; :aj[a@0;s@0;s@1;s@2]]; '"GDB ARGS ERROR" ]; if[o~`xasc; :xasc[args@0;args@1]]; if[o~`xdesc; :xdesc[args@0;args@1]]; if[o~`xcols; :xcols[args@0;args@1]]; if[o~`mk; a:args; if[((4:a)=0)&((#a)=2); :mk[mkcolsk[a@0];a@1]]; '"GDB ARGS ERROR" ]; if[o~`emptyty; a:args; if[((4:a)=0)&((#a)=2); :emptyty[mkcolsk[a@0];a@1]]; '"GDB ARGS ERROR" ]; if[o~`mkty; a:args; if[((4:a)=0)&((#a)=3); :mkty[mkcolsk[a@0];a@1;a@2]]; '"GDB ARGS ERROR" ]; if[o~`meta; :meta[args]]; if[o~`fby; a:args; if[((4:a)=0)&((#a)=3); :fby[a@0;a@1;a@2]]; if[((4:a)=0)&((#a)=2)&((4:a@1)=0)&((#(a@1))=2); s:a@1; :fby[a@0;s@0;s@1]]; '"GDB ARGS ERROR" ]; if[o~`date; :date[args]]; if[o~`time; :time[args]]; if[o~`ts; :ts[args]]; if[o~`dfmt; :dfmt[args]]; if[o~`tfmt; :tfmt[args]]; if[o~`tsfmt; :tsfmt[args]]; if[o~`dparts; :dparts[args]]; if[o~`tparts; :tparts[args]]; if[o~`tsparts; :tsparts[args]]; if[o~`tsdate; :tsdate[args]]; if[o~`tstime; :tstime[args]]; if[o~`mkts; :mkts[args@0;args@1]]; if[o~`tsfrom; :tsfrom[args@0;args@1;args@2;args@3;args@4]]; if[o~`addmonths; :addmonths[args@1;args@0]]; if[o~`wj; :wj[args@0;args@1;args@2;args@3;args@4;args@5]]; '"GDB UNKNOWN OP"}

filtmask::{[t;m] m2:$[isat[m]; (nrows[t])#m; m]; slice[t;&m2]}

/ ---- time types (emulated with i64 epochs; q-compatible conventions) ----
/ date: days since 2000-01-01; time: ms since midnight;
/ timestamp: ns since 2000-01-01T00:00:00 UTC.
dayns::86400000000000j
msns::1000000j
fd::{[a;b] q:a div b; r:a-q*b; corr:((r<0)&(b>0))|((r>0)&(b<0)); q-corr}
padn::{[n;x] s:$x; while[(#s)<n; s:"0",s]; s}
y2d::{[y;m;d] adj:m<3; yy:y-adj; era:yy div 400; yoe:yy-era*400; mp:m+9-12*(m>2); doy:((((153*mp)+2) div 5)+d-1); doe:((yoe*365)+(yoe div 4)-(yoe div 100))+doy; ((era*146097)+doe-719468)-10957}
d2y::{[dn] z:dn+719468+10957; era:fd[z;146097]; doe:z-era*146097; yoe:fd[(doe-(doe div 1460))+(doe div 36524)-fd[doe;146096];365]; y:yoe+era*400; doy:doe-((365*yoe)+(yoe div 4)-(yoe div 100)); mp:fd[(5*doy)+2;153]; d:(doy-fd[(153*mp)+2;5])+1; m:mp+3-12*(mp>9); y:y+(m<3); (y;m;d)}
pdate::{[s] n:#s; if[n=10; :(0j$s@0 1 2 3;0j$s@5 6;0j$s@8 9)]; if[n=8; :(0j$s@0 1 2 3;0j$s@4 5;0j$s@6 7)]; '"DATE FORMAT"}
ymd2d::{[n] y:n div 10000; m:(n div 100)-100*y; d:(n-(10000*y))-(100*m); y2d[y;m;d]}
date::{[x] t:4:x; if[(t=(-3))|(t=3); p:pdate[$[t=3; ,x; x]]; :y2d[p@0;p@1;p@2]]; if[(t=1)|(t=8)|(t=(-1))|(t=(-8)); :ymd2d[x]]; if[((t=(-4))|(t=0)); :{date x}'x]; '"DATE FORMAT"}
fmtdate1::{[dn] p:d2y[dn]; (padn[4;p@0]),"-",(padn[2;p@1]),"-",(padn[2;p@2])}
dfmt::{[x] $[isat[x]; fmtdate1[x]; {fmtdate1 x}'x]}
dparts::{[dn] d2y[dn]}
ptime::{[s] n:#s; if[n<8; '"TIME FORMAT"]; h:0j$s@0 1; mi:0j$s@3 4; se:0j$s@6 7; ms:0j; if[n>8; if[(s@8)="."; fs:s@(9+!(n-9)); if[(#fs)>3; fs:3#fs]; while[(#fs)<3; fs:fs,"0"]; ms:0j$fs]]; (((h*60)+mi)*60000)+(se*1000)+ms}
time::{[x] t:4:x; if[(t=(-3))|(t=3); :ptime[$[t=3; ,x; x]]]; if[t=0; :{time x}'x]; x}
tfmt1::{[ms] h:fd[ms;3600000]; r:ms-h*3600000; mi:fd[r;60000]; r:r-mi*60000; se:fd[r;1000]; ml:r-se*1000; (padn[2;h]),":",(padn[2;mi]),":",(padn[2;se]),".",(padn[3;ml])}
tfmt::{[x] $[isat[x]; tfmt1[x]; {tfmt1 x}'x]}
tparts::{[ms] h:fd[ms;3600000]; r:ms-h*3600000; mi:fd[r;60000]; r:r-mi*60000; se:fd[r;1000]; ml:r-se*1000; (h;mi;se;ml)}
pts::{[s] n:#s; if[n>0; if[(s@(n-1))="Z"; s:(-1)_s; n:n-1]; if[(s@(n-1))="z"; s:(-1)_s; n:n-1]]; if[n<19; '"TIMESTAMP FORMAT"]; p:pdate[s@(0+!10)]; d:y2d[p@0;p@1;p@2]; h:0j$s@11 12; mi:0j$s@14 15; se:0j$s@17 18; ns:0j; if[n>19; if[(s@19)="."; fs:s@(20+!(n-20)); if[(#fs)>9; fs:9#fs]; while[(#fs)<9; fs:fs,"0"]; ns:0j$fs]]; (d*dayns)+(h*3600000000000j)+(mi*60000000000j)+(se*1000000000j)+ns}
ts::{[x] t:4:x; if[(t=(-3))|(t=3); :pts[$[t=3; ,x; x]]]; if[t=0; :{ts x}'x]; x}
tsparts::{[ns] d:fd[ns;dayns]; rem:ns-d*dayns; h:fd[rem;3600000000000j]; rem:rem-h*3600000000000j; mi:fd[rem;60000000000j]; rem:rem-mi*60000000000j; se:fd[rem;1000000000j]; nn:rem-se*1000000000j; (d;h;mi;se;nn)}
tsfmt1::{[ns] p:tsparts[ns]; (fmtdate1[p@0]),"T",(padn[2;p@1]),":",(padn[2;p@2]),":",(padn[2;p@3]),".",(padn[9;p@4])}
tsfmt::{[x] $[isat[x]; tsfmt1[x]; {tsfmt1 x}'x]}
tsdate::{[ns] fd[ns;dayns]}
tstime::{[ns] d:fd[ns;dayns]; fd[ns-d*dayns;1000000j]}
tsfrom::{[d;h;mi;se;nn] (d*dayns)+(h*3600000000000j)+(mi*60000000000j)+(se*1000000000j)+nn}
mkts::{[d;tms] (d*dayns)+tms*msns}
addmonths::{[dn;n] p:d2y[dn]; total:(((p@0)*12)+(p@1)-1)+n; y2:fd[total;12]; m2:total-y2*12; mo:m2+1; d0:p@2; nm:$[mo=12;1;mo+1]; ny:$[mo=12;y2+1;y2]; lastd:(y2d[ny;nm;1]-y2d[y2;mo;1]); dd:$[d0<lastd; d0; lastd]; y2d[y2;mo;dd]}

/ ---- window join (wj): w[0..1] offsets + t rows; q rows aggregated ----
rmq::{[vals;lo;hi;ismin] m:#vals; n:#lo; res:n#defsc[vals]; if[m=0; :res]; st:kv 0#0; st:st,,vals; step:1; while[~((step*2)>m); prev:st@((#st)-1); n2:(m-(step*2))+1; aa:prev@(!n2); bb:prev@(step+!n2); cur:$[ismin; aa&bb; aa|bb]; st:st,,cur; step:step*2]; ln:hi-lo; lv:n#0; l:0; stp:1; while[~((stp)>m); mk:&(~(stp>ln)); if[(#mk)>0; lv[mk]:l]; l+:1; stp:stp*2]; l:0; pw:1; while[l<#st; mk:&((lv=l)&(ln>0)); if[(#mk)>0; row:st@l; v1:row@(lo@mk); v2:row@((hi@mk)-pw); res[mk]:$[ismin; v1&v2; v1|v2]]; l+:1; pw:pw*2]; res}
wjnorm::{[aggs] ns:0#`a; ops:0#`a; cs:0#`a; i:0; while[i<#aggs; it:aggs@i; if[(#it)=3; nm:it@0; op:it@1; cl:it@2]; if[(#it)=2; op:it@0; cl:it@1; nm:cl]; ns:ns,nm; ops:ops,op; cs:cs,cl; i+:1]; (ns;ops;cs)}
takecol::{[t;c;ix] t[c]@ix}
subv::{[a;b] a-b}
divv::{[a;b] a%b}
prefixv::{[vals] $[((4:vals)=(-2))|((4:vals)=2); (0.0,+\vals); (0j,+\vals)]}
avgfix::{[rr;z] @[rr;z;:;0.0]}
wjcol::{[qs;idx2;tc;lo;hi;op;col;n1] $[(op~`count); 0j+subv[hi;lo]; wjcolv[takecol[qs;col;idx2];lo;hi;op]]}
wjcolv::{[vals;lo;hi;op] $[(op~`sum)|(op~`avg); wjcolsum[prefixv[vals];lo;hi;op]; $[(op~`min); rmq[vals;lo;hi;1]; $[(op~`max); rmq[vals;lo;hi;0]; wjcolfl[vals;lo;hi;op]]]]}
wjcolsum::{[ps;lo;hi;op] $[(op~`sum); subv[atv[ps;hi];atv[ps;lo]]; avgfix[divv[subv[atv[ps;hi];atv[ps;lo]];subv[hi;lo]];wherev[subv[hi;lo]=0]]]}
wjcolfl::{[vals;lo;hi;op] rr:(#lo)#defsc[vals]; mk:&(hi>lo); if[(#mk)>0; if[op~`first; rr[mk]:vals@(lo@mk)]; if[op~`last; rr[mk]:vals@((hi@mk)-1)]]; :rr}
wjinit::{[qs;n1;ops;cs] oc:kv 0#0; j:0; while[j<#ops; ty:ops@j; col:encnm[cs@j]; if[ty~`count; oc:oc,,(n1#0j)]; if[~(ty~`count); if[ty~`avg; oc:oc,,(n1#0.0)]; if[~((ty~`count)|(ty~`avg)); oc:oc,,(n1#defsc[qs[col]])]]; j+:1]; oc}
wjrun::{[t;qs;oc;nms;ops;cs;tc;w0;w1;hs;sc]
  n1:nrows[t]; gi:kv 0#0; gq:kv 0#0; glo:kv 0#0; ghi:kv 0#0;
  if[hs=0;
    yt:t[tc]; st:qs[tc];
    gi:gi,,(!n1); gq:gq,,(!nrows[qs]);
    glo:glo,,binl[st;yt+w0]; ghi:ghi,,binl[st;yt+w1+1]];
  if[hs=1;
    grq:=qs[sc]; uvq:?qs[sc]; grt:=t[sc]; uvt:?t[sc];
    g:0;
    while[g<#grt;
      idx1:grt@g; h:uvq?(uvt@g);
      if[h<#grq;
        idx2:grq@h; yt:t[tc]@idx1; st:qs[tc]@idx2;
        gi:gi,,idx1; gq:gq,,idx2;
        glo:glo,,binl[st;yt+w0]; ghi:ghi,,binl[st;yt+w1+1]];
      g+:1]];
  out:kv 0#0; j:0;
  while[j<#ops;
    op:ops@j; colv:atv[oc;j]; k:0;
    while[k<#gi;
      colv[gi@k]:wjcol[qs;gq@k;tc;glo@k;ghi@k;op;cs@j;cnt[gi@k]];
      k+:1];
    out:out,,colv; j+:1];
  out}
wjout::{[t;qs;oc;nms;ops;cs] $[hasty[t]; wjoutold[t;qs;oc;nms;ops;cs]; wjoutfast[t;oc;nms]]}
wjoutfast::{[t;oc;nms] mk[uniqfrom[encnames[nms];ckeys[t]];catl[tcols[t;ckeys[t]];oc]]}
wjoutold::{[t;qs;oc;nms;ops;cs] out:.(); ks:ckeys[t]; i:0; while[i<#ks; out:putraw[out;ks@i;t[ks@i]]; i+:1]; okn:0#`a; j:0; while[j<#nms; nm:uniqnm[encnm[nms@j];ckeys[out]]; okn:okn,,nm; out:putraw[out;nm;oc@j]; j+:1]; if[hasty[t]; scd:.(); i:0; while[i<#ks; ck:ks@i; scd:putraw[scd;ck;tycol[t;ck]]; i+:1]; j:0; while[j<#nms; ck:okn@j; ty:$[(ops@j)~`count; `i; $[(ops@j)~`avg; `f; tyof[qs;encnm[cs@j]]]]; if[(ty~`); ty:ctype[out[ck]]]; scd:putraw[scd;ck;ty]; j+:1]; out:withsch[out;scd]]; out}
wj::{[w;t;q;tc0;sc0;aggs] tc:encnm[tc0]; hs:$[((4:sc0)=6);0;1]; sc:$[hs;encnm[sc0]; `]; wa:wjnorm[aggs]; nms:wa@0; ops:wa@1; cs:wa@2; n1:nrows[t]; qs:$[hs; xasc[q;(sc;tc)]; xasc[q;,tc]]; oc:wjinit[qs;n1;ops;cs]; w0:w@0; w1:w@1; oc:wjrun[t;qs;oc;nms;ops;cs;tc;w0;w1;hs;sc]; wjout[t;qs;oc;nms;ops;cs]}

/ ---- direct gk bindings for hot gkapldb APL wrappers ----
.k.gkapl.dstrip::.k.gkapldb.stripmeta
