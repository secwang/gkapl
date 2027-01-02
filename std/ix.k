/ gkapl bracket indexing, indexed assignment, and dict key encoding.
/ At (@) stays in std/ops.k and calls these helpers at runtime.

/ ---- bracket application / indexing ----
bap:{[f;args]if[1; a:$[((4:args)>0); ,args; args]; n:#a; :($[(n=1); ap1[f;a@0]; $[(n=2); ap2[f;a@0;a@1]; '"VALENCE ERROR"]])]}
/ dict keys: gk dict keys are C identifiers (letters/digits, no leading digit,
/ no underscore).  Encode other bytes as X<hex> so APL string keys round-trip
/ through `d['open_ms']`, `⎕keys`, and gk native CSV headers.
khex:"0123456789abcdef"
khexv:{[b] $[((b>47)&(b<58)); b-48; $[((b>96)&(b<103)); b-87; -1]]}
keyenc:{[s] bs:ic cvec s; n:#bs; if[n=0; :""]; ok:((bs>64)&(bs<91))|((bs>96)&(bs<123))|((bs>47)&(bs<58)&((!n)>0)); ok:ok&~(bs=88); ln:1+2*~ok; p:(+\ln)-ln; out:(+/ln)#0; out[p@&ok]:bs@&ok; up:p@&~ok; ub:bs@&~ok; out[up]:88; kh:ic khex; out[(up+1)]:kh@(ub div 16); out[(up+2)]:kh@(ub!16); :(ci out)}
keydec:{[s] bs:ic cvec s; n:#bs; if[~(88 in bs); :ci bs]; out:(n#0); m:0; i:0; while[i<n; b:bs@i; ok:0; if[(b=88)&((i+2)<n); h:khexv[bs@(i+1)]; l:khexv[bs@(i+2)]; if[(h>(-1))&(l>(-1)); out[m]:(16*h)+l; m+:1; i+:3; ok:1]]; if[ok=0; out[m]:b; m+:1; i+:1]]; :(ci m#out)}
dkey:{[i] t:4:i; if[(t=4)|(t=(-4)); :i]; if[(t=3)|(t=(-3)); :`$keyenc[cvec i]]; if[t=0; ks:(); j:0; while[j<#i; e:i@j; te:4:e; if[(te=3)|(te=(-3)); ks:ks,,keyenc[cvec e]]; if[(te=4)|(te=(-4)); ks:ks,,($ e)]; j+:1]; :`$ks]; :(`$ $[t=3; ,i; i])}
ixd1:{[x;i]if[1; if[nul~i; :x . ()]; k:dkey i; kt:4:k; v:x[k]; if[(kt=4)&(~(nul~v)); :v]; ks:!x; if[kt=4; if[~((k in ks)); '"INDEX ERROR"]; :v]; if[kt=(-4); if[~(&/(k lin ks)); '"INDEX ERROR"]; :v]; if[~((k in ks)); '"INDEX ERROR"]; :v]}
unboxidx:{[i]if[1; if[isbxx i; :first1[i]]; :(i)]}
l1:{[x]if[1; r:kv(1#0); r[0]:x; :(r)]}
ixfirst:{[x;i]if[1; if[((4:x)=5); :ixd1[x;i]]; i:unboxidx i; r:rnk x; if[r=0; '"RANK ERROR"]; n:axn x; if[isat i; jf:,i; if[(|/ (jf<0))|(|/ (~(jf<n))); '"INDEX ERROR"]; if[r=1; if[((4:x)<0); :(x@jf)@0]; :x@(jf@0)]; :x@(jf@0)]; vf:$[((4:i)=0); fl i; i]; if[~(isnumarr vf); '"DOMAIN ERROR"]; jf:vf; if[(|/ (jf<0))|(|/ (~(jf<n))); '"INDEX ERROR"]; :x@i]}
ix1:{[x;i]if[1; if[((4:x)=5); :ixd1[x;i]]; :ixfirst[x;i]]}
ix2:{[x;i;j]if[1; s:^x; r1:ixrow[x;i]; :($[(nul~j); r1; ixcol[r1;j]])]}
ixrow:{[x;i] $[(nul~i); x; ix1[x;i]]}
ixcol:{[x;j]if[1; if[(rnk x)=1; :ixfirst[x;j]]; jj:$[isat j; ,j; j]; js:jj; n:((^x)@1); :($[(|/ (js<0))|(|/ (~(js<n))); '"INDEX ERROR"; ({[r;jj] r@jj}[;js])' x])]}
ix:{[v;ax]if[1; if[((#ax)=2)&((ax@0)~`ax); if[~isfn v; if[(rnk v)<3; :ix1[v;ax@1]]]]; args:1_ax; :($[isfn v; bap[v;args]; ixarr[v;args]])]}
ixn:{[v;args]if[1; r:rnk v; sh:^v; xf:fl v; xa:#args; if[xa>r; '"INDEX ERROR"]; sels:kv(r#0); lens:kv(r#0j); keep:kv(r#0); k:0; while[k<r; arg:$[k<xa; args@k; nul]; if[nul~arg; sels[k]:!sh@k; lens[k]:sh@k; keep[k]:1]; if[~nul~arg; jj:selidx[arg;sh@k]; sels[k]:jj; lens[k]:#jj; keep[k]:$[isat arg;0;1]]; k+:1]; total:prodv lens; odsh:kv 0#0j; k:0; while[k<r; if[(keep@k)=1; odsh:odsh,lens@k]; k+:1]; st:strd sh; ost:strd lens; o:!total; src:total#0j; k:0; while[k<r; src:src+(sels[k]@((o div ost@k)!lens@k))*(st@k); k+:1]; out:xf@src; if[(#odsh)=0; :out@0]; :rs[odsh;out]]}
ixarr:{[v;args]if[1; n:#args; if[((4:v)=5); if[n=0; :v . ()]; if[n=1; :ixd1[v;args@0]]; if[nul~args@0; vals:v . (); m:#vals; out:(); j:0; while[j<m; out:out,,ixarr[vals@j;1_args]; j+:1]; :out]; v0:ixd1[v;args@0]; :ixarr[v0;1_args]]; if[n=0; :v]; r:rnk v; if[n=1; :ixfirst[v;args@0]]; :($[(r=2); ix2[v;args@0;args@1]; ixn[v;args]])]}
selidx:{[sel;n]if[1; if[nul~sel; :!n]; sel:unboxidx sel; if[isat sel; j:sel; if[(j<0)|(~(j<n)); '"INDEX ERROR"]; :,j]; if[(4:sel)=0; sel:fl sel]; if[~(isnumarr sel); '"DOMAIN ERROR"]; j:sel; if[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"]; :(j)]}
setbox1:{[v;j;b]if[1; it:$[isbxx b; first1[b]; b]; out:mksts[v]; if[isat it; out[j]:it; :out]; k:0; while[k<#j; out[j@k]:it; k+:1]; :out]}
setgen1:{[v;j;rhs]if[1; out:mksts[v]; m:#j; if[m=0; :out]; if[isat rhs; out[j]:rhs; :out]; if[isbxx rhs; it:first1[rhs]; if[isat it; out[j]:it; :out]; k:0; while[k<m; out[j@k]:it; k+:1]; :out]; if[(m=1)&((4:v)=0); out[j@0]:rhs; :out]; if[m=1; out[j@0]:rhs@0; :out]; if[~((#rhs)=m); '"LENGTH ERROR"]; out[j]:rhs; :out]}
setix1:{[v;ii;rhs]if[1; n:axn v; j:selidx[ii;n]; if[isbxx rhs; :setbox1[v;j;rhs]]; if[((4:v)=0)|((4:rhs)=0); :setgen1[v;j;rhs]]; if[((4:rhs)<0)&((#rhs)=1)&((#j)>1); :setbox1[v;j;rhs]]; :(@[v;j;:;rhs])]}
setfnrows:{[v;ii;rhs]if[1; j:selidx[ii;axn v]; if[(#j)=0; :v]; out:mksts[v]; k:0; while[k<#j; out[j@k]:rhs; k+:1]; :out]}
setix2:{[v;args;rhs]if[1; a0:args@0; a1:$[((#args)>1); args@1; nul]; if[isfn rhs; if[nul~a1; :setfnrows[v;a0;rhs]]]; m:axn v; w:((^v)@1); rsel:selidx[a0;m]; csel:selidx[a1;w]; nr:#rsel; nc:#csel; need:nr*nc; if[need=0; :v]; rf:fl rhs; rn:#rf; vals:$[rn=need; rf; (rn=1); need#(rf@0); (nr=1)&(rn=nc); rf; (nc=1)&(rn=nr); rf; '"LENGTH ERROR"]; flat:((rsel@((!need) div nc))*w)+(csel@((!need)!nc)); :rs[^v;@[fl v;flat;:;vals]]]}
setixn:{[v;args;rhs]if[1; r:rnk v; sh:^v; xf:fl v; xa:#args; if[xa>r; '"INDEX ERROR"]; sels:kv(r#0); lens:kv(r#0j); k:0; while[k<r; arg:$[k<xa; args@k; nul]; if[nul~arg; sels[k]:!sh@k; lens[k]:sh@k]; if[~nul~arg; jj:selidx[arg;sh@k]; sels[k]:jj; lens[k]:#jj]; k+:1]; total:prodv lens; if[total=0; :v]; rf:fl rhs; rn:#rf; vals:$[rn=total; rf; rn=1; total#(rf@0); '"LENGTH ERROR"]; st:strd sh; ost:strd lens; o:!total; src:total#0j; k:0; while[k<r; src:src+(sels[k]@((o div ost@k)!lens@k))*(st@k); k+:1]; :rs[sh;@[xf;src;:;vals]]]}
setixd:{[v;args;rhs]if[1; r:rnk v; n:#args; if[r=1; if[n=1; :setix1[v;args@0;rhs]]; '"INDEX ERROR"]; if[r=2; if[n=1; :setix2[v;(args@0;nul);rhs]]; if[n=2; :setix2[v;args;rhs]]; '"INDEX ERROR"]; :(setixn[v;args;rhs])]}
setdict1:{[v;idx;rhs]if[1; k:dkey idx; :(@[v;k;:;rhs])]}
setdictp:{[v;args;rhs]if[1; if[((#args)=1); :setdict1[v;args@0;rhs]]; path:(); i:0; while[i<#args; a:args@i; if[~nul~a; path:path,,$[isnumarr[a]; a; dkey[a]]]; i+:1]; :(.[v;path;:;rhs])]}
ixnat:{[v;i;x]if[1; if[~((4:i)>0); :0]; if[~(((4:i)=1)|((4:i)=2)|((4:i)=8)|((4:i)=9)); :0]; if[~((#^v)=1); :0]; if[((4:v)=(-1))|((4:v)=(-2))|((4:v)=(-8))|((4:v)=(-9)); if[(4:x)>0; :1]; if[(#x)=1; :1]; :0]; if[(4:v)=0; :1]; if[((4:v)=(-3))|((4:v)=(-4)); if[(4:x)>0; :1]; if[((4:x)=0)&((#x)=1); :1]; :0]; :(0)]}
ixval:{[v;x]if[1; if[((4:x)=0)&((#x)=1); :x@0]; if[((#^v)=1)&((((4:v)=(-1))|((4:v)=(-2))|((4:v)=(-8))|((4:v)=(-9)))&((4:x)<0)&((#x)=1)); :x@0]; :(x)]}
setix:{[v;idx;rhs]if[1; if[((4:idx)=0)&((#idx)>0); if[(idx@0)~`ax; if[((4:v)=5); :setdictp[v;1_idx;rhs]]; :setixd[v;1_idx;rhs]]]; if[((4:v)=5); :setdict1[v;idx;rhs]]; if[isat idx; t:4:v; if[((t=(-1))|(t=(-2))|(t=(-8))|(t=(-9)))&((rnk v)=1); j:selidx[idx;axn v]; :@[v;j;:;rhs]]]; if[(rnk v)=1; s:$[isat idx; ,idx; idx]; :setix1[v;s;rhs]]; :(setixn[v;,idx;rhs])]}

modix:{[v;idx;f;y] args:idx; if[((#args)>1)&((args@0)~`ax); args:1_args]; if[((4:v)=5); if[~((#args)=1); old:ixarr[v;args]; nv:ap2[f;old;y]; :setdictp[v;args;nv]]; k:dkey args@0; if[((4:k)=4); if[~((k in !v)); '"INDEX ERROR"]; nv:ap2[f;v[k];y]; :setdict1[v;k;nv]]; ks:k; n:#ks; out:v; i:0; if[isat y; while[i<n; if[~((ks@i) in !out); '"INDEX ERROR"]; old:out[ks@i]; nv:ap2[f;old;y]; out:@[out;ks@i;:;nv]; i+:1]; :out]; if[~((#y)=n); '"LENGTH ERROR"]; while[i<n; if[~((ks@i) in !out); '"INDEX ERROR"]; old:out[ks@i]; nv:ap2[f;old;y@i]; out:@[out;ks@i;:;nv]; i+:1]; :out]; if[((rnk v)=1)&((#args)=1); ii:args@0; js:selidx[ii;#v]; cnt:#js; if[cnt=0; :v]; yscalar:((rnk y)=0); if[yscalar=0; if[~((tally y)=cnt); '"LENGTH ERROR"]]; out:v; k:0; while[k<cnt; j:js@k; old:out@j; yv:$[yscalar=1; y; y@k]; nv:ap2[f;old;yv]; out:setix1[out;j;nv]; k+:1]; :out]; if[(rnk v)=0; '"RANK ERROR"]; old:ixarr[v;args]; nv:ap2[f;old;y]; setixd[v;args;nv]}
