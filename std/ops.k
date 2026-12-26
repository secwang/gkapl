/ gkapl operators and derived-function helpers

/ ---- inverse registry and variant options ----
invreg:()
vopt:()
invadd:{[f;i] invreg::invreg,,(f;i)}
invfind:{[f] n:#invreg; r:nul; i:0; while[i<n; p:invreg@i; if[(p@0)~f; r:p@1; i:n]; i+:1]; r}
invtry:{[f] r:@[{invof x};f;:]; $[(r@0)=0; r@1; nul]}
invof:{[f]
  r:invfind f; if[~nul~r; :r];
  if[f~fplus; :fplus];
  if[f~fminus; :fminus];
  if[f~fdivide; :fdivide];
  if[f~frev; :frev];
  if[f~frev1; :frev1];
  if[f~ftrans; :ftrans];
  if[f~fleft; :fleft];
  if[f~fright; :fright];
  '"DOMAIN ERROR"}
optname:{[v] (4:v)=(-3)}
optpair:{[v] $[((4:v)=0)&((#v)=2); optname[v@0]; 0]}
optnorm:{[r]
  out:kv 0#0;
  if[(#r)=0; :out];
  if[isat r; :,("";r)];
  if[optpair r; :,r];
  if[((4:r)<0); '"DOMAIN ERROR"];
  n:#r; i:0;
  while[i<n;
    it:r@i;
    if[~optpair it; '"DOMAIN ERROR"];
    out:out,,it;
    i+:1];
  out}
optget:{[nm;d]
  n:#vopt; out:d; qn:qlc nm; i:0;
  while[i<n;
    p:vopt@i; pn:p@0;
    if[((4:pn)=(-3))&((#pn)>0);
      if[(qlc pn)~qn; out:p@1]];
    i+:1];
  out}
optprinc:{[d]
  n:#vopt; out:d; i:0;
  while[i<n;
    p:vopt@i; pn:p@0;
    if[((4:pn)=(-3))&((#pn)=0); out:p@1];
    i+:1];
  out}
vapply1:{[a] ap1[a@0;a@1]}
vapply2:{[a] ap2[a@0;a@1;a@2]}
vcallm:{[f;o;x] old:vopt; vopt::o; z:@[vapply1;(f;x);:]; vopt::old; $[(z@0)=1; ' (z@1); z@1]}
vcalld:{[f;o;x;y] old:vopt; vopt::o; z:@[vapply2;(f;x;y);:]; vopt::old; $[(z@0)=1; ' (z@1); z@1]}

axn:{[x] $[((#^x)=0); 1; (^x)@0]}
prv:{[l] r:@[{vk x};l;:]; $[((r@0)=0); r@1; l]}

/ ---- reduce ----
redid:{[f] $[(f~fplus); 0j; (f~ftimes); 1j; (f~fand); 1j; (f~for); 0j; (f~fcomma); emp; '"DOMAIN ERROR"]}
safesum:{[x;n] lim:jmax div n; &/[(~(x<(-lim)))&(~(x>lim))]}
redplus:{[x] n:#x; if[n=0; :0j]; if[n=1; :x@0]; if[safesum[x;n]; :+/x]; acc:x@0; i:1; while[i<n; acc:sadd[acc;x@i]; i+:1]; acc}
redtimes:{[x] n:#x; if[n=0; :1j]; if[n=1; :x@0]; if[0j in x; :0j]; acc:x@0; i:1; while[i<n; acc:smul[acc;x@i]; i+:1]; acc}
redfast:{[f;x] $[(f~fplus); $[isivec[x]; redplus x; +/x]; $[(f~ftimes); $[isivec[x]; redtimes x; */x]; $[(f~ffloor); &/x; $[(f~fceil); |/x; $[(f~fand); lcm/x; $[(f~for); gcd/x; nul]]]]]]}
rgo:{[f;x;n] i:n-2; acc:x@(n-1); while[~(i<0); acc:ap2[f;x@i;acc]; i-:1]; acc}
redgen:{[f;x] n:axn x; $[(n=0); redid f; rgo[f;x;n]]}
red1:{[f;x] out:nul; if[isat x; out:x]; if[~isat x; if[(axn x)=0; out:redid f]; if[(axn x)>0; rf:redfast[f;x]; if[nul~rf; out:redgen[f;x]]; if[~(nul~rf); out:rf]]]; out}
redlast:{[f;x] $[((#^x)<2); red1[f;x]; (redlast[f;])' x]}
redfirst:{[f;x] red1[f;x]}

axred:{[f;a;x] r:rnk x; ai:axck[a;x]; out:nul; if[r=1; out:redlast[f;x]]; if[r=2; out:$[(ai=0); redfirst[f;x]; redlast[f;x]]]; if[r>2; if[ai=(r-1); out:redlast[f;x]]; if[~(ai=(r-1)); y:trperm[x;axperm[r;ai]]; out:redlast[f;y]]]; out}
axscan:{[f;a;x] r:rnk x; ai:axck[a;x]; out:nul; if[r=1; out:scanlast[f;x]]; if[r=2; out:$[(ai=0); scanfirst[f;x]; scanlast[f;x]]]; if[r>2; if[ai=(r-1); out:scanlast[f;x]]; if[~(ai=(r-1)); p:axperm[r;ai]; out:trperm[scanlast[f;trperm[x;p]];invperm[p]]]]; out}
opred:{[f] mf:{[x] redlast[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axred[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
opred1:{[f] mf:{[x] redfirst[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axred[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}

/ ---- scan ----
scanplus:{[x] n:#x; if[n=0; :x]; if[n=1; :x]; if[safesum[x;n]; :+\x]; out:n#x@0; acc:x@0; out[0]:acc; i:1; while[i<n; acc:sadd[acc;x@i]; out[i]:acc; i+:1]; out}
scantimes:{[x] n:#x; if[n=0; :x]; if[n=1; :x]; out:n#x@0; acc:x@0; out[0]:acc; i:1; while[i<n; acc:smul[acc;x@i]; out[i]:acc; i+:1]; out}
scanf:{[f;x] $[(f~fplus); $[isivec[x]; scanplus x; +\x]; $[(f~ftimes); $[isivec[x]; scantimes x; *\x]; $[(f~ffloor); &\x; $[(f~fceil); |\x; nul]]]]}
scanv:{[f;x] n:#x; out:nul; if[n=0; out:x]; if[n>0; sf:scanf[f;x]; if[nul~sf; out:scanvb[f;x;n]]; if[~(nul~sf); out:sf]]; out}
scanvb:{[f;x;n] l:kv(n#0); i:0; while[i<n; l[i]:red1[f;(i+1)#x]; i+:1]; prv l}
scanlast:{[f;x] $[isat x; x; $[((#^x)<2); scanv[f;x]; (scanlast[f;]) ' x]]}
scanfirst:{[f;x] out:nul; if[isat x; out:x]; if[~isat x; sf:scanf[f;x]; if[~(nul~sf); out:sf]; if[nul~sf; n:axn x; if[n=0; out:x]; if[n>0; out:scanfb[f;x;n]]]]; out}
scanfb:{[f;x;n] l:kv(n#0); i:0; while[i<n; l[i]:redfirst[f;(i+1)#x]; i+:1]; prv l}

opscanraw:{[f] mf:{[x] scanlast[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axscan[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
invscanplus:{[y] $[isat y; y; $[((#^y)=1); $[((#y)=0); y; (y@0),((1_y)-(-1)_y)]; (invscanplus')' y]]}
opscan:{[f] r:opscanraw[f]; if[f~fplus; invadd[r;(invscanplus;monoerr)]]; if[f~fneq; invadd[r;opscanraw[fneq]]]; r}
opscan1:{[f] mf:{[x] scanfirst[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axscan[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}

/ ---- each ----
opeachraw:{[f] mf:nul; df:nul; if[f~fplus; mf:{[x] x}; df:{[x;y] add2[x;y]}]; if[f~fminus; mf:{[x] sneg[x]}; df:{[x;y] sub2[x;y]}]; if[f~fdivide; mf:{[x] %x}; df:{[x;y] x%y}]; if[f~fabs; mf:{[x] sabs[x]}]; if[f~ffloor; mf:{[x] apfloor x}; df:{[x;y] x&y}]; if[f~fceil; mf:{[x] apceil x}; df:{[x;y] x|y}]; if[f~ftimes; df:{[x;y] mul2[x;y]}]; if[f~flt; df:{[x;y] x<y}]; if[f~fgt; df:{[x;y] x>y}]; if[f~feq; df:{[x;y] x=y}]; if[nul~mf; mf:{[x] fv:f@0; $[isat x; fv[x]; fv' x]}]; if[nul~df; df:{[x;y] fv:f@1; x fv' y}]; (mf;df)}
opeach:{[f] r:opeachraw[f]; iff:invtry f; if[~nul~iff; invadd[r;opeachraw[iff]]]; r}

/ ---- commute ----
opcomm:{[f] mf:{[x] ap2[f;x;x]}; df:{[x;y] ap2[f;y;x]}; (mf;df)}

/ ---- composition ----
opcomposeraw:{[f;g] mf:{[x] ap1[f; ap1[g;x]]}; df:{[x;y] ap2[f;x; ap1[g;y]]}; (mf;df)}
opcompose:{[f;g] r:opcomposeraw[f;g]; iff:invtry f; ig:invtry g; if[(~nul~iff)&(~nul~ig); invadd[r;opcomposeraw[ig;iff]]]; r}
opbindl:{[f;a] mf:{[x] ap2[f;a;x]}; df:{[x;y] '"VALENCE ERROR"}; (mf;df)}
opbindr:{[f;b] mf:{[x] ap2[f;x;b]}; df:{[x;y] '"VALENCE ERROR"}; (mf;df)}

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
oprankraw:{[f;r] mf:{[x] rankmono[f;r;x]}; df:{[x;y] rankdy[f;r;x;y]}; am:{[ax;x] nyi x}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
oprank:{[f;r] p:oprankraw[f;r]; iff:invtry f; if[~nul~iff; invadd[p;oprankraw[iff;r]]]; p}
powfnm:{[f;g;x] cur:x; out:x; done:0; cnt:0; while[~done; nx:ap1[f;cur]; gc:gcond[ap2[g;nx;cur]]; if[gc=1; out:nx; done:1]; if[gc=0; cur:nx; cnt+:1]; if[cnt>10000000; '"LIMIT ERROR"]]; out}
powfnd:{[f;g;x;y] cur:y; out:y; done:0; cnt:0; while[~done; nx:ap2[f;x;cur]; gc:gcond[ap2[g;nx;cur]]; if[gc=1; out:nx; done:1]; if[gc=0; cur:nx; cnt+:1]; if[cnt>10000000; '"LIMIT ERROR"]]; out}
invdy:{[f;x;y] $[f~fplus; y-x; $[f~fminus; x-y; $[f~ftimes; y%x; $[f~fdivide; x%y; '"DOMAIN ERROR"]]]]}
powmp:{[f;n;x] y:x; i:0; while[i<n; y:ap1[f;y]; i+:1]; y}
powmn:{[f;n;x] invf:invof f; y:x; i:0; while[i<n; y:ap1[invf;y]; i+:1]; y}
powdp:{[f;n;x;y] v:y; i:0; while[i<n; v:ap2[f;x;v]; i+:1]; v}
powdn:{[f;n;x;y] v:y; i:0; while[i<n; v:invdy[f;x;v]; i+:1]; v}
powm:{[f;n;x] $[n=0; x; $[n<0; powmn[f;-n;x]; powmp[f;n;x]]]}
powd:{[f;n;x;y] $[n=0; y; $[n<0; powdn[f;-n;x;y]; powdp[f;n;x;y]]]}
oppowraw:{[f;r]
  mf:{[x] $[isfn r; powfnm[f;r;x]; $[isat r; powm[f;r;x]; nyi x]]};
  df:{[x;y] $[isfn r; powfnd[f;r;x;y]; $[isat r; powd[f;r;x;y]; nyi2[x;y]]]};
  (mf;df)}
oppow:{[f;r]
  p:oppowraw[f;r];
  if[(~isfn r)&isat r;
    invf:invtry f;
    if[~nul~invf;
      if[r>0; invadd[p;oppowraw[invf;r]]];
      if[r<0; invadd[p;oppowraw[f;-r]]]];
  ];
  p}

shapesame:{[res] n:#res; s:^res@0; ok:1; if[depth[res@0]>1; ok:0]; i:1; while[i<n; if[~((^res@i)~s); ok:0]; if[depth[res@i]>1; ok:0]; i+:1]; ok}
mixresf:{[res;fsh] n:#res; $[(n=0); 0#0j; $[shapesame[res]; joinres[res;fsh]; res]]}

keyone:{[f;x;y]
  xs:$[isat x; ,x; x];
  ks:?xs;
  gs:=xs;
  n:#ks;
  if[n=0; :0#0j];
  res:kv(n#0);
  i:0;
  while[i<n;
    k:ks@i;
    idx:gs@i;
    g:$[isat y; y; y@idx];
    res[i]:ap2[f;k;g];
    i+:1];
  mixresf[res;,n]}
opkey:{[f]
  mf:{[y] keyone[f;y;!(tally y)]};
  df:{[x;y] keyone[f;x;y]};
  (mf;df)}

snorm:{[g;r]
  if[isat g; :((r#g);(r#1))];
  if[(rnk g)=1;
    n:#g;
    if[n=1; :((r#g@0);(r#1))];
    if[n=r; :(g;(r#1))];
    '"DOMAIN ERROR"];
  if[(rnk g)=2;
    sh:^g;
    if[((sh@0)=2)&((sh@1)=r); :((g@0);(g@1))];
    if[((sh@0)=2)&((sh@1)=1)&(r=1); :((,((g@0)@0));(,((g@1)@0)))];
    '"DOMAIN ERROR"];
  '"DOMAIN ERROR"}
stencil1:{[f;y;w;m]
  n:#y; fv:fillof y;
  if[n=0; :0#0j];
  np:1+((n-1) div m);
  bf:(w-1) div 2;
  res:kv 0#0;
  i:0;
  while[i<np;
    c:i*m; st:c-bf;
    pl:0|(-st); pr:0|((st+w)-n);
    win:kv 0#0;
    j:0;
    while[j<w;
      idx:st+j;
      if[((idx<0)|(~(idx<n))); win:win,,fv];
      if[~((idx<0)|(~(idx<n))); win:win,,y@idx];
      j+:1];
    res:res,,ap2[f;pl-pr;win];
    i+:1];
  mixresf[res;,np]}
stencil2:{[f;y;w0;w1;m0;m1]
  sh:^y; nr:sh@0; nc:sh@1; fv:fillof y;
  if[((nr=0)|(nc=0)); :0#0j];
  np0:1+((nr-1) div m0);
  np1:1+((nc-1) div m1);
  b0:(w0-1) div 2; b1:(w1-1) div 2;
  res:kv 0#0;
  i:0;
  while[i<np0;
    cr:i*m0; sr:cr-b0;
    pu:0|(-sr); pd:0|((sr+w0)-nr);
    j:0;
    while[j<np1;
      cc:j*m1; sc:cc-b1;
      pl:0|(-sc); pr:0|((sc+w1)-nc);
      flat:kv 0#0;
      a:0;
      while[a<w0;
        ri:sr+a;
        b:0;
        while[b<w1;
          cxi:sc+b;
          if[((ri<0)|(~(ri<nr))); flat:flat,,fv];
          if[(~(ri<0))&(ri<nr); if[((cxi<0)|(~(cxi<nc))); flat:flat,,fv]; if[~((cxi<0)|(~(cxi<nc))); flat:flat,,((y@ri)@cxi)]];
          b+:1];
        a+:1];
      win:rs[(w0;w1);flat];
      pads:(pu-pd),(pl-pr);
      res:res,,ap2[f;pads;win];
      j+:1];
    i+:1];
  mixresf[res;(np0;np1)]}
stgo1:{[f;r;x] p:snorm[r;1]; w:(p@0)@0; m:(p@1)@0; stencil1[f;x;w;m]}
stgo2:{[f;r;x] p:snorm[r;2]; w:p@0; m:p@1; stencil2[f;x;(w@0);(w@1);(m@0);(m@1)]}
opstencil:{[f;r]
  mf:{[x] rk:rnk x; $[(rk=1); stgo1[f;r;x]; $[(rk=2); stgo2[f;r;x]; nyi x]]};
  df:{[x;y] nyi2[x;y]};
  (mf;df)}
opvariant:{[f;r]
  opts:optnorm r;
  mf:{[x] vcallm[f;opts;x]};
  df:{[x;y] vcalld[f;opts;x;y]};
  (mf;df)}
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
rep2:{[a;x]
  if[(isat a)&(isat x); :repv[(,a);,x]];
  if[((#^x)=1);
    n:#x;
    ax:$[isat a; n#a; $[((#a)=1); n#(a@0); a]];
    :repv[ax;x]];
  reprow[a;x]}
reprow:{[a;x] n:#a; l:kv 0#0; i:0; while[i<n; c:a@i; if[c>0; j:0; while[j<c; l:l,,x@i; j+:1]]; i+:1]; l}
fslash:(monoerr;{[x;y] rep2[x;y]})
fbslash:(monoerr;{[x;y] nyi2[x;y]})
constfn:{[a] mf:{[x] a}; df:{[x;y] a}; (mf;df)}
slashd:{[l;r] $[isfn l; ap1[opred[l];r]; rep2[l;r]]}
slash1d:{[l;r] $[isfn l; ap1[opred1[l];r]; rep2[l;r]]}
bslashd:{[l;r] $[isfn l; ap1[opscan[l];r]; nyi2[l;r]]}
bslash1d:{[l;r] $[isfn l; ap1[opscan1[l];r]; nyi2[l;r]]}

/ ---- bracket application / indexing ----
bap:{[f;args] a:$[((4:args)>0); ,args; args]; n:#a; $[(n=1); ap1[f;a@0]; $[(n=2); ap2[f;a@0;a@1]; '"VALENCE ERROR"]]}
ixd1:{[x;i] t:4:i; k:$[((t=4)|(t=(-4))); i; `$ $[t=3; ,i; i]]; v:x[k]; if[nul~v; '"INDEX ERROR"]; v}
ix1:{[x;i] if[((4:x)=5); :ixd1[x;i]]; if[isat i; t:4:x; if[((t=(-1))|(t=(-2))|(t=(-8))|(t=(-9)))&((rnk x)=1); j:i-sIO; n:#x; if[(j<0)|(~(j<n)); '"INDEX ERROR"]; :x@j]]; n:axn x; ii:$[isat i; ,i; i]; j:ii-sIO; $[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"; $[(isat i)&((rnk x)=1); (x@j)@0; x@j]]}
ix2:{[x;i;j] s:^x; r1:ixrow[x;i]; $[(nul~j); r1; ixcol[r1;j]]}
ixrow:{[x;i] $[(nul~i); x; ix1[x;i]]}
ixcol:{[x;j] jj:$[isat j; ,j; j]; js:jj-sIO; n:((^x)@1); $[(|/ (js<0))|(|/ (~(js<n))); '"INDEX ERROR"; ({[r;jj] r@jj}[;js])' x]}
ix:{[v;ax] if[((#ax)=2)&((ax@0)~`ax); if[~isfn v; :ix1[v;ax@1]]]; args:1_ax; $[isfn v; bap[v;args]; ixarr[v;args]]}
ixarr:{[v;args] n:#args; if[((4:v)=5); :ixd1[v;args@0]]; $[(rnk v)=1; ix1[v;args@0]; $[(rnk v)=2; $[(n=1); ixrow[v;args@0]; ix2[v;args@0;args@1]]; nyi v]]}
selidx:{[sel;n] if[nul~sel; :!n]; if[isat sel; j:sel-sIO; if[(j<0)|(~(j<n)); '"INDEX ERROR"]; :,j]; j:sel-sIO; if[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"]; j}
setix1:{[v;ii;rhs] n:axn v; j:selidx[ii;n]; @[v;j;:;rhs]}
setix2:{[v;args;rhs]
  a0:args@0; a1:$[((#args)>1); args@1; nul];
  m:axn v; w:((^v)@1);
  rs:selidx[a0;m]; cs:selidx[a1;w];
  nr:#rs; nc:#cs; need:nr*nc;
  if[need=0; :v];
  rf:fl rhs; rn:#rf;
  vals:$[rn=need; rf; (rn=1); need#(rf@0); (nr=1)&(rn=nc); rf; (nc=1)&(rn=nr); rf; '"LENGTH ERROR"];
  out:v; ai:0;
  while[ai<nr;
    r:rs@ai; row:out@r; bj:0;
    while[bj<nc;
      c:cs@bj; vv:vals@((ai*nc)+bj); row:@[row;c;:;vv];
      bj+:1];
    out:@[out;r;:;row];
    ai+:1];
  out}
setixd:{[v;args;rhs] r:rnk v; n:#args; $[r=1; $[n=1; setix1[v;args@0;rhs]; nyi2[v;args]]; $[r=2; $[n=1; setix2[v;(args@0;nul);rhs]; $[n=2; setix2[v;args;rhs]; nyi2[v;args]]]; nyi2[v;args]]]}
setix:{[v;idx;rhs] if[((4:idx)=0)&((#idx)>0); if[(idx@0)~`ax; :setixd[v;1_idx;rhs]]]; if[isat idx; t:4:v; if[((t=(-1))|(t=(-2))|(t=(-8))|(t=(-9)))&((rnk v)=1); j:selidx[idx;axn v]; :@[v;j;:;rhs]]]; s:$[isat idx; ,idx; idx]; $[(rnk v)=1; setix1[v;s;rhs]; nyi2[v;idx]]}

/ ---- user-defined operator application ----
doprun:{[o;f;g] l:o@1; l[f;g]}

/ ---- trains (Dyalog tacit programming) ----
traatopraw:{[f;g] mf:{[x] ap1[f;ap1[g;x]]}; df:{[x;y] ap1[f;ap2[g;x;y]]}; (mf;df)}
traatop:{[f;g] r:traatopraw[f;g]; iff:invtry f; ig:invtry g; if[(~nul~iff)&(~nul~ig); invadd[r;traatopraw[ig;iff]]]; r}
trafork:{[f;g;h] mf:{[x] ap2[g;ap1[f;x];ap1[h;x]]}; df:{[x;y] ap2[g;ap2[f;x;y];ap2[h;x;y]]}; (mf;df)}
tralist:{[fs] n:#fs; $[(n=1); fs@0; $[(n=2); traatop[fs@0;fs@1]; $[(n=3); trafork[fs@0;fs@1;fs@2]; $[((n!2)=0); traatop[fs@0;tralist 1_fs]; trafork[fs@0;fs@1;tralist 2_fs]]]]]}
