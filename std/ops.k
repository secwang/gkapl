/ gkapl operators and derived-function helpers

/ ---- inverse registry and variant options ----
invreg:()
vopt:()
/ gk compares closures by source and ignores captures; key invreg by bd serialization.
invadd:{[f;i] k:bd f; n:#invreg; hit:0; j:0; while[(j<n)&(hit=0); if[((invreg@j)@0)~k; hit:1]; j+:1]; if[hit=0; invreg::invreg,,(k;i)]; 1}
propget:{[tab;f] n:#tab; r:nul; i:0; while[i<n; p:tab@i; if[(p@0)~f; r:p@1; i:n]; i+:1]; r}
invfind:{[f] k:bd f; n:#invreg; r:nul; i:0; while[i<n; p:invreg@i; if[k~p@0; r:p@1; i:n]; i+:1]; r}
invtry:{[f] r:@[{invof x};f;:]; $[(r@0)=0; r@1; nul]}
invof:{[f] r:invfind f; if[~nul~r; :r]; '"DOMAIN ERROR"}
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
rgd:nopair
rgfp:nopair
rgsetd:{[f] rgd::f@1; 1}
rgsetf:{[f] rgfp::f; 1}
redid:{[f] $[nul~propget[redidreg;f]; '"DOMAIN ERROR"; propget[redidreg;f]]}
safesum:{[x;n] lim:jmax div n; &/[(~(x<(-lim)))&(~(x>lim))]}
redplus:{[x] n:#x; if[n=0; :0j]; if[n=1; :x@0]; if[safesum[x;n]; :+/x]; acc:x@0; i:1; while[i<n; acc:sadd[acc;x@i]; i+:1]; acc}
redtimes:{[x] n:#x; if[n=0; :1j]; if[n=1; :x@0]; if[0j in x; :0j]; acc:x@0; i:1; while[i<n; acc:smul[acc;x@i]; i+:1]; acc}
rfget:{[g;x] $[nul~g; nul; call1[g;x]]}
redfast:{[f;x] rfget[redfastget[f];x]}
rgo1:{[x;n] fl:rgd; i:n-2; acc:x@(n-1); while[~(i<0); acc:call2[fl;x@i;acc]; i-:1]; acc}
rgo:{[f;x;n] rgsetd f; rgo1[x;n]}
redgen:{[f;x] $[(axn x)=0; redid f; rgo[f;x;axn x]]}
red1r:{[f;x;r] $[nul~r; redgen[f;x]; r]}
red1:{[f;x] $[isat x; x; $[((axn x)=0); redid f; red1r[f;x;redfast[f;x]]]]}
redlast:{[f;x] if[isbvx x; :red1[f;x]]; $[((#^x)<2); red1[f;x]; (redlast[f;])' x]}
redfirst:{[f;x] red1[f;x]}

keep:{[a;v] v}
axred:{[f;a;x] $[(rnk x)=0; axck[a;x]; $[(rnk x)=1; keep[axck[a;x];redlast[f;x]]; $[(rnk x)=2; keep[axck[a;x];$[(axck[a;x])=0; redfirst[f;x]; redlast[f;x]]]; $[(axck[a;x])=((rnk x)-1); redlast[f;x]; redlast[f;trperm[x;axperm[(rnk x);axck[a;x]]]]]]]]}
axscan:{[f;a;x] $[(rnk x)=0; axck[a;x]; $[(rnk x)=1; keep[axck[a;x];scanlast[f;x]]; $[(rnk x)=2; keep[axck[a;x];$[(axck[a;x])=0; scanfirst[f;x]; scanlast[f;x]]]; $[(axck[a;x])=((rnk x)-1); scanlast[f;x]; trperm[scanlast[f;trperm[x;axperm[(rnk x);axck[a;x]]]];invperm[axperm[(rnk x);axck[a;x]]]]]]]]}
opred:{[f] mf:{[x] redlast[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axred[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
opred1:{[f] mf:{[x] redfirst[f;x]}; df:{[x;y] nyi2[x;y]}; am:{[ax;x] axred[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}

/ ---- scan ----
scanplus:{[x] n:#x; if[n=0; :x]; if[n=1; :x]; if[safesum[x;n]; :+\x]; out:n#x@0; acc:x@0; out[0]:acc; i:1; while[i<n; acc:sadd[acc;x@i]; out[i]:acc; i+:1]; out}
scantimes:{[x] n:#x; if[n=0; :x]; if[n=1; :x]; out:n#x@0; acc:x@0; out[0]:acc; i:1; while[i<n; acc:smul[acc;x@i]; out[i]:acc; i+:1]; out}
scanf:{[f;x] rfget[scanfget[f];x]}
scanv:{[f;x] $[(#x)=0; x; $[~(nul~scanf[f;x]); scanf[f;x]; scanvb[f;x;#x]]]}
scanvb1:{[x;n] fl:rgfp; l:kv(n#0); i:0; while[i<n; l[i]:red1[fl;(i+1)#x]; i+:1]; prv l}
scanvb:{[f;x;n] rgsetf f; scanvb1[x;n]}
scanlast:{[f;x] if[isbvx x; :scanfb[f;x;axn x]]; $[isat x; x; $[((#^x)<2); scanv[f;x]; (scanlast[f;]) ' x]]}
scanfirst:{[f;x] $[isat x; x; $[~(nul~scanf[f;x]); scanf[f;x]; $[(axn x)=0; x; scanfb[f;x;axn x]]]]}
scanfb1:{[x;n] fl:rgfp; l:kv(n#0); i:0; while[i<n; l[i]:redfirst[fl;(i+1)#x]; i+:1]; prv l}
scanfb:{[f;x;n] rgsetf f; scanfb1[x;n]}
/ seeded left scan: seed f\ x returns seed followed by the n left-fold updates
scanl1:{[s;x;n] fl:rgd; l:kv((n+1)#0); l[0]:s; acc:s; i:0; while[i<n; acc:call2[fl;acc;x@i]; l[i+1]:acc; i+:1]; prv l}
scanlgen:{[f;s;x] rgsetd f; scanl1[s;x;axn x]}
scanleft:{[f;s;x]
  if[((f~fplus)|(f~ftimes)|(f~ffloor)|(f~fceiling))&((rnk x)<2); :scanlast[f;cat2[s;x]]];
  if[isat x; :scanlgen[f;s;,x]];
  if[(rnk x)=1; :scanlgen[f;s;x]];
  (scanleft[f;s;])' x}
scanleftax:{[f;s;x]
  r:rnk x;
  $[(r<2); scanleft[f;s;x]; trperm[scanleft[f;s;trperm[x;axperm[r;0]]];invperm[axperm[r;0]]]]}

/ named registry handlers (keep std/registry.k entries short)
rfplus:{[x] $[isivec[x]; redplus x; +/x]}
sfplus:{[x] $[isivec[x]; scanplus x; +\x]}
rftimes:{[x] $[isivec[x]; redtimes x; */x]}
sftimes:{[x] $[isivec[x]; scantimes x; *\x]}
rfmin:{[x] &/x}
sfmin:{[x] &\x}
rfmax:{[x] |/x}
sfmax:{[x] |\x}
rflcm:{[x] lcm/x}
rfgcd:{[x] gcd/x}

opscanraw:{[f] mf:{[x] scanlast[f;x]}; df:{[s;x] scanleft[f;s;x]}; am:{[ax;x] axscan[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
invscanplus:{[y] $[isat y; y; $[((#^y)=1); $[((#y)=0); y; (y@0),((1_y)-(-1)_y)]; (invscanplus')' y]]}
opscan:{[f] r:opscanraw[f]; iv:propget[scaninvreg;f]; if[~nul~iv; invadd[r;iv]]; r}
opscan1:{[f] mf:{[x] scanfirst[f;x]}; df:{[s;x] scanleftax[f;s;x]}; am:{[ax;x] axscan[f;ax;x]}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}

/ ---- each ----
edok:{[x;y] if[isat x; :1]; if[isat y; :1]; (^x)~^y}
edev:{[g;x;y] x g' y}
evecdf:{[f;x;y] $[edok[x;y]; call2[f@1;x;y]; edev[f@1;x;y]]}
eachdfnm:{[id;x] old:elcur; zzv:dfnbuild[id]; b:zzv@0; zzp:frpush[old]; r:$[isat x; call1[b;x]; b' x]; zzp:frpop[]; elcur::old; r}
eachdfnd:{[id;x;y] old:elcur; zzv:dfnbuild[id]; b:zzv@1; zzp:frpush[old]; r:x b' y; zzp:frpop[]; elcur::old; r}
dfnappmV:{[id;x] old:elcur; zzv:dfnbuild[id]; zzp:frpush[old]; r:call1[zzv@0;x]; zzp:frpop[]; elcur::old; r}
dfnappmd:{[id;l;r] $[(isat l); dfnappmV[id;r]; $[((^l)~^r); dfnappmV[id;r]; eachdfnd[id;l;r]]]}
dfeachpair:{[id] ({[x] eachdfnm[id;x]};{[x;y] eachdfnd[id;x;y]})}
eachm0:{[f;x] call1[f@0;x]}
eachgenm1:{[g;x] g' x}
eachgenm:{[g;x] $[isat x; call1[g;x]; eachgenm1[g;x]]}
eachmrt2:{[f;x] $[isfn f; $[(fnidof f)<0; eachgenm[f@0;x]; $[(#ss[5:f@0;"dfnsrcon["])>0; eachgenm[f@0;x]; eachdfnm[fnidof f;x]]]; eachgenm[f@0;x]]}
eachmrt:{[f;x] $[~(nul~evecget[f]); eachm0[f;x]; eachmrt2[f;x]]}
eachgen2:{[g;x;y] x g' y}
eachdrt2:{[f;x;y] $[isfn f; $[(fnidof f)<0; eachgen2[f@1;x;y]; $[(#ss[5:f@0;"dfnsrcon["])>0; eachgen2[f@1;x;y]; eachdfnd[fnidof f;x;y]]]; eachgen2[f@1;x;y]]}
eachdrt:{[f;x;y] $[~(nul~evecget[f]); evecdf[f;x;y]; eachdrt2[f;x;y]]}
opeachraw:{[f] if[~(nul~evecget[f]); :(f@0;{[x;y] evecdf[f;x;y]})]; if[isfn f; id:fnidof f; if[~(id<0); src:5:f@0; if[~((#ss[src;"dfnsrcon["])>0); :dfeachpair[id]]]]; ({[x] fv:f@0; $[isat x; fv[x]; fv' x]};{[x;y] fv:f@1; x fv' y})}
opeach:{[f] r:opeachraw[f]; iff:invtry f; if[~nul~iff; invadd[r;opeachraw[iff]]]; r}

/ ---- commute ----
opcomm:{[f] mf:{[x] ap2[f;x;x]}; df:{[x;y] ap2[f;y;x]}; (mf;df)}

/ ---- composition ----
opcomposeraw:{[f;g] mf:{[x] ap1[f; ap1[g;x]]}; df:{[x;y] ap2[f;x; ap1[g;y]]}; (mf;df)}
opcompose:{[f;g] r:opcomposeraw[f;g]; iff:invtry f; ig:invtry g; if[(~nul~iff)&(~nul~ig); invadd[r;opcomposeraw[ig;iff]]]; r}
opover:{[f;g] mf:{[x] ap1[f; ap1[g;x]]}; df:{[x;y] ap2[f; ap1[g;x]; ap1[g;y]]}; (mf;df)}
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
rankdy:{[f;r;x;y] rl:$[isat r; r; r@0]; rrk:$[isat r; r; $[((#r)=1); r@0; r@1]]; rl:rc[rl;x]; rr:rc[rrk;y]; cx:cells[x;rl]; cy:cells[y;rr]; xl:cx@0; fx:cx@1; yl:cy@0; fy:cy@1; $[(fx~fy); rankpair[f;xl;yl;fx]; $[((#fx)=0); rankextl[f;x;yl;fy]; $[((#fy)=0); rankextr[f;xl;y;fx]; $[((#fx)=(#fy)); '"LENGTH ERROR"; '"RANK ERROR"]]]]}
oprankraw:{[f;r] mf:{[x] rankmono[f;r;x]}; df:{[x;y] rankdy[f;r;x;y]}; am:{[ax;x] nyi x}; ad:{[ax;x;y] nyi2[x;y]}; (mf;df;am;ad)}
oprank:{[f;r] p:oprankraw[f;r]; iff:invtry f; if[~nul~iff; invadd[p;oprankraw[iff;r]]]; p}
powfnm:{[f;g;x] cur:x; out:x; done:0; cnt:0; while[~done; nx:ap1[f;cur]; gc:gcond[ap2[g;nx;cur]]; if[gc=1; out:nx; done:1]; if[gc=0; cur:nx; cnt+:1]; if[cnt>10000000; '"LIMIT ERROR"]]; out}
powfnd:{[f;g;x;y] cur:y; out:y; done:0; cnt:0; while[~done; nx:ap2[f;x;cur]; gc:gcond[ap2[g;nx;cur]]; if[gc=1; out:nx; done:1]; if[gc=0; cur:nx; cnt+:1]; if[cnt>10000000; '"LIMIT ERROR"]]; out}

diadd:{[x;y] y-x}
disub:{[x;y] x-y}
dimul:{[x;y] y%x}
didiv:{[x;y] x%y}
invdyc:{[g;x;y] $[nul~g; '"DOMAIN ERROR"; g[x;y]]}
invdy:{[f;x;y] invdyc[propget[dyinvreg;f];x;y]}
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

groupidx:{[x]
  n:axn x;
  uks:kv 0#0; idxs:kv 0#0;
  i:0;
  while[i<n;
    cell:x@i;
    found:-1; j:0;
    while[(j<#uks)&(found<0);
      if[(uks@j)~cell; found:j];
      j+:1];
    if[found<0;
      uks:uks,,cell;
      idxs:idxs,,(,i)];
    if[~(found<0);
      idxs[found]:(idxs@found),i];
    i+:1];
  (uks;idxs)}
keyone:{[f;x;y]
  xs:$[isat x; ,x; x];
  if[(rnk xs)<3;
    ks:?xs;
    gs:=xs];
  if[(rnk xs)>2;
    gr:groupidx[xs];
    ks:gr@0;
    gs:gr@1];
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
stencilN:{[f;y;w;m]
  sh:^y; r:#sh;
  if[~((#w)=r); '"DOMAIN ERROR"];
  if[~((#m)=r); '"DOMAIN ERROR"];
  nps:kv(r#0j); b:kv(r#0j);
  i:0; zero:0;
  while[i<r;
    wi:w@i; mi:m@i;
    if[(wi<1)|(mi<1); '"DOMAIN ERROR"];
    if[(sh@i)=0; zero:1];
    nps[i]:$[(sh@i)=0; 0; 1+((sh@i)-1) div mi];
    b[i]:(wi-1) div 2;
    i+:1];
  if[zero=1; :0#0j];
  np:prodv nps;
  if[np=0; :0#0j];
  yst:kv(r#0j); acc:1; k:r-1;
  while[~(k<0); yst[k]:acc; acc:acc*(sh@k); k-:1];
  xf:fl y; fv:fillof y;
  wsize:prodv w;
  res:kv 0#0;
  p:0;
  while[p<np;
    q:p; st:kv(r#0j); pads:kv(r#0j); k:r-1;
    while[~(k<0);
      nk:nps@k; pk:q!nk; q:q div nk;
      cpos:pk*(m@k); si:cpos-(b@k);
      st[k]:si;
      pb:0|(-si); pa:0|((si+(w@k))-(sh@k));
      pads[k]:pb-pa;
      k-:1];
    win:0#xf; o:0;
    while[o<wsize;
      qq:o; src:0; ok:1; k:r-1;
      while[~(k<0);
        wk:w@k; ck:qq!wk; qq:qq div wk;
        sk:(st@k)+ck;
        if[(sk<0)|(~(sk<(sh@k))); ok:0];
        if[ok=1; src:src+(sk*(yst@k))];
        k-:1];
      win:win,$[ok=1; xf@src; fv];
      o+:1];
    win:rs[w;win];
    pv:$[(r=1); pads@0; pads];
    res:res,,ap2[f;pv;win];
    p+:1];
  mixresf[res;nps]}
stgoN:{[f;g;x;rk] p:snorm[g;rk]; stencilN[f;x;p@0;p@1]}
opstencil:{[f;r]
  mf:{[x] rk:rnk x; $[(rk=1); stgo1[f;r;x]; $[(rk=2); stgo2[f;r;x]; stgoN[f;r;x;rk]]]};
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
innerN:{[f;g;x;y]
  rx:rnk x; ry:rnk y;
  if[(rx=0)&(ry=0); :ap2[g;x;y]];
  if[rx=0;
    sy:^y; ky:sy@0; yp:$[(ry=1); 0#0j; sy@(1+!((ry-1)))];
    yps:prodv yp; nout:yps;
    if[nout=0; :0#0j];
    yf:fl y; l:kv(nout#0); sfx:0;
    while[sfx<nout;
      terms:kv(ky#0); k:0;
      while[k<ky; terms[k]:ap2[g;x;yf@((k*yps)+sfx)]; k+:1];
      l[sfx]:red1[f;terms];
      sfx+:1];
    if[(#yp)=0; :l@0];
    :rs[yp;prv l]];
  if[ry=0;
    sx:^x; kx:sx@(rx-1); xp:$[(rx=1); 0#0j; sx@(!(rx-1))];
    xps:prodv xp; nout:xps;
    if[nout=0; :0#0j];
    xf:fl x; l:kv(nout#0); pfx:0;
    while[pfx<nout;
      terms:kv(kx#0); k:0;
      while[k<kx; terms[k]:ap2[g;xf@((pfx*kx)+k);y]; k+:1];
      l[pfx]:red1[f;terms];
      pfx+:1];
    if[(#xp)=0; :l@0];
    :rs[xp;prv l]];
  sx:^x; sy:^y;
  kx:sx@(rx-1); ky:sy@0;
  if[~((kx=ky)); '"LENGTH ERROR"];
  xp:$[(rx=1); 0#0j; sx@(!(rx-1))];
  yp:$[(ry=1); 0#0j; sy@(1+!((ry-1)))];
  xps:prodv xp; yps:prodv yp; nout:xps*yps;
  outsh:xp,yp;
  if[nout=0; :0#0j];
  xf:fl x; yf:fl y;
  l:kv(nout#0);
  pfx:0;
  while[pfx<xps;
    sfx:0;
    while[sfx<yps;
      terms:kv(kx#0); k:0;
      while[k<kx; terms[k]:ap2[g;xf@((pfx*kx)+k);yf@((k*yps)+sfx)]; k+:1];
      l[(pfx*yps)+sfx]:red1[f;terms];
      sfx+:1];
    pfx+:1];
  if[(#outsh)=0; :l@0];
  rs[outsh;prv l]}
isafe:{[v;lim] &/((v<lim)&(v>(-lim)))}
safeip:{[x;y;k] if[k=0; :1]; lim:(_ sqrt[9.0e18 % k])-1.0; if[lim<1; :0]; (isafe[fl x;lim])&isafe[fl y;lim]}
inner2:{[f;g;x;y] rx:rnk x; ry:rnk y; out:nul; fast:((f~rolereg[`plus])&(g~rolereg[`times])); if[(rx=0)&(ry=0); out:ap2[g;x;y]]; if[(rx=1)&(ry=1); if[fast; out:red1[f;mul2[x;y]]]; if[nul~out; out:dot1[f;g;x;y]]]; if[(rx=2)&(ry=1); if[fast; if[safeip[x;y;#y]; out:x mul y]]; if[nul~out; out:matvec[f;g;x;y]]]; if[(rx=1)&(ry=2); if[fast; if[safeip[x;y;#x]; out:(+y) mul x]]; if[nul~out; out:vecmat[f;g;x;y]]]; if[(rx=2)&(ry=2); k:$[((#x)>0); #x@0; 0]; if[fast; if[safeip[x;y;k]; out:x mul y]]; if[nul~out; out:matmat[f;g;x;y]]]; if[nul~out; out:innerN[f;g;x;y]]; out}
opinner:{[f;g] mf:{[x] inner2[f;g;x;x]}; df:{[x;y] inner2[f;g;x;y]}; (mf;df)}

/ ---- outer product: operand f -> dyadic pair ----
/ Common scalar primitives use gk each-left (x f\ y), which is a native vectorized
/ outer product when the left argument is a numeric atom or vector.  Keep the
/ generic pair loop for other operations and higher-rank/mixed inputs.
outerrange:{[x;y;lim] if[~((isint[abs 4:x])&(isint[abs 4:y])); :1]; (isafe[fl x;lim])&isafe[fl y;lim]}
outertry:{[f;x;y]
  k:0;
  if[f~fplus; k:1]; if[f~fminus; k:2]; if[f~ftimes; k:3];
  if[f~fdivide; k:4]; if[f~ffloor; k:5]; if[f~fceiling; k:6];
  if[f~fless; k:7]; if[f~fgreater; k:8]; if[f~fequal; k:9];
  if[k=0; :nul];
  if[~(((rnk x)<2)&(numty[abs 4:x])&(numty[abs 4:y])); :nul];
  if[(k=1)|(k=2); if[~outerrange[x;y;4000000000000000000j]; :nul]];
  if[k=3; if[~outerrange[x;y;3037000499j]; :nul]];
  if[k=1; :x+\y]; if[k=2; :x-\y]; if[k=3; :x*\y];
  if[k=4; :x%\y]; if[k=5; :x&\y]; if[k=6; :x|\y];
  if[k=7; :x<\y]; if[k=8; :x>\y]; :x=\y}
outer2:{[f;x;y] r:outertry[f;x;y]; if[~nul~r; :r]; xa:fl x; ya:fl y; n:#xa; m:#ya; l:kv((n*m)#0); i:0; while[i<n; j:0; while[j<m; l[(i*m)+j]:ap2[f;xa@i;ya@j]; j+:1]; i+:1]; sh:(^x),(^y); if[(#sh)=0; :l@0]; rs[sh;l]}
opouter:{[f] mf:{[x] nyi x}; df:{[x;y] outer2[f;x;y]}; (mf;df)}

/ ---- replicate / expand (slash with array left operand) ----
repv:{[a;x] n:#a; r:kv 0#0; i:0; while[i<n; c:a@i; if[c>0; j:0; while[j<c; r:r,,x@i; j+:1]]; i+:1]; prv r}
rep2:{[a;x]
  if[(isat a)&(isat x); :repv[(,a);,x]];
  if[((#^x)=1);
    n:#x;
    ax:$[isat a; n#a; $[((#a)=1); n#(a@0); a]];
    :repv[ax;x]];
  reprow[a;x]}
reprow:{[a;x] n:#a; l:kv 0#0; i:0; while[i<n; c:a@i; if[c>0; j:0; while[j<c; l:l,,x@i; j+:1]]; i+:1]; l}
constfn:{[a] mf:{[x] a}; df:{[x;y] a}; (mf;df)}
/ ---- expand (backslash with array left operand) ----
maskok:{[a] if[~isivec a; :0]; &/[(a=0)|(a=1)]}
expandv:{[a;x]
  av:$[isat a; ,a; a];
  f:fillof x;
  n:#av;
  if[~(isat x); if[~((+/av)=#x); '"LENGTH ERROR"]];
  out:0#x;
  xi:0; i:0;
  while[i<n;
    if[(av@i)=1; out:out,$[isat x; x; x@xi]; xi+:1];
    if[(av@i)=0; out:out,f];
    i+:1];
  out}
expandlast:{[a;x]
  av:$[isat a; ,a; a];
  if[~maskok av; '"DOMAIN ERROR"];
  if[isat x; :expandv[av;x]];
  sh:^x; r:#sh;
  if[(r=1);
    if[~((+/av)=#x); '"LENGTH ERROR"];
    :expandv[av;x]];
  ld:sh@(r-1);
  if[~((+/av)=ld); '"LENGTH ERROR"];
  outer:prodv sh@(!(r-1));
  xf:fl x;
  out:0#xf;
  i:0;
  while[i<outer;
    out:out,expandv[av; xf@((i*ld)+!ld)];
    i+:1];
  rs[(sh@(!(r-1))),#av;out]}
expandfirst:{[a;x]
  av:$[isat a; ,a; a];
  if[~maskok av; '"DOMAIN ERROR"];
  if[isat x; :expandv[av;x]];
  sh:^x; r:#sh;
  if[(r=1);
    if[~((+/av)=#x); '"LENGTH ERROR"];
    :expandv[av;x]];
  m:sh@0;
  if[~((+/av)=m); '"LENGTH ERROR"];
  tail:1_sh;
  tsz:prodv tail;
  xf:fl x;
  f:fillof x;
  out:0#xf;
  xi:0; i:0; n:#av;
  while[i<n;
    if[(av@i)=1; out:out,xf@((xi*tsz)+!tsz); xi+:1];
    if[(av@i)=0; out:out,tsz#f];
    i+:1];
  rs[((#av),tail);out]}
fslash:(monoerr;{[x;y] rep2[x;y]})
fbslash:(monoerr;{[x;y] expandlast[x;y]})
slashd:{[l;r] $[isfn l; ap1[opred[l];r]; rep2[l;r]]}
slash1d:{[l;r] $[isfn l; ap1[opred1[l];r]; rep2[l;r]]}
bslashd:{[l;r] $[isfn l; ap1[opscan[l];r]; expandlast[l;r]]}
bslash1d:{[l;r] $[isfn l; ap1[opscan1[l];r]; expandfirst[l;r]]}

/ ---- bracket application / indexing ----
bap:{[f;args] a:$[((4:args)>0); ,args; args]; n:#a; $[(n=1); ap1[f;a@0]; $[(n=2); ap2[f;a@0;a@1]; '"VALENCE ERROR"]]}
/ dict keys: gk dict keys are C identifiers (letters/digits, no leading digit,
/ no underscore).  Encode other bytes as X<hex> so APL string keys round-trip
/ through `d['open_ms']`, `⎕keys`, and gk native CSV headers.
khex:"0123456789abcdef"
khexv:{[b] $[((b>47)&(b<58)); b-48; $[((b>96)&(b<103)); b-87; -1]]}
keyenc:{[s]
  bs:ic cvec s; n:#bs; o:""; i:0;
  while[i<n;
    b:bs@i;
    ok:((b>64)&(b<91))|((b>96)&(b<123));
    if[i>0; ok:ok|((b>47)&(b<58))];
    if[b=88; ok:0];
    if[ok; o:o,ci b];
    if[~ok; o:o,"X",(khex@(b div 16)),(khex@(b-16*(b div 16)))];
    i+:1];
  o}
keydec:{[s]
  bs:ic cvec s; n:#bs; o:""; i:0;
  while[i<n;
    b:bs@i; done:0;
    if[(b=88)&((i+2)<n);
      h:khexv[bs@(i+1)]; l:khexv[bs@(i+2)];
      if[(h>(-1))&(l>(-1)); o:o,ci[(16*h)+l]; i:i+2; done:1]];
    if[done=0; o:o,ci b];
    i:i+1];
  o}
dkey:{[i]
  t:4:i;
  if[(t=4)|(t=(-4)); :i];
  if[(t=3)|(t=(-3)); :`$keyenc[cvec i]];
  if[t=0;
    n:#i; ks:(); j:0;
    while[j<n;
      e:i@j; te:4:e;
      if[(te=3)|(te=(-3)); ks:ks,,keyenc[cvec e]];
      if[(te=4)|(te=(-4)); ks:ks,,($ e)];
      j+:1];
    :`$ ks];
  `$ $[t=3; ,i; i]}
ixd1:{[x;i]
  if[nul~i; :x . ()];
  k:dkey i;
  kt:4:k;
  v:x[k];
  if[(kt=4)&(~(nul~v)); :v];
  ks:!x;
  if[kt=4; if[~((k in ks)); '"INDEX ERROR"]; :v];
  if[kt=(-4);
    n:#k; j:0; ok:1;
    while[(j<n)&ok;
      if[~((k@j) in ks); ok:0];
      j+:1];
    if[ok=0; '"INDEX ERROR"];
    :v];
  if[~((k in ks)); '"INDEX ERROR"];
  :v}
unboxidx:{[i] if[isbxx i; :first1[i]]; i}
l1:{[x] r:kv(1#0); r[0]:x; r}
ixfirst:{[x;i]
  if[((4:x)=5); :ixd1[x;i]];
  i:unboxidx i;
  r:rnk x;
  if[r=0; '"RANK ERROR"];
  n:axn x;
  if[isat i;
    jf:(,i)-sIO;
    if[(|/ (jf<0))|(|/ (~(jf<n))); '"INDEX ERROR"];
    if[r=1;
      if[((4:x)<0); :(x@jf)@0];
      :x@(jf@0)];
    :x@(jf@0)];
  vf:$[((4:i)=0); fl i; i];
  if[~(isnumarr vf); '"DOMAIN ERROR"];
  jf:vf-sIO;
  if[(|/ (jf<0))|(|/ (~(jf<n))); '"INDEX ERROR"];
  :x@(i-sIO)}
ix1:{[x;i] if[((4:x)=5); :ixd1[x;i]]; :ixfirst[x;i]}
ix2:{[x;i;j] s:^x; r1:ixrow[x;i]; $[(nul~j); r1; ixcol[r1;j]]}
ixrow:{[x;i] $[(nul~i); x; ix1[x;i]]}
ixcol:{[x;j] if[(rnk x)=1; :ixfirst[x;j]]; jj:$[isat j; ,j; j]; js:jj-sIO; n:((^x)@1); $[(|/ (js<0))|(|/ (~(js<n))); '"INDEX ERROR"; ({[r;jj] r@jj}[;js])' x]}
ix:{[v;ax] if[((#ax)=2)&((ax@0)~`ax); if[~isfn v; if[(rnk v)<3; :ix1[v;ax@1]]]]; args:1_ax; $[isfn v; bap[v;args]; ixarr[v;args]]}
ixn:{[v;args]
  r:rnk v; sh:^v; xf:fl v; xa:#args;
  if[xa>r; '"INDEX ERROR"];
  sels:kv(r#0); lens:kv(r#0j); keep:kv(r#0);
  k:0;
  while[k<r;
    arg:$[k<xa; args@k; nul];
    if[nul~arg;
      sels[k]:!sh@k; lens[k]:sh@k; keep[k]:1];
    if[~nul~arg;
      jj:selidx[arg;sh@k];
      sels[k]:jj; lens[k]:#jj;
      keep[k]:$[isat arg;0;1]];
    k+:1];
  st:kv(r#0j); acc:1; k:r-1;
  while[~(k<0); st[k]:acc; acc:acc*(sh@k); k-:1];
  total:prodv lens;
  odsh:kv 0#0j; k:0;
  while[k<r; if[(keep@k)=1; odsh:odsh,lens@k]; k+:1];
  out:0#xf;
  o:0;
  while[o<total;
    q:o; src:0; k:r-1;
    while[~(k<0);
      lk:lens@k; ck:q!lk; q:q div lk;
      src:src+((sels[k]@ck)*(st@k));
      k-:1];
    out:out,xf@src;
    o+:1];
  if[(#odsh)=0; :out@0];
  rs[odsh;out]}
ixarr:{[v;args]
  n:#args;
  if[((4:v)=5);
    if[n=0; :v . ()];
    if[n=1; :ixd1[v;args@0]];
    if[nul~args@0;
      vals:v . (); m:#vals; out:(); j:0;
      while[j<m; out:out,,ixarr[vals@j;1_args]; j+:1];
      :out];
    v0:ixd1[v;args@0];
    :ixarr[v0;1_args]];
  if[n=0; :v];
  r:rnk v; if[n=1; :ixfirst[v;args@0]]; $[(r=2); ix2[v;args@0;args@1]; ixn[v;args]]}
selidx:{[sel;n] if[nul~sel; :!n]; sel:unboxidx sel; if[isat sel; j:sel-sIO; if[(j<0)|(~(j<n)); '"INDEX ERROR"]; :,j]; if[(4:sel)=0; sel:fl sel]; if[~(isnumarr sel); '"DOMAIN ERROR"]; j:sel-sIO; if[(|/ (j<0))|(|/ (~(j<n))); '"INDEX ERROR"]; j}
setbox1:{[v;j;b]
  it:$[isbxx b; first1[b]; b];
  n:#v; m:n#0; k:0;
  while[k<#j; m[j@k]:1; k+:1];
  out:kv(n#0); i:0;
  while[i<n;
    if[(m@i)=1; out[i]:it];
    if[(m@i)=0; out[i]:v@i];
    i+:1];
  out}
setgen1:{[v;j;rhs]
  n:#v; m:#j;
  out:kv(n#0); i:0;
  while[i<n; out[i]:v@i; i+:1];
  if[isat rhs; k:0; while[k<m; out[j@k]:rhs; k+:1]; :out];
  if[isbxx rhs; k:0; it:first1[rhs]; while[k<m; out[j@k]:it; k+:1]; :out];
  if[m=0; :out];
  if[(m=1)&((4:v)=0); out[j@0]:rhs; :out];
  rn:#rhs;
  if[m=1; out[j@0]:rhs@0; :out];
  if[~(rn=m); '"LENGTH ERROR"];
  k:0; while[k<m; out[j@k]:rhs@k; k+:1];
  out}
setix1:{[v;ii;rhs]
  n:axn v; j:selidx[ii;n];
  if[isbxx rhs; :setbox1[v;j;rhs]];
  if[((4:v)=0)|((4:rhs)=0); :setgen1[v;j;rhs]];
  if[((4:rhs)<0)&((#rhs)=1)&((#j)>1); :setbox1[v;j;rhs]];
  @[v;j;:;rhs]}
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
setixn:{[v;args;rhs]
  r:rnk v; sh:^v; xf:fl v; xa:#args;
  if[xa>r; '"INDEX ERROR"];
  sels:kv(r#0); lens:kv(r#0j);
  k:0;
  while[k<r;
    arg:$[k<xa; args@k; nul];
    if[nul~arg; sels[k]:!sh@k; lens[k]:sh@k];
    if[~nul~arg; jj:selidx[arg;sh@k]; sels[k]:jj; lens[k]:#jj];
    k+:1];
  total:prodv lens;
  if[total=0; :v];
  rf:fl rhs; rn:#rf;
  vals:$[rn=total; rf; rn=1; total#(rf@0); '"LENGTH ERROR"];
  st:kv(r#0j); acc:1; k:r-1;
  while[~(k<0); st[k]:acc; acc:acc*(sh@k); k-:1];
  nsrc:#xf; vidx:nsrc#-1j;
  o:0;
  while[o<total;
    q:o; src:0; k:r-1;
    while[~(k<0);
      lk:lens@k; ck:q!lk; q:q div lk;
      src:src+((sels[k]@ck)*(st@k));
      k-:1];
    vidx[src]:o;
    o+:1];
  out:0#xf; p:0;
  while[p<nsrc;
    vi:vidx@p;
    if[~(vi<0); out:out,vals@vi];
    if[vi<0; out:out,xf@p];
    p+:1];
  rs[sh;out]}
setixd:{[v;args;rhs]
  r:rnk v; n:#args;
  if[r=1; if[n=1; :setix1[v;args@0;rhs]]; '"INDEX ERROR"];
  if[r=2; if[n=1; :setix2[v;(args@0;nul);rhs]]; if[n=2; :setix2[v;args;rhs]]; '"INDEX ERROR"];
  setixn[v;args;rhs]}
setdict1:{[v;idx;rhs] k:dkey idx; @[v;k;:;rhs]}
setdictp:{[v;args;rhs]
  if[((#args)=1); :setdict1[v;args@0;rhs]];
  path:(); i:0; n:#args;
  while[i<n;
    a:args@i;
    if[~nul~a;
      path:path,,$[isnumarr[a]; a; dkey[a]]];
    i+:1];
  .[v;path;:;rhs]}
ixnat:{[v;i;x] if[~((4:i)>0); :0]; if[~(((4:i)=1)|((4:i)=2)|((4:i)=8)|((4:i)=9)); :0]; if[~((#^v)=1); :0]; if[((4:v)=(-1))|((4:v)=(-2))|((4:v)=(-8))|((4:v)=(-9)); if[(4:x)>0; :1]; if[(#x)=1; :1]; :0]; if[(4:v)=0; :1]; if[((4:v)=(-3))|((4:v)=(-4)); if[(4:x)>0; :1]; if[((4:x)=0)&((#x)=1); :1]; :0]; 0}
ixval:{[v;x] if[((4:x)=0)&((#x)=1); :x@0]; if[((#^v)=1)&((((4:v)=(-1))|((4:v)=(-2))|((4:v)=(-8))|((4:v)=(-9)))&((4:x)<0)&((#x)=1)); :x@0]; x}
setix:{[v;idx;rhs]
  if[((4:idx)=0)&((#idx)>0);
    if[(idx@0)~`ax;
      if[((4:v)=5); :setdictp[v;1_idx;rhs]];
      :setixd[v;1_idx;rhs]]];
  if[((4:v)=5); :setdict1[v;idx;rhs]];
  if[isat idx; t:4:v; if[((t=(-1))|(t=(-2))|(t=(-8))|(t=(-9)))&((rnk v)=1); j:selidx[idx;axn v]; :@[v;j;:;rhs]]]; if[(rnk v)=1; s:$[isat idx; ,idx; idx]; :setix1[v;s;rhs]]; setixn[v;,idx;rhs]}

modix:{[v;idx;f;y] args:idx; if[((#args)>1)&((args@0)~`ax); args:1_args];
  if[((4:v)=5);
    if[~((#args)=1);
      old:ixarr[v;args];
      nv:ap2[f;old;y];
      :setdictp[v;args;nv]];
    k:dkey args@0;
    if[((4:k)=4);
      if[~((k in !v)); '"INDEX ERROR"];
      nv:ap2[f;v[k];y];
      :setdict1[v;k;nv]];
    ks:k; n:#ks; out:v; i:0;
    if[isat y;
      while[i<n;
        if[~((ks@i) in !out); '"INDEX ERROR"];
        old:out[ks@i]; nv:ap2[f;old;y];
        out:@[out;ks@i;:;nv];
        i+:1];
      :out];
    if[~((#y)=n); '"LENGTH ERROR"];
    while[i<n;
      if[~((ks@i) in !out); '"INDEX ERROR"];
      old:out[ks@i]; nv:ap2[f;old;y@i];
      out:@[out;ks@i;:;nv];
      i+:1];
    :out];
  if[~((#args)=1); nyi2[v;idx]];
  if[~((rnk v)=1); nyi2[v;idx]];
  ii:args@0; js:selidx[ii;#v]; cnt:#js;
  if[cnt=0; :v];
  yscalar:((rnk y)=0);
  if[yscalar=0; if[~((tally y)=cnt); '"LENGTH ERROR"]];
  out:v; k:0;
  while[k<cnt; j:js@k; old:out@j; yv:$[yscalar=1; y; y@k]; nv:ap2[f;old;yv]; out:setix1[out;j;nv]; k+:1];
  out}

/ ---- At (@): f@g Y update selected items ----
atpos:{[g;y]
  if[isfn g;
    m:ap1[g;y];
    if[~((^m)~^y); '"DOMAIN ERROR"];
    :sIO+&fl m];
  :unboxidx g}
atext:{[old;new] if[(rnk old)=0; :new]; if[isbxx new; :new]; if[(rnk new)=0; :rs[^old;new]]; if[~((^new)~^old); '"LENGTH ERROR"]; new}
setfirst1:{[y;g;nv2]
  r:rnk y;
  gv:unboxidx g;
  if[isat gv; gv:,gv];
  if[(4:gv)=0; gv:fl gv];
  vf:fl nv2;
  if[r=1; :setix1[y;gv;vf]];
  if[r=2; :setix2[y;(gv;nul);vf]];
  :setixn[y;(l1[gv]);vf]}
atcore:{[f;g;x;y;dy]
  if[(rnk y)=0; '"RANK ERROR"];
  gf:isfn g;
  if[gf=1;
    m:ap1[g;y];
    if[~((^m)~^y); '"DOMAIN ERROR"];
    pos:sIO+&fl m;
    if[(#pos)=0; :y];
    if[~((isnst y)|(isbvx y)|(isbxx y));
      old:(fl y)@pos;
      nv:$[dy; $[isfn f; ap2[f;x;old]; f]; $[isfn f; ap1[f;old]; f]];
      nv2:atext[old;nv];
      nf:fl y; nf:@[nf;pos;:;fl nv2];
      :rs[^y;nf]];
    old:ixfirst[y;pos];
    nv:$[dy; $[isfn f; ap2[f;x;old]; f]; $[isfn f; ap1[f;old]; f]];
    :setix1[y;pos;nv];
  ];
  if[(~isfn g)&((^g)~^y)&(isnumarr fl g)&(&/[(fl g=0)|(fl g=1)]);
    pos:sIO+&fl g;
    if[(#pos)=0; :y];
    if[~((isnst y)|(isbvx y)|(isbxx y));
      old:(fl y)@pos;
      nv:$[dy; $[isfn f; ap2[f;x;old]; f]; $[isfn f; ap1[f;old]; f]];
      nv2:atext[old;nv];
      nf:fl y; nf:@[nf;pos;:;fl nv2];
      :rs[^y;nf]];
    old:ixfirst[y;pos];
    nv:$[dy; $[isfn f; ap2[f;x;old]; f]; $[isfn f; ap1[f;old]; f]];
    :setix1[y;pos;nv]];
  gv0:unboxidx g;
  if[((#^gv0)=1)&((#gv0)=0); :y];
  old:ixfirst[y;g];
  nv:$[dy; $[isfn f; ap2[f;x;old]; f]; $[isfn f; ap1[f;old]; f]];
  if[~((isnst y)|(isbvx y)|(isbxx y)); nv2:atext[old;nv]; :setfirst1[y;g;nv2]];
  gv:unboxidx g;
  :setix1[y;gv;nv]}
at1:{[f;g;y] atcore[f;g;0;y;0]}
at2:{[f;g;x;y] atcore[f;g;x;y;1]}
opat:{[f;g] mf:{[y] at1[f;g;y]}; df:{[x;y] at2[f;g;x;y]}; (mf;df)}

/ ---- user-defined operator application ----
doprun:{[o;f;g] l:o@1; l[f;g]}

/ ---- trains (Dyalog tacit programming) ----
traatopraw:{[f;g] mf:{[x] ap1[f;ap1[g;x]]}; df:{[x;y] ap1[f;ap2[g;x;y]]}; (mf;df)}
traatop:{[f;g] r:traatopraw[f;g]; iff:invtry f; ig:invtry g; if[(~nul~iff)&(~nul~ig); invadd[r;traatopraw[ig;iff]]]; r}
trafork:{[f;g;h] mf:{[x] ap2[g;ap1[f;x];ap1[h;x]]}; df:{[x;y] ap2[g;ap2[f;x;y];ap2[h;x;y]]}; (mf;df)}
tralist:{[fs] n:#fs; $[(n=1); fs@0; $[(n=2); traatop[fs@0;fs@1]; $[(n=3); trafork[fs@0;fs@1;fs@2]; $[((n!2)=0); traatop[fs@0;tralist 1_fs]; trafork[fs@0;fs@1;tralist 2_fs]]]]]}
