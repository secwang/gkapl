/ gkapl database core: q/kdb-style table operations in its own gkapldb namespace.
/ Tables are gk dictionaries (column name -> typed column vector).
/ All identifiers are lowercase kstyle names (gk has no underscore identifiers).
emp::kv[0#0]
bcast::{[n;v] $[((4:v)>0); n#v; v]}
firstofl::{[v] $[((4:v)>0); v; *v]}
tcols::{[t;ks] tcolsgo[t;ks;emp;0]}
tcolsgo::{[t;ks;cols;i] $[i=#ks; cols; tcolsgo[t;ks;appendl[cols;t[ks@i]];i+1]]}
encnames::{[ns] encnm'ns}
extcol::{[c;idx] (c,defsc[c])@idx}
excols::{[t;ks;idx] excolsgo[t;ks;idx;emp;0]}
excolsgo::{[t;ks;idx;cols;i] $[i=#ks; cols; excolsgo[t;ks;idx;appendl[cols;extcol[t[ks@i];idx]];i+1]]}


lc::{[s] bs:ic $s; ci bs+32*((bs>64)&(bs<91))}
hexd::"0123456789abcdef"
hxb::ic hexd
hexv::{[b] $[((b>47)&(b<58)); b-48; b-87]}
inlist::{[x;xs] x in xs}
isnone::{[x] $[(4:x)=6;1; $[((4:x)=0)|((4:x)<0); ((#x)=0); 0]]}
issym::{[x] ((4:x)=4)}

/ ---- identifier encoding (gk dict keys are alphanumeric only) ----
encnm::{[x] t:4:x; s:$[((t=4)|(t=(-4))); $x; $[((t=3)|(t=(-3))); $x; x]]; ck:`$s; vz:nmc[ck]; if[~(nul~vz); :vz]; s:lc[s]; bs:ic $s; n:#bs; if[n=0; v:`$""; nmc::@[nmc;ck;:;v]; :v]; let:((bs>96)&(bs<123)); dig:((bs>47)&(bs<58)); ok:let|dig; ok[0]:let@0; if[&/ok; v:`$s; nmc::@[nmc;ck;:;v]; :v]; ln:1+2*~ok; pp:(+\ln)-ln; out:((+/ln)#0); out[pp@&ok]:bs@&ok; up:pp@&~ok; ub:bs@&~ok; out[up]:88; out[(up+1)]:hxb@(ub div 16); out[(up+2)]:hxb@(ub!16); v:`$ci out; nmc::@[nmc;ck;:;v]; v}
decnm::{[k] s:$[((4:k)=4)|((4:k)=(-4)); $k; k]; bs:ic $s; n:#bs; if[~(88 in bs); :ci bs]; o:""; i:0; while[i<n; b:bs@i; if[(b=88)&((i+2)<n); o:o,(ci !256)[0j+((16*hexv[bs@(i+1)])+hexv[bs@(i+2)])]; i+:2]; if[(b=88)&~((i+2)<n); o:o,"X"]; if[~(b=88); o:o,(ci !256)[b]]; i+:1]; :o}
decsym::{[k] `$decnm[k]}
declist::{[ks] o:0#`a; i:0; while[i<#ks; o:o,decsym[ks@i]; i+:1]; o}

/ ---- table registry ----
tbls::.()
nmc::.()
tabs::{[] declist[!tbls]}
has::{[nm] inlist[encnm[nm];!tbls]}
get::{[nm] k:encnm[nm]; if[~(inlist[k;!tbls]); '"GDB NO SUCH TABLE"]; tbls[k]}
set::{[nm;t] tbls::@[tbls;encnm[nm];:;t]; t}
dtab::{[nm] k:encnm[nm]; if[~(inlist[k;!tbls]); '"GDB NO SUCH TABLE"']; t:tbls[k]; ks:!tbls; vls:tbls[]; m:&~(ks=k); tbls::mk[ks@&m;vls@&m]; t}

/ ---- table primitives ----
mk::{[ks;vls] .+(ks;vls)}
mkcolsk::{[ks] t:4:ks; l:$[((t=3)|(t=(-3))|(t=4)); ,ks; ks]; :encnm'l}
nrows::{[t] nrows1[t;ckeys[t]]}
nrows1::{[t;ks] $[(#ks)=0; 0; #(t[ks@0])]}
firstrow::{[t] 0.0+{firstval[t[x]]}'ckeys[t]}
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
tystd::{[x] s:lc[$x]; $[inlist[s;("date";,"d")]; `d; $[inlist[s;("time";,"t")]; `t; $[inlist[s;("timestamp";"ts";,"p")]; `p; $[inlist[s;("int";,"i")]; `i; $[inlist[s;("float";,"f")]; `f; $[inlist[s;("sym";"symbol";,"s")]; `s; `i]]]]]]}
castty::{[ty;v] $[(ty=`d); date[v]; $[(ty=`t); time[v]; $[(ty=`p); ts[v]; $[(ty=`i); toi[v]; $[(ty=`f); tof[v]; $[(ty=`s); tos[v]; v]]]]]]}
coercety::{[ty;v] t:4:v; $[((t=3)|(t=(-3))); $[(ty=`d); date[v]; $[(ty=`t); time[v]; $[(ty=`p); ts[v]; v]]]; $[(t=0); {coercety[ty;x]}'v; $[(ty=`i); toi[v]; $[(ty=`f); tof[v]; $[(ty=`s); tos[v]; v]]]]]}
mkty::{[ks;tys;vls] ks2:0#`a; sc:.(); vals:kv 0#0; i:0; while[i<#ks; ck:encnm[ks@i]; ty:tystd[tys@i]; ks2:ks2,,ck; sc:putraw[sc;ck;ty]; vals:vals,,castty[ty;vls@i]; i+:1]; withsch[mk[ks2;vals];sc]}
emptyty::{[ks;tys] ks2:0#`a; sc:.(); vals:kv 0#0; i:0; while[i<#ks; ck:encnm[ks@i]; ty:tystd[tys@i]; ks2:ks2,,ck; sc:putraw[sc;ck;ty]; emp:$[(ty=`i);0#0j;$[(ty=`f);0#0.0;$[(ty=`t);0#0j;$[(ty=`d);0#0j;$[(ty=`p);0#0j;0#`a]]]]]; vals:vals,,emp; i+:1]; withsch[mk[ks2;vals];sc]}
setraw::{[k;t] tbls::@[tbls;k;:;t]; t}
slice::{[t;idx] slicen[nrows[t];t;idx]}
slicen::{[n;t;idx] if[n=0; :t]; if[((#idx)=n); if[&/(idx=!n); :t]]; :slicen0[t;idx]}
slicen0::{[t;idx] withsch[mk[ckeys[t];cols[t;ckeys[t];idx]];schof[t]]}
cols::{[t;ks;idx] $[((#idx)=0); {0#t[x]}'ks; {t[x]@idx}'ks]}

/ ---- expression / mask helpers ----
isname::{[e] t:4:e; ((t=4)|(t=3)|(t=(-3)))}
isepair::{[e] r:0; if[((4:e)=0)&((#e)=2); if[isname[e@0]; if[(issym[e@0])|(((4:e@1)=7)|$[((4:e@1)=0);$[((#e@1)>1);$[((#e@1)<5);$[((4:((e@1)@0))=7);((4:((e@1)@1))=7);0];0];0];0]); r:1]]]; r}
expr::{[e;t] $[(4:e)=7; e[t]; $[$[((4:e)=0);$[((#e)>1);$[((#e)<5);$[((4:((e)@0))=7);((4:((e)@1))=7);0];0];0];0]; .k.gkapl.ap1[e;t]; $[isname[e]; atcol[t;e]; e]]]}
mask::{[t;w] $[isnone[w]; (nrows[t])#1; $[isname[w]; atcol[t;w]; $[(4:w)=7; w[t]; $[$[((4:w)=0);$[((#w)>1);$[((#w)<5);$[((4:((w)@0))=7);((4:((w)@1))=7);0];0];0];0]; .k.gkapl.ap1[w;t]; $[((4:w)>0); (nrows[t])#w; w]]]]]}
uniqnm::{[nm;used] r:nm; j:2; while[inlist[r;used]; r:`$((($nm)),($j)); j+:1]; r}

/ ---- spec normalization ----
specitems::{[ag] if[(4:ag)=5; :((!ag);ag[])]; if[((4:ag)=7)|$[((4:ag)=0);$[((#ag)>1);$[((#ag)<5);$[((4:((ag)@0))=7);((4:((ag)@1))=7);0];0];0];0]; :(1#,nul;1#,ag)]; if[isname[ag]; :(1#,ag;1#,ag)]; if[(4:ag)=(-4); ns:0#`a; xs:kv 0#0; i:0; while[i<#ag; ns:ns,,ag@i; xs:xs,,ag@i; i+:1]; :(ns;xs)]; if[isepair[ag]; :(1#,ag@0;1#,ag@1)]; nms:kv 0#0; exs:kv 0#0; i:0; while[i<#ag; e:ag@i; if[isepair[e]; nms:nms,,e@0; exs:exs,,e@1]; if[~isepair[e]; nms:nms,,nul; exs:exs,,e]; i+:1]; (nms;exs)}
normex::{[ag] if[((4:ag)=0)&((#ag)>0); ok:1; i:0; while[i<#ag; t:4:(ag@i); if[~((t=4)|(t=3)|(t=(-3))); ok:0]; i+:1]; if[ok; on:0#`a; ox:kv 0#0; i:0; while[i<#ag; e:ag@i; nm:encnm[e]; if[(#on)>0; if[(on?nm)<(#on); nm:uniqnm[nm;on]]]; on:on,,nm; ox:ox,,e; i+:1]; :(on;ox)]]; sp:specitems[ag]; nms:sp@0; exs:sp@1; on:0#`a; ox:kv 0#0; c:0; i:0; while[i<#exs; e:exs@i; nm:$[((nms@i)~nul); $[isname[e]; encnm[e]; `$("c",$c)]; encnm[nms@i]]; if[(nms@i)~nul; c+:1]; nm:uniqnm[nm;on]; on:on,,nm; ox:ox,,e; i+:1]; (on;ox)}
normby::{[by] if[isnone[by]; :(0#`a;kv 0#0)]; if[isname[by]; :(,(encnm[by]);,by)]; if[((4:by)=7)|$[((4:by)=0);$[((#by)>1);$[((#by)<5);$[((4:((by)@0))=7);((4:((by)@1))=7);0];0];0];0]; :(1#`k1;1#,,by)]; if[(4:by)=(-4); :(encnm'by;by)]; if[isepair[by]; :(,(encnm[by@0]);,(by@1))]; ns:0#`a; xs:kv 0#0; i:0; while[i<#by; e:by@i; if[isepair[e]; ns:ns,,encnm[e@0]; xs:xs,,e@1]; if[~isepair[e]; ns:ns,,$[isname[e]; encnm[e]; `$("k",$i+1)]; xs:xs,,e]; i+:1]; (ns;xs)}

/ ---- grouping ----
grp::{[ks] $[(#ks)=1; grpq[ks@0]; grpm[ks]]}
grpq::{[k0] $[((#k0)=0); (emp;emp); (,?k0;=k0)]}
gkt::{[gk0;nk;ng] o:kv 0#0; j:0; while[j<nk; col:kv 0#0; g:0; while[g<ng; col:col,,(gk0@g)@j; g+:1]; o:o,,col; j+:1]; o}
grpm::{[ks] n:#(ks@0); gk:kv 0#0; gr:kv 0#0; i:0; while[i<n; key:kv 0#0; j:0; while[j<#ks; key:key,,(ks@j)@i; j+:1]; fg:-1; g:0; while[g<#gk; if[key~gk@g; fg:g]; g+:1]; if[fg<0; gk:gk,,key; gr:gr,,,i]; if[~(fg<0); gr[fg]:gr[fg],i]; i+:1]; (gkt[gk;#ks;#gk];gr)}

/ ---- select / exec ----
selplain::{[ft;an;ae] outcols[ft;0;an;ae;1;nrows[ft]]}
selv::{[v;idx;allr;n] $[((4:v)>0); n#v; $[allr; v; v@idx]]}
outty::{[sct;e;ck;v] $[isname[e]; $[(nul~sct[ck]); ctype[v]; $[(sct[ck]~`); ctype[v]; sct[ck]]]; ctype[v]]}
outcol::{[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;e;ck;v] outcols0[t;idx;an;ae;allr;n;hn;sct;i+1;nn;appendl[outv;v];appendty[hn;tyv;sct;e;ck;v]]}
outcols0::{[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv] $[i=nn; $[hn; withsch[mk[an;outv];mk[an;tyv]]; mk[an;outv]]; $[isname[ae@i]; outcol[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;ae@i;an@i;selv[t[an@i];idx;allr;n]]; outcol[t;idx;an;ae;allr;n;hn;sct;i;nn;outv;tyv;ae@i;an@i;selv[expr[ae@i;t];idx;allr;n]]]]}
cnt::{[v] #v}
appendl::{[l;x] l,,x}
catl::{[a;b] a,b}
atv::{[v;i] v@i}
wherev::{[v] &v}
appendty::{[hn;tyv;sct;e;ck;v] $[hn; appendl[tyv;outty[sct;e;ck;v]]; tyv]}
wmask::{[t;w] $[isnone[w]; (nrows[t])#1; mask[t;w]]}
outcols::{[t;idx;an;ae;allr;n] outcols0[t;idx;an;ae;allr;n;hasty[t];schof[t];0;cnt[an];emp;emp]}
acolgo::{[ft;ae;gr;ng;col;g] $[g=ng; col; acolgo[ft;ae;gr;ng;appendl[col;firstofl[expr[ae;slice[ft;gr@g]]]];g+1]]}
acolbuild::{[ft;ae;gr;ng] $[ng=0; kv[0#0]; acolgo[ft;ae;gr;ng;emp;0]]}
byknm::{[bnm;i] $[i<#bnm; bnm@i; `$('k',$(i+1))]}
bykgn::{[i;j] `$((('k',$(i+1)),'x',$j))}
bykraw::{[ft;bex;i] $[isname[bex@i]; atcol[ft;bex@i]; expr[bex@i;ft]]}
bykeys::{[ft;bn] byk[ft;bn@0;bn@1;nrows[ft];emp;emp;0]}
byk::{[ft;bnm;bex;n;kg;kon;i] $[(i=#bex); (kg;kon); byk1[ft;bnm;bex;n;kg;kon;i;bykraw[ft;bex;i]]]}
byk1::{[ft;bnm;bex;n;kg;kon;i;v] $[(4:v)=0; bykl[ft;bnm;bex;n;kg;kon;i;v;0]; byk2[ft;bnm;bex;n;kg;kon;i;bcast[n;v]]]}
byk2::{[ft;bnm;bex;n;kg;kon;i;v] byk[ft;bnm;bex;n;kg,,v;kon,,uniqnm[byknm[bnm;i];kon];i+1]}
bykl::{[ft;bnm;bex;n;kg;kon;i;v;j] $[j=#v; byk[ft;bnm;bex;n;kg;kon;i+1]; bykl[ft;bnm;bex;n;kg,,bcast[n;v@j];kon,,uniqnm[bykgn[i;j];kon];i;v;j+1]]}
unqg::{[ns;used;i] $[i=#ns; used; unqg[ns;used,,uniqnm[ns@i;used];i+1]]}
uniqnames::{[ns] unqg[ns;0#`a;0]}
uniqfrom::{[ns;used] unqg[ns;used;0]}
acols1::{[slices;e] ,/{firstofl[expr[e;x]]}'slices}
acolsgo::{[slices;ae;acols;j] $[j=#ae; acols; acolsgo[slices;ae;appendl[acols;acols1[slices;ae@j]];j+1]]}
sg1::{[ft;an;ae;bks] sg2[uniqfrom[an;uniqnames[bks@1]];grp[bks@0];ft;ae]}
sg2::{[ok;gs;ft;ae] $[((#ae)=0); mk[ok;gs@0]; mk[ok;(gs@0),acolsgo[mkslices[ft;gs@1];ae;emp;0]]]}
mkslices::{[ft;gr] (slice[ft;])'gr}
selgrpfast::{[ft;by;an;ae] sg1[ft;an;ae;bykeys[ft;normby[by]]]}
selgrp::{[ft;by;an;ae] $[hasty[ft]; selgrpold[ft;by;an;ae]; selgrpfast[ft;by;an;ae]]}
selgrpold::{[ft;by;an;ae] bn:normby[by]; bks:bykeys[ft;bn]; kg:bks@0; kon:bks@1; gs:grp[kg]; gk:gs@0; gr:gs@1; ng:#gr; outk:0#`a; outv:kv 0#0; j:0; while[j<#kon; nm:uniqnm[kon@j;outk]; outk:outk,,nm; outv:outv,,gk@j; j+:1]; j:0; while[j<#ae; nm:uniqnm[an@j;outk]; outk:outk,,nm; outv:outv,,acolbuild[ft;ae@j;gr;ng]; j+:1]; o:mk[outk;outv]; if[hasty[ft]; sc:.(); j:0; while[j<#outk; ck:outk@j; ty:$[(j<#kon); tyof[ft;ck]; $[(j-#kon)<#ae; $[isname[ae@(j-#kon)]; tyof[ft;encnm[ae@(j-#kon)]]; `]; `]]; if[(ty~`); ty:ctype[o[ck]]]; sc:putraw[sc;ck;ty]; j+:1]; o:withsch[o;sc]]; o}
mnorm::{[t;mt] $[((4:mt)>0); (nrows[t])#mt; mt]}
maybeslice::{[t;mt] $[((#mt)=0)|(&/(mt=1)); t; slice[t;wherev[mt]]]}
sel0::{[t;w;by;ex] $[isnone[by]; selw[t;w;ex@0;ex@1]; selgrp[maybeslice[t;mnorm[t;wmask[t;w]]];by;ex@0;ex@1]]}
selw::{[t;w;an;ae] $[isnone[w]; selplain[t;an;ae]; selwt[t;an;ae;mnorm[t;mask[t;w]]]]}
selwt::{[t;an;ae;mt] $[((~((4:mt)>0))&((#mt)=(nrows[t]))); selidx[t;an;ae;mt;wherev[mt]]; selplain[maybeslice[t;mt];an;ae]]}
selidx::{[t;an;ae;mt;idx] $[((#mt)=0)|((#idx)=(nrows[t])); selplain[t;an;ae]; outcols[t;idx;an;ae;0;cnt[idx]]]}
sel::{[t;w;by;ag] sel0[t;w;by;normex[ag]]}
execw::{[t;w;e] $[isnone[w]; $[isname[e]; atcol[t;e]; expr[e;t]]; execn[maybeslice[t;mnorm[t;mask[t;w]]];e]]}
execn::{[ft;e] $[isname[e]; atcol[ft;e]; expr[e;ft]]}
exec::{[t;w;by;e] $[isnone[by]; execw[t;w;e]; selgrp[maybeslice[t;mnorm[t;wmask[t;w]]];by;1#`x;,e]]}

/ ---- casts / update / delete / insert ----
toi::{[v] t:4:v; $[(t=8)|(t=(-8)); v; $[(t=1)|(t=(-1)); 0j+v; $[(t=2)|(t=(-2)); 0j+_v; $[(t=3)|(t=(-3)); 0j$v; $[(t=4)|(t=(-4)); 0j$$v; v]]]]]}
tof::{[v] t:4:v; $[(t=2)|(t=(-2)); v; $[(t=1)|(t=(-1))|(t=8)|(t=(-8)); 0.0+v; $[(t=3)|(t=(-3)); 0.0$v; $[(t=4)|(t=(-4)); 0.0$$v; v]]]]}
tos::{[v] t:4:v; $[(t=4)|(t=(-4)); v; $[(t=3)|(t=(-3)); `$v; `$$v]]}
castv::{[v;c] t:4:c; $[(t=(-8)); toi[v]; $[(t=(-2)); tof[v]; $[(t=(-4)); tos[v]; v]]]}
defsc::{[c] $[((4:c)=(-8)); 0j; $[((4:c)=(-2)); 0.0; $[((4:c)=(-4)); `$""; 0j]]]}
normprops::{[pr] if[(4:pr)=5; :((!pr);pr[])]; if[((4:pr)=0)&((#pr)=2)&isname[pr@0]; :(1#,(pr@0);1#,(pr@1))]; ns:kv 0#0; xs:kv 0#0; i:0; while[i<#pr; e:pr@i; ns:ns,,e@0; xs:xs,,e@1; i+:1]; (ns;xs)}
isupdscalar::{[pr] $[((4:pr)=0); $[((#pr)=2); (isname[pr@0])&(((4:pr@1)>0)); 0]; 0]}
us1::{[t;pr;ck;idx] $[(#idx)=0; t; us2[t;pr;ck;t[ck];idx;tyof[t;ck]]]}
amdc::{[c;idx;nv] @[c;idx;:;nv]}
us2::{[t;pr;ck;c;idx;ty] putcol[t;pr@0;amdc[c;idx;bcast[cnt[idx];uscast[pr;c;ty]]]]}
uscast::{[pr;c;ty] $[ty~`; castv[pr@1;c]; coercety[ty;pr@1]]}
updscalar::{[t;w;pr] $[inlist[encnm[pr@0];ckeys[t]]; us1[t;pr;encnm[pr@0];wherev[mnorm[t;mask[t;w]]]]; updold[t;w;pr]]}
upd::{[t;w;pr] $[isupdscalar[pr]; updscalar[t;w;pr]; updold[t;w;pr]]}
updold::{[t;w;pr] if[((4:pr)=0)&((#pr)=2)&isname[pr@0]&((4:pr@1)>0); cn:pr@0; ck:encnm[cn]; kcols:ckeys[t]; if[inlist[ck;kcols]; mt:mask[t;w]; mt:$[((4:mt)>0); (nrows[t])#mt; mt]; idx:&mt; if[(#idx)=0; :t]; c:t[ck]; ty:tyof[t;ck]; nv:$[(ty~`); castv[pr@1;c]; coercety[ty;pr@1]]; if[((4:nv)>0); nv:(#idx)#nv]; c[idx]:nv; :putcol[t;cn;c]]]; mt:mask[t;w]; idx:&mt; ft:slice[t;idx]; np:normprops[pr]; ns:np@0; xs:np@1; i:0; while[i<#xs; cn:ns@i; e:xs@i; v:$[isname[e]; ft[ck]; expr[e;ft]]; if[((4:v)>0); v:(#idx)#v]; ck:encnm[cn]; kcols:ckeys[t]; if[inlist[ck;kcols]; c:t[ck]; ty:tyof[t;ck]; nv:$[(ty~`); castv[v;c]; coercety[ty;v]]; if[(#idx)>0; c[idx]:nv]; t:putcol[t;cn;c]]; if[~(inlist[ck;kcols]); tt:4:v; def:$[(tt=(-2)); 0.0; $[(tt=(-4)); `$""; $[(tt=1)|(tt=(-1)); 0; 0j]]]; base:(nrows[t])#def; if[(#idx)>0; base[idx]:v]; t:putcol[t;cn;base]; if[hasty[t]; sc:schof[t]; sc:putraw[sc;ck;ctype[base]]; t:withsch[t;sc]]]; i+:1]; t}
dlt::{[t;w] dlt1[t;mask[t;w]]}
dlt1::{[t;mt] dlt2[t;mnorm[t;mt]]}
dlt2::{[t;mt] slice[t;&(~mt)]}
vlen::{[v] t:4:v; $[((t=4)|(t=3)|(t=(-3))); 1; $[((t=0)|(t=1)|(t=2)|(t=8)|(t=(-1))|(t=(-2))|(t=(-8))|(t=(-4))); #v; 1]]}
tyfor::{[hn;sc;ck] $[hn; sc[ck]; `]}
tynorm::{[ty] $[nul~ty; `; ty]}
inscast::{[vl;c;ty] $[(ty~`); castv[vl;c]; coercety[ty;vl]]}
maxi::{[a;b] $[a>b; a; b]}
maxlen::{[vls] maxl[vls;0;0]}
maxl::{[vls;m;i] $[i=#vls; m; maxl[vls;maxi[m;vlen[vls@i]];i+1]]}
insdk::{[ks;t;vks;vls;nv;hn;sc;cols;i] $[i=#ks; $[hn; withsch[mk[ks;cols];sc]; mk[ks;cols]]; insdk[ks;t;vks;vls;nv;hn;sc;appendl[cols;insdictcol[t;vks;vls;nv;hn;sc;ks@i]];i+1]]}
insdictcol::{[t;vks;vls;nv;hn;sc;ck] insdc2[t[ck];vls;nv;hn;sc;ck;vks?ck]}
insrow::{[vls;pos;nv;c] $[pos<#vls; bcast[nv;vls@pos]; nv#defsc[c]]}
insdc2::{[c;vls;nv;hn;sc;ck;pos] c,inscast[insrow[vls;pos;nv;c];c;tynorm[tyfor[hn;sc;ck]]]}
insdict::{[t;v;hn;sc] insdk[ckeys[t];t;ckeys[v];tcols[v;ckeys[v]];1|maxlen[tcols[v;ckeys[v]]];hn;sc;emp;0]}
insvgo::{[ks;t;v;hn;sc;cols;i] $[i=#ks; $[hn; withsch[mk[ks;cols];sc]; mk[ks;cols]]; insvgo[ks;t;v;hn;sc;appendl[cols;insvcol[t[ks@i];v;i;hn;sc;ks@i]];i+1]]}
insval::{[v;i;c] $[i<#v; v@i; defsc[c]]}
insvcol::{[c;v;i;hn;sc;ck] c,inscast[enl[insval[v;i;c]];c;tynorm[tyfor[hn;sc;ck]]]}
enl::{[x] $[((4:x)>0); ,x; x]}
insvec::{[t;v;hn;sc] insvgo[ckeys[t];t;v;hn;sc;emp;0]}
ins::{[t;v] $[((4:v)=5); insdict[t;v;hasty[t];schof[t]]; insvec[t;v;hasty[t];schof[t]]]}
/ ---- joins / sorting / metadata ----
keylist::{[k] t:4:k; if[t=6; :0#`a]; if[isname[k]; :1#,encnm[k]]; o:0#`a; i:0; while[i<#k; o:o,,encnm[k@i]; i+:1]; o}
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
xs2::{[t;cs;desc;n] $[n<2; t; xsgo[t;cs;desc;n;xsok[t;cs;desc;0]]]}
xsok::{[t;cs;desc;i] $[i=#cs; 1; xsorted[t[cs@i];desc]&xsok[t;cs;desc;i+1]]}
xsorted::{[c;desc] $[desc; &/(~((1_c)>(-1)_c)); &/(~((1_c)<(-1)_c))]}
xsgo::{[t;cs;desc;n;ok] $[ok; t; slice[t;xsidx[t;cs;desc;enumv[n];dec[cnt[cs]]]]]}
sortkey::{[c;idx;desc] $[desc=1; idx@(>atv[c;idx]); idx@(<atv[c;idx])]}
xsidx::{[t;cs;desc;idx;j] $[j<0; idx; xsidx[t;cs;desc;sortkey[atv[t;atv[cs;j]];idx;desc];j-1]]}
enumv::{[n] !n}
dec::{[x] x-1}
xsort::{[t;cs0;desc] xs2[t;keylist[cs0];desc;nrows[t]]}
xasc::{[t;cs] xsort[t;cs;0]}
xdesc::{[t;cs] xsort[t;cs;1]}
xcols::{[t;cs0] cs:keylist[cs0]; o:$[((#cs)=0); .(); mk[cs;tcols[t;cs]]]; if[hasty[t]; o:withsch[o;mk[cs;tcols[schof[t];cs]]]]; o}
ctype::{[c] tt:4:c; $[(tt=(-8))|(tt=1)|(tt=8)|(tt=(-1)); `i; $[(tt=(-2))|(tt=2); `f; $[(tt=(-4))|(tt=(-3))|(tt=4)|(tt=3); `s; `x]]]}
meta::{[t] ks:ckeys[t]; ty:{tycol[t;x]}'ks; mk[`col`typ`cnt;(declist[ks];ty;nrows[t])]}
fby1::{[t;e;bks] $[((#(bks@0))=1); fbygo[t;e;bks;grp[bks@0]]; fbyold[t;e;bks]]}
fbygo::{[t;e;bks;gs] fbyout[acolbuild[t;e;gs@1;cnt[gs@1]];lookup[atv[gs@0;0];atv[bks@0;0]]]}
fbyout::{[vals;gid] ((,/vals)@gid)}
fbyold::{[t;e;bks] gs:grp[bks@0]; gr:gs@1; n:nrows[t]; vals:acolbuild[t;e;gr;#gr]; out:kv(n#0); g:0; while[g<#gr; out[gr@g]:(#(gr@g))#(vals@g); g+:1]; ,/out}
fby::{[t;by;e] fby1[t;e;bykeys[t;normby[by]]]}

/ ---- persistence / partitions ----
mkdir::{[p] r:"" 8:("mkdir -p ","'",ssr[$p;"'";"'\\''"],"'"); if[~((r@0)=0); '"GDB MKDIR ERROR"']; nul}
sbase::{[p] bs:0j+ic $p; n:#bs; i:n-1; while[(i>0)&(~((bs@i)=47)); i-:1]; st:$[(bs@i)=47; i+1; 0]; o:""; j:st; while[j<n; o:o,(ci !256)[bs@j]; j+:1]; o}
sstripk::{[s] n:#s; r:s; if[n>2; if[((0j+ic $s)@(n-2))=46; if[((0j+ic $s)@(n-1))=107; r:(-2)_s]]]; r}
dfindk::{[p] p:$p; r:@[{[q] !q};p;:]; if[(r@0)=1; '"GDB FIND ERROR"]; ns:r@1; o:kv 0#0; i:0; while[i<#ns; fq:(p,"/"),ns@i; rr:@[{[q] !q};fq;:]; if[(rr@0)=0; o:o,dfindk[fq]]; if[(rr@0)=1; if[(((-2)#fq)~".k"); o:o,,fq]]; i+:1]; o}
findk::{[p] dfindk[$p]}
vstr::{[v] t:4:v; $[((t=4)|(t=(-4))); $v; $[((t=3)|(t=(-3))); $v; $v]]}
uniqv::{[col] uv:0#col; i:0; while[i<#col; v:col@i; fd:0; j:0; while[j<#uv; if[(uv@j)=v; fd:1]; j+:1]; if[fd=0; uv:uv,v]; i+:1]; uv}
concat::{[t1;t2] k1:ckeys[t1]; k2:ckeys[t2]; if[~((#k1)=#k2); '"GDB SCHEMA MISMATCH"]; sc:.(); o:.(); i:0; while[i<#k1; cn:k1@i; if[~(inlist[cn;k2]); '"GDB SCHEMA MISMATCH"]; o:putraw[o;cn;(t1[cn]),t2[cn]]; sc:putraw[sc;cn;tycol[t1;cn]]; i+:1]; if[(hasty[t1])|(hasty[t2]); o:withsch[o;sc]]; o}
savekey::{[path;k] t:tbls[k]; fn:($path),"/",(decnm k),".k"; fn 1:t; k}
saveone::{[path;nm] k:encnm[nm]; mkdir[path]; savekey[path;k]}
saveall::{[path] mkdir[path]; ks:!tbls; i:0; while[i<#ks; savekey[path;ks@i]; i+:1]; tabs[]}
loadall::{[path] fs:findk[path]; n:#fs; acc:.(); i:0; while[i<n; fn:fs@i; t:1:$fn; base:sstripk[sbase[fn]]; nm:encnm[base]; if[inlist[nm;!acc]; t:concat[acc[nm];t]]; acc:putraw[acc;nm;t]; i+:1]; ks:!acc; i:0; while[i<#ks; tbls::@[tbls;ks@i;:;acc[ks@i]]; i+:1]; tabs[]}
loadone::{[path;nm] k:encnm[nm]; fn:($path),"/",(decnm k),".k"; t:1:$fn; setraw[k;t]}
part::{[path;nm;col0] k:encnm[nm]; col:encnm[col0]; t:getraw[k]; ks:ckeys[t]; if[~(inlist[col;ks]); '"GDB NO SUCH COLUMN"]; colv:t[col]; mkdir[path]; if[(#colv)=0; fn:($path),"/",(decnm k),".k"; fn 1:t; :k]; uv:uniqv[colv]; i:0; while[i<#uv; v:uv@i; msk:colv=v; sub:slice[t;&msk]; pvs:$encnm[vstr[v]]; d:($path),"/",(decnm col),"=",pvs; mkdir[d]; fn:d,"/",(decnm k),".k"; fn 1:sub; i+:1]; k}

/ ---- APL bridge dispatcher ----
opnorm::{[op] `$lc[$op]}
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
opdo2::{[o;args] if[o~`tabs; :tabs[]]; if[o~`firstrow; :firstrow[args]]; if[o~`get; :get[args]]; if[o~`set; :set[args@0;args@1]]; if[o~`dtab; :dtab[args]]; if[o~`sel; :selop[args]]; if[o~`exec; :execop[args]]; if[o~`upd; :updop[args]]; if[o~`dlt; :dlt[args@0;args@1]]; if[o~`ins; :ins[args@0;args@1]]; if[o~`lj; :ljop[args]]; if[o~`ij; :ijop[args]]; if[o~`rj; :rjop[args]]; if[o~`aj; :ajop[args]]; if[o~`xasc; :xasc[args@0;args@1]]; if[o~`xdesc; :xdesc[args@0;args@1]]; if[o~`xcols; :xcols[args@0;args@1]]; if[o~`mk; :mkop[args]]; if[o~`emptyty; :emptyop[args]]; if[o~`mkty; :mktyop[args]]; if[o~`meta; :meta[args]]; if[o~`fby; :fbyop[args]]; if[o~`wj; :wj[args@0;args@1;args@2;args@3;args@4;args@5]]; if[o~`saveall; :saveall[$args]]; :opdoold[o;args]}
opdo::{[op;args] $[((4:args)=0); $[((#args)=2); $[isnone[args@0]; opdo2[opnorm[op];args@1]; opdo2[opnorm[op];args]]; opdo2[opnorm[op];args]]; opdo2[opnorm[op];args]]}
opdoold::{[o;args] $[o~`saveone; :saveone[$(args@1);args@0]; o~`loadall; :loadall[$args]; o~`loadone; :loadone[$(args@1);args@0]; o~`part; :part[$(args@2);args@0;args@1]; o~`date; :date[args]; o~`time; :time[args]; o~`ts; :ts[args]; o~`dfmt; :dfmt[args]; o~`tfmt; :tfmt[args]; o~`tsfmt; :tsfmt[args]; o~`dparts; :dparts[args]; o~`tparts; :tparts[args]; o~`tsparts; :tsparts[args]; o~`tsdate; :tsdate[args]; o~`tstime; :tstime[args]; o~`mkts; :mkts[args@0;args@1]; o~`tsfrom; :tsfrom[args@0;args@1;args@2;args@3;args@4]; o~`addmonths; :addmonths[args@1;args@0]; '"GDB UNKNOWN OP"]}
filtmask::{[t;m] m2:$[((4:m)>0); (nrows[t])#m; m]; slice[t;&m2]}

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
dfmt::{[x] $[((4:x)>0); fmtdate1[x]; {fmtdate1 x}'x]}
dparts::{[dn] d2y[dn]}
ptime::{[s] n:#s; if[n<8; '"TIME FORMAT"]; h:0j$s@0 1; mi:0j$s@3 4; se:0j$s@6 7; ms:0j; if[n>8; if[(s@8)="."; fs:s@(9+!(n-9)); if[(#fs)>3; fs:3#fs]; while[(#fs)<3; fs:fs,"0"]; ms:0j$fs]]; (((h*60)+mi)*60000)+(se*1000)+ms}
time::{[x] t:4:x; if[(t=(-3))|(t=3); :ptime[$[t=3; ,x; x]]]; if[t=0; :{time x}'x]; x}
tfmt1::{[ms] h:fd[ms;3600000]; r:ms-h*3600000; mi:fd[r;60000]; r:r-mi*60000; se:fd[r;1000]; ml:r-se*1000; (padn[2;h]),":",(padn[2;mi]),":",(padn[2;se]),".",(padn[3;ml])}
tfmt::{[x] $[((4:x)>0); tfmt1[x]; {tfmt1 x}'x]}
tparts::{[ms] h:fd[ms;3600000]; r:ms-h*3600000; mi:fd[r;60000]; r:r-mi*60000; se:fd[r;1000]; ml:r-se*1000; (h;mi;se;ml)}
pts::{[s] n:#s; if[n>0; if[(s@(n-1))="Z"; s:(-1)_s; n:n-1]; if[(s@(n-1))="z"; s:(-1)_s; n:n-1]]; if[n<19; '"TIMESTAMP FORMAT"]; p:pdate[s@(0+!10)]; d:y2d[p@0;p@1;p@2]; h:0j$s@11 12; mi:0j$s@14 15; se:0j$s@17 18; ns:0j; if[n>19; if[(s@19)="."; fs:s@(20+!(n-20)); if[(#fs)>9; fs:9#fs]; while[(#fs)<9; fs:fs,"0"]; ns:0j$fs]]; (d*dayns)+(h*3600000000000j)+(mi*60000000000j)+(se*1000000000j)+ns}
ts::{[x] t:4:x; if[(t=(-3))|(t=3); :pts[$[t=3; ,x; x]]]; if[t=0; :{ts x}'x]; x}
tsparts::{[ns] d:fd[ns;dayns]; rem:ns-d*dayns; h:fd[rem;3600000000000j]; rem:rem-h*3600000000000j; mi:fd[rem;60000000000j]; rem:rem-mi*60000000000j; se:fd[rem;1000000000j]; nn:rem-se*1000000000j; (d;h;mi;se;nn)}
tsfmt1::{[ns] p:tsparts[ns]; (fmtdate1[p@0]),"T",(padn[2;p@1]),":",(padn[2;p@2]),":",(padn[2;p@3]),".",(padn[9;p@4])}
tsfmt::{[x] $[((4:x)>0); tsfmt1[x]; {tsfmt1 x}'x]}
tsdate::{[ns] fd[ns;dayns]}
tstime::{[ns] d:fd[ns;dayns]; fd[ns-d*dayns;1000000j]}
tsfrom::{[d;h;mi;se;nn] (d*dayns)+(h*3600000000000j)+(mi*60000000000j)+(se*1000000000j)+nn}
mkts::{[d;tms] (d*dayns)+tms*msns}
addmonths::{[dn;n] p:d2y[dn]; total:(((p@0)*12)+(p@1)-1)+n; y2:fd[total;12]; m2:total-y2*12; mo:m2+1; d0:p@2; nm:$[mo=12;1;mo+1]; ny:$[mo=12;y2+1;y2]; lastd:(y2d[ny;nm;1]-y2d[y2;mo;1]); dd:$[d0<lastd; d0; lastd]; y2d[y2;mo;dd]}

/ ---- window join (wj): w[0..1] offsets + t rows; q rows aggregated ----
rmq::{[vals;lo;hi;ismin] m:#vals; n:#lo; res:n#defsc[vals]; if[(m=0)|(n=0); :res]; st:,vals; step:1; while[~((step*2)>m); prev:st@((#st)-1); n2:(m-(step*2))+1; aa:prev@(!n2); bb:prev@(step+!n2); cur:$[ismin; aa&bb; aa|bb]; st:st,,cur; step:step*2]; ln:hi-lo; idx:&(ln>0); if[(#idx)=0; :res]; L:#st; lens:{#x}'st; off:(+\lens)-lens; flat:,/st; lo2:lo@idx; hi2:hi@idx; ln2:ln@idx; lv:$[(L=1); (#ln2)#0; binl[0j+1_2^!L;ln2+1]]; p:_ 2^lv; o:off@lv; v1:flat@(o+lo2); v2:flat@(o+hi2-p); res[idx]:$[ismin; v1&v2; v1|v2]; :res}
wjnorm::{[aggs] ns:0#`a; ops:0#`a; cs:0#`a; i:0; while[i<#aggs; it:aggs@i; if[(#it)=3; nm:it@0; op:it@1; cl:it@2]; if[(#it)=2; op:it@0; cl:it@1; nm:cl]; ns:ns,nm; ops:ops,op; cs:cs,cl; i+:1]; (ns;ops;cs)}
prefixv::{[vals] $[((4:vals)=(-2))|((4:vals)=2); (0.0,+\vals); (0j,+\vals)]}
wjcolv::{[vals;lo;hi;op] $[(op~`sum)|(op~`avg); wjcolsum[prefixv[vals];lo;hi;op]; $[(op~`min); rmq[vals;lo;hi;1]; $[(op~`max); rmq[vals;lo;hi;0]; wjcolfl[vals;lo;hi;op]]]]}
wjcol::{[qs;idx2;col;lo;hi;op] $[(op~`count); 0j+hi-lo; wjcolv[qs[col]@idx2;lo;hi;op]]}
wjcolsum::{[ps;lo;hi;op] s:(ps@hi)-(ps@lo); d:hi-lo; $[(op~`sum); s; @[s%d;&(d=0);:;0.0]]}
wjcolfl::{[vals;lo;hi;op] rr:(#lo)#defsc[vals]; mk:&(hi>lo); if[(#mk)>0; if[op~`first; rr[mk]:vals@(lo@mk)]; if[op~`last; rr[mk]:vals@((hi@mk)-1)]]; :rr}
wjinit::{[qs;n1;ops;cs] oc:kv 0#0; j:0; while[j<#ops; ty:ops@j; oc:oc,,$[(ty~`count); n1#0j; $[(ty~`avg); n1#0.0; n1#defsc[qs[encnm[cs@j]]]]]; j+:1]; oc}
wjrun::{[t;qs;oc;nms;ops;cs;tc;w0;w1;hs;sc] n1:nrows[t]; gi:kv 0#0; gq:kv 0#0; glo:kv 0#0; ghi:kv 0#0; if[hs=0; yt:t[tc]; st:qs[tc]; gi:gi,,(!n1); gq:gq,,(!nrows[qs]); glo:glo,,binl[st;yt+w0]; ghi:ghi,,binl[st;yt+w1+1]]; if[hs=1; grq:=qs[sc]; uvq:?qs[sc]; grt:=t[sc]; uvt:?t[sc]; g:0; while[g<#grt; idx1:grt@g; h:uvq?(uvt@g); if[h<#grq; idx2:grq@h; yt:t[tc]@idx1; st:qs[tc]@idx2; gi:gi,,idx1; gq:gq,,idx2; glo:glo,,binl[st;yt+w0]; ghi:ghi,,binl[st;yt+w1+1]]; g+:1]]; out:kv 0#0; j:0; while[j<#ops; op:ops@j; colv:oc@j; k:0; while[k<#gi; colv[gi@k]:wjcol[qs;gq@k;cs@j;glo@k;ghi@k;op]; k+:1]; out:out,,colv; j+:1]; out}
wjout::{[t;qs;oc;nms;ops;cs] $[hasty[t]; wjoutold[t;qs;oc;nms;ops;cs]; wjoutfast[t;oc;nms]]}
wjoutfast::{[t;oc;nms] mk[uniqfrom[encnames[nms];ckeys[t]];(tcols[t;ckeys[t]]),oc]}
wjoutold::{[t;qs;oc;nms;ops;cs] out:.(); ks:ckeys[t]; i:0; while[i<#ks; out:putraw[out;ks@i;t[ks@i]]; i+:1]; okn:0#`a; j:0; while[j<#nms; nm:uniqnm[encnm[nms@j];ckeys[out]]; okn:okn,,nm; out:putraw[out;nm;oc@j]; j+:1]; if[hasty[t]; scd:.(); i:0; while[i<#ks; ck:ks@i; scd:putraw[scd;ck;tycol[t;ck]]; i+:1]; j:0; while[j<#nms; ck:okn@j; ty:$[(ops@j)~`count; `i; $[(ops@j)~`avg; `f; tyof[qs;encnm[cs@j]]]]; if[(ty~`); ty:ctype[out[ck]]]; scd:putraw[scd;ck;ty]; j+:1]; out:withsch[out;scd]]; out}
wj::{[w;t;q;tc0;sc0;aggs] tc:encnm[tc0]; hs:$[((4:sc0)=6);0;1]; sc:$[hs;encnm[sc0]; `]; wa:wjnorm[aggs]; nms:wa@0; ops:wa@1; cs:wa@2; n1:nrows[t]; qs:$[hs; xasc[q;(sc;tc)]; xasc[q;,tc]]; oc:wjinit[qs;n1;ops;cs]; w0:w@0; w1:w@1; oc:wjrun[t;qs;oc;nms;ops;cs;tc;w0;w1;hs;sc]; wjout[t;qs;oc;nms;ops;cs]}

/ ---- direct gk bindings for hot gkapldb APL wrappers ----
.k.gkapl.dstrip::.k.gkapldb.stripmeta
