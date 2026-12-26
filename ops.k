/ gkapl operators and derived-function helpers

axn:{[x] $[((#^x)=0); 1; (^x)@0]}
prv:{[l] r:@[{vk x};l;:]; $[((r@0)=0); r@1; l]}

/ ---- reduce ----
fdr:{[f;x;n;i] $[(i=(n-1)); x@i; ap2[f;x@i;fdr[f;x;n;i+1]]]}
redid:{[f] $[(f~fplus); 0j; (f~ftimes); 1j; (f~fand); 1j; (f~for); 0j; (f~fcomma); emp; '"DOMAIN ERROR"]}
redfast:{[f;x] $[(f~fplus); +/x; $[(f~ftimes); */x; $[(f~ffloor); &/x; $[(f~fceil); |/x; $[(f~fand); lcm/x; $[(f~for); gcd/x; nul]]]]]]}
rgo:{[f;x;n] i:n-2; acc:x@(n-1); while[~(i<0); acc:ap2[f;x@i;acc]; i-:1]; acc}
redgen:{[f;x] n:axn x; $[(n=0); redid f; rgo[f;x;n]]}
red1:{[f;x] out:nul; if[isat x; out:x]; if[~isat x; if[(axn x)=0; out:redid f]; if[(axn x)>0; rf:redfast[f;x]; if[nul~rf; out:redgen[f;x]]; if[~(nul~rf); out:rf]]]; out}
redgo:{[f;x] n:axn x; $[n=0; redid f; fdr[f;x;n;0]]}
redlast:{[f;x] $[((#^x)<2); red1[f;x]; (redlast[f;])' x]}
redfirst:{[f;x] red1[f;x]}

axred:{[f;a;x] r:rnk x; ai:a-sIO; out:nul; if[r<2; out:redlast[f;x]]; if[r=2; out:$[(ai=0); redfirst[f;x]; redlast[f;x]]]; if[r>2; if[ai=(r-1); out:redlast[f;x]]; if[~(ai=(r-1)); y:trperm[x;axperm[r;ai]]; out:redlast[f;y]]]; out}
axscan:{[f;a;x] r:rnk x; ai:a-sIO; out:nul; if[r<2; out:scanlast[f;x]]; if[r=2; out:$[(ai=0); scanfirst[f;x]; scanlast[f;x]]]; if[r>2; if[ai=(r-1); out:scanlast[f;x]]; if[~(ai=(r-1)); p:axperm[r;ai]; out:trperm[scanlast[f;trperm[x;p]];invperm[p]]]]; out}
opred:{[f] mf:{[x] redlast[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axred[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
opred1:{[f] mf:{[x] redfirst[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axred[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}

/ ---- scan ----
scanf:{[f;x] $[(f~fplus); +\x; $[(f~ftimes); *\x; $[(f~ffloor); &\x; $[(f~fceil); |\x; nul]]]]}
scanv:{[f;x] n:#x; out:nul; if[n=0; out:x]; if[n>0; sf:scanf[f;x]; if[nul~sf; out:scanvb[f;x;n]]; if[~(nul~sf); out:sf]]; out}
scanvb:{[f;x;n] l:kv(n#0); i:0; while[i<n; l[i]:red1[f;(i+1)#x]; i+:1]; prv l}
scanlast:{[f;x] $[isat x; x; $[((#^x)<2); scanv[f;x]; (scanlast[f;]) ' x]]}
scanfirst:{[f;x] out:nul; if[isat x; out:x]; if[~isat x; sf:scanf[f;x]; if[~(nul~sf); out:sf]; if[nul~sf; n:axn x; if[n=0; out:x]; if[n>0; out:scanfb[f;x;n]]]]; out}
scanfb:{[f;x;n] l:kv(n#0); i:0; while[i<n; l[i]:redfirst[f;(i+1)#x]; i+:1]; prv l}

opscan:{[f] mf:{[x] scanlast[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axscan[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
opscan1:{[f] mf:{[x] scanfirst[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axscan[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}

/ ---- each ----
opeach:{[f] mf:nul; df:nul; if[f~fplus; mf:{[x] x}; df:{[x;y] x+y}]; if[f~fminus; mf:{[x] -x}; df:{[x;y] x-y}]; if[f~fdivide; mf:{[x] %x}; df:{[x;y] x%y}]; if[f~fabs; mf:{[x] abs x}]; if[f~ffloor; mf:{[x] apfloor x}; df:{[x;y] x&y}]; if[f~fceil; mf:{[x] apceil x}; df:{[x;y] x|y}]; if[f~ftimes; df:{[x;y] x*y}]; if[f~flt; df:{[x;y] x<y}]; if[f~fgt; df:{[x;y] x>y}]; if[f~feq; df:{[x;y] x=y}]; if[nul~mf; mf:{[x] fv:f@0; $[isat x; fv[x]; fv' x]}]; if[nul~df; df:{[x;y] fv:f@1; x fv' y}]; (mf;df)}

/ ---- commute ----
opcomm:{[f] mf:{[x] ap2[f;x;x]}; df:{[x;y] ap2[f;y;x]}; (mf;df)}

/ ---- composition ----
opcompose:{[f;g] mf:{[x] ap1[f; ap1[g;x]]}; df:{[x;y] ap2[f;x; ap1[g;y]]}; (mf;df)}

/ ---- something left to implement: rank / power / key / stencil / variant / axis ----
rc:{[r;x] rk:rnk x; $[(r<0); 0|(rk+r); $[(r>rk); rk; r]]}
cells:{[x;rr] os:^x; rk:#os; fsh:$[(~(rr<rk)); !0; os@(!(rk-rr))]; csh:$[(~(rr<rk)); os; os@((rk-rr)+!rr)]; n:prodv fsh; sz:prodv csh; xf:fl x; l:kv(n#0); i:0; while[i<n; v:xf@((i*sz)+!sz); l[i]:$[((#csh)=0); v@0; rs[csh;v]]; i+:1]; (l;fsh)}
joinl:{[ls] $[((#ls)=0); 0#0j; $[((#ls)=1); ls@0; ,/ls]]}
joinres:{[res;fsh] n:#res; r0:res@0; rsh:^r0; l:kv(n#0); i:0; while[i<n; l[i]:fl res@i; i+:1]; flat:joinl l; $[((#fsh)=0); r0; rs[fsh,rsh;flat]]}
rankmono:{[f;r;x] rr:rc[r;x]; cc:cells[x;rr]; cl:cc@0; fsh:cc@1; n:#cl; out:0#0j; if[n>0; res:kv(n#0); i:0; while[i<n; res[i]:ap1[f;cl@i]; i+:1]; out:joinres[res;fsh]]; out}
rankpair:{[f;xl;yl;fsh] n:#xl; res:kv(n#0); i:0; while[i<n; res[i]:ap2[f;xl@i;yl@i]; i+:1]; joinres[res;fsh]}
rankextl:{[f;x;yl;fy] n:#yl; res:kv(n#0); i:0; while[i<n; res[i]:ap2[f;x;yl@i]; i+:1]; joinres[res;fy]}
rankextr:{[f;xl;y;fx] n:#xl; res:kv(n#0); i:0; while[i<n; res[i]:ap2[f;xl@i;y]; i+:1]; joinres[res;fx]}
rankdy:{[f;r;x;y] rl:$[isat r; r; r@0]; rrk:$[isat r; r; $[((#r)=1); r@0; r@1]]; rl:rc[rl;x]; rr:rc[rrk;y]; cx:cells[x;rl]; cy:cells[y;rr]; xl:cx@0; fx:cx@1; yl:cy@0; fy:cy@1; $[(fx~fy); rankpair[f;xl;yl;fx]; $[((#fx)=0); rankextl[f;x;yl;fy]; $[((#fy)=0); rankextr[f;xl;y;fx]; nyi2[x;y]]]]}
oprank:{[f;r] mf:{[x] rankmono[f;r;x]}; df:{[x;y] rankdy[f;r;x;y]}; am:{[ax;x] nyi x}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
oppow:{[f;r] mf:{[x] $[isat r; powm[f;r;x]; nyi x]}; df:{[x;y] $[isat r; powd[f;r;x;y]; nyi2[x;y]]}; (mf;df)}
powm:{[f;n;x] $[n=0; x; $[n<0; nyi x; ap1[f; powm[f;n-1;x]]]]}
powd:{[f;n;x;y] $[n=0; y; $[n<0; nyi2[x;y]; ap2[f;x; powd[f;n-1;x;y]]]]}
opkey:{[f] mf:{[x] nyi x}; df:{[x;y] nyi2[x;y]}; (mf;df)}
opstencil:{[f;r] mf:{[x] nyi x}; df:{[x;y] nyi2[x;y]}; (mf;df)}
opvariant:{[f;r] f}
opaxis:{[f;a] r:nul; if[((4:f)=0)&((#f)=4); am:{[x] (f@2)[a;x]}; ad:{[x;y] (f@3)[a;x;y]}; r:(am;ad)]; if[nul~r; '"DOMAIN ERROR"]; r}

/ ---- inner product ----
dot1:{[f;g;a;b] red1[f; ap2[g;a;b]]}
matvec:{[f;g;x;y] m:(^x)@0; l:kv(m#0); i:0; while[i<m; l[i]:dot1[f;g;x@i;y]; i+:1]; prv l}
colv:{[y;j] prv ({x@j})' y}
vecmat:{[f;g;x;y] n:(^y)@1; l:kv(n#0); j:0; while[j<n; l[j]:dot1[f;g;x;colv[y;j]]; j+:1]; prv l}
matmat:{[f;g;x;y] m:(^x)@0; l:kv(m#0); i:0; while[i<m; l[i]:vecmat[f;g;x@i;y]; i+:1]; l}
inner2:{[f;g;x;y] rx:rnk x; ry:rnk y; out:nul; fast:(f~fplus)&(g~ftimes); if[(rx=0)&(ry=0); out:ap2[g;x;y]]; if[(rx=1)&(ry=1); if[fast; out:+/x*y]; if[~fast; out:dot1[f;g;x;y]]]; if[(rx=2)&(ry=1); if[fast; out:x mul y]; if[~fast; out:matvec[f;g;x;y]]]; if[(rx=1)&(ry=2); if[fast; out:(+y) mul x]; if[~fast; out:vecmat[f;g;x;y]]]; if[(rx=2)&(ry=2); if[fast; out:x mul y]; if[~fast; out:matmat[f;g;x;y]]]; if[nul~out; out:nyi2[x;y]]; out}
opinner:{[f;g] mf:{[x] inner2[f;g;x;x]}; df:{[x;y] inner2[f;g;x;y]}; (mf;df)}

/ ---- outer product: operand f -> dyadic pair ----
outer2:{[f;x;y] xa:fl x; ya:fl y; n:#xa; m:#ya; l:kv((n*m)#0); i:0; while[i<n; j:0; while[j<m; l[(i*m)+j]:ap2[f;xa@i;ya@j]; j+:1]; i+:1]; sh:(^x),(^y); rs[sh;l]}
opouter:{[f] mf:{[x] nyi x}; df:{[x;y] outer2[f;x;y]}; (mf;df)}

/ ---- replicate / expand (slash with array left operand) ----
repv:{[a;x] n:#a; r:0#x; i:0; while[i<n; c:a@i; if[c>0; r:r,(c#x@i)]; i+:1]; r}
rep2:{[a;x] $[(isat a)&(isat x); repv[(,a);,x]; $[((#^x)=1); repv[a;x]; reprow[a;x]]]}
reprow:{[a;x] n:#a; l:kv 0#0; i:0; while[i<n; c:a@i; if[c>0; j:0; while[j<c; l:l,,x@i; j+:1]]; i+:1]; l}
slashd:{[l;r] $[isfn l; ap1[opred[l];r]; rep2[l;r]]}
slash1d:{[l;r] $[isfn l; ap1[opred1[l];r]; rep2[l;r]]}
bslashd:{[l;r] $[isfn l; ap1[opscan[l];r]; nyi2[l;r]]}
bslash1d:{[l;r] $[isfn l; ap1[opscan1[l];r]; nyi2[l;r]]}

/ ---- bracket application / indexing ----
bap:{[f;args] a:$[((4:args)>0); ,args; args]; n:#a; $[(n=1); ap1[f;a@0]; $[(n=2); ap2[f;a@0;a@1]; '"VALENCE ERROR"]]}
ixd1:{[x;i] t:4:i; k:$[((t=4)|(t=(-4))); i; `$ $[t=3; ,i; i]]; ks:!x; fg:0; j:0; while[j<#ks; if[(ks@j)~k; fg:1]; j+:1]; if[fg=0; '"INDEX ERROR"]; x[k]}
ix1:{[x;i] if[((4:x)=5); :ixd1[x;i]]; n:axn x; ii:$[isat i; ,i; i]; j:ii-sIO; $[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"; $[(isat i)&((rnk x)=1); (x@j)@0; x@j]]}
ix2:{[x;i;j] s:^x; r1:ixrow[x;i]; $[(nul~j); r1; ixcol[r1;j]]}
ixrow:{[x;i] $[(nul~i); x; ix1[x;i]]}
ixcol:{[x;j] jj:$[isat j; ,j; j]; js:jj-sIO; n:((^x)@1); $[(|/ (js<0))|(|/ (~(js<n))); '"INDEX ERROR"; ({[r;jj] r@jj}[;js])' x]}
ixn:{[x;i] n:axn x; ii:$[isat i; ,i; i]; j:ii-sIO; $[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"; $[(isat i); x@(j@0); (x@j)]]}
ix:{[v;ax] args:1_ax; $[isfn v; bap[v;args]; ixarr[v;args]]}
ixarr:{[v;args] n:#args; if[((4:v)=5); :ixd1[v;args@0]]; $[(rnk v)=1; ix1[v;args@0]; $[(rnk v)=2; $[(n=1); ixrow[v;args@0]; ix2[v;args@0;args@1]]; nyi v]]}
setix:{[v;idx;rhs] s:$[isat idx; ,idx; idx]; $[(rnk v)=1; setix1[v;s;rhs]; nyi2[v;idx]]}
setix1:{[v;ii;rhs] j:ii-sIO; n:axn v; $[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"; @[v;j;:;rhs]]}

/ ---- user-defined operator application ----
doprun:{[o;f;g] l:o@1; l[f;g]}

/ ---- trains (Dyalog tacit programming) ----
traatop:{[f;g] mf:{[x] ap1[f;ap1[g;x]]}; df:{[x;y] ap1[f;ap2[g;x;y]]}; (mf;df)}
trafork:{[f;g;h] mf:{[x] ap2[g;ap1[f;x];ap1[h;x]]}; df:{[x;y] ap2[g;ap2[f;x;y];ap2[h;x;y]]}; (mf;df)}
tralist:{[fs] n:#fs; $[(n=1); fs@0; $[(n=2); traatop[fs@0;fs@1]; $[(n=3); trafork[fs@0;fs@1;fs@2]; $[((n!2)=0); traatop[fs@0;tralist 1_fs]; trafork[fs@0;fs@1;tralist 2_fs]]]]]}
