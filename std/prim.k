/ gkapl runtime: function values, array helpers, primitive pairs

/ ---- system variables ----
sIO:0
sPP:7
sPW:120
sML:1
sRL:0
emp:0#0j
kevsrc:""
kevset:{[s] kevsrc::s}
/ ⎕pp is gk's \p. The lexer rewrites \p 0 to 17, and values above 17 clamp to 17.
ppmap:{[k]if[1; r:0j+k; if[r=0; r:17]; if[r>17; r:17]; :(r)]}
ppapply:{[k]if[1; k:ppmap k; . "\\p ",($k); sPP::k; :(k)]}
ppset:{[n]if[1; if[~isat n; '"DOMAIN ERROR"]; t:4:n; if[~((t=1)|(t=2)|(t=8)|(t=9)); '"DOMAIN ERROR"]; if[~(n=_ n); '"DOMAIN ERROR"]; if[n<0; '"DOMAIN ERROR"]; :(ppapply 0j+_ n)]}
ppget:{[] sPP}
gz:0
gvbump:{[v]if[1; gz::gz+1; :(v)]}

/ ---- function values ----
/ (monadic; dyadic), (monadic; dyadic; tag), or axis form
/ (monadic; dyadic; axis-monadic; axis-dyadic). tag is an integer.
isfn:{[v] $[((4:v)=0); $[((#v)>1); $[((#v)<5); $[((4:v@0)=7); ((4:v@1)=7); 0]; 0]; 0]; 0]}
call1:{[g;x] :g[x]}
call2:{[g;x;y] :g[x;y]}
ap1:{[f;x] $[isfn[f]; call1[f@0;x]; '"VALUE ERROR"]}
ap2:{[f;x;y] $[isfn[f]; call2[f@1;x;y]; '"VALUE ERROR"]}
pstrand1:{[f;x]if[1; o:kv(2#0); o[0]:f; o[1]:x; :(o)]}
pstrandv:{[f;xs]if[1; n:#xs; o:kv((n+1)#0); o[0]:f; i:0; while[i<n; o[i+1]:xs@i; i+:1]; :(o)]}
papp1:{[f;x] $[isfn f; ap1[f;x]; pstrand1[f;x]]}
pappn:{[f;xs] $[isfn f; ap1[f;xs]; pstrandv[f;xs]]}
monoerr:{[x] '"VALENCE ERROR"}
bmap:ci !256
nopair:(monoerr;monoerr)
nyi:{[x] '"NYI"}
nyi2:{[x;y] '"NYI"}

/ ---- name mangling & source formatting ----
men:{[nm]if[1; bs:ic nm; o:"V"; i:0; n:#bs; while[i<n; b:bs@i; $[(b=113); o:o,"qq"; ((b>47)&b<58)|((b>64)&b<91)|((b>96)&b<123); o:o,ci b; o:o,"q",hb ,ci b]; i+:1]; :(o)]}
escs:{[s]if[1; bs:ic s; o:""; i:0; n:#bs; while[i<n; b:bs@i; $[b=34; o:o,"\\\""; b=92; o:o,"\\\\"; b=10; o:o,"\\n"; b=9; o:o,"\\t"; (b>31)&b<127; o:o,ci b; b>127; o:o,ci b; o:o,"\\",hb ,ci b]; i+:1]; :("\"",o,"\"")]}

/ ---- array helpers ----
isat:{[x] (4:x)>0}
rnk:{[x] #^x}
mo:{[f;x] $[isat x; f x; (mo[f])' x]}
ewy:{[f;x;y] $[((#^y)=1); (f[x;])' y; (ewy[f;x;])' y]}
ewx:{[f;x;y] $[((#^x)=1); (f[;y])' x; (ewx[f; ;y])' x]}
ews:{[f;x;y] $[(^x)~^y; $[((#^x)=1); x f' y; (ews[f])'[x;y]]; $[((#^x)=(#^y)); '"LENGTH ERROR"; '"RANK ERROR"]]}
ew:{[f;x;y] $[(4:x)>0; $[(4:y)>0; f[x;y]; ewy[f;x;y]]; $[(4:y)>0; ewx[f;x;y]; ews[f;x;y]]]}
fl:{[x] $[isat x; ,x; $[((4:x)<0); x; ,/fl' x]]}
strand:{[xs] $[1=#xs; xs@0; mksts xs]}
mksts:{[xs]if[1; n:#xs; l:kv(n#0); i:0; while[i<n; l[i]:xs@i; i+:1]; :(l)]}
normsh:{[sh] $[(4:sh)>0; ,sh; sh]}
cyc:{[n;v] $[n=0; 0#0j; n#v]}
filltype:{[x]if[1;
  t:4:x;
  if[~(t=0); :t];
  n:#x;
  if[n=0; :0];
  i:0; out:0;
  while[(i<n)&(out=0);
    ti:filltype[x@i];
    if[~(ti=0); out:ti];
    i+:1];
  :(out)]}
fillof:{[x]if[1;
  t:filltype x;
  :($[((t=3)|(t=(-3))); " "; ((t=4)|(t=(-4))); `; ((t=2)|(t=(-2))|(t=9)|(t=(-9))); 0.0; ((t=8)|(t=(-8))); 0j; 0])]}
bildeep:{[s;v] $[1=#s; cyc[s@0;v]; bd2[s;v]]}
bd2:{[s;v]if[1; h:s@0; tail:1_s; w:*/tail; sub:kv(h#0); i:0; while[i<h; sub[i]:bildeep[tail;v@(i*w)+!w]; i+:1]; :(sub)]}
rs:{[sh;x] rsa[normsh sh;x]}
rsa:{[s;x] $[(prodv s)=0; s#(0#fillof x); rsn[s;x;prodv s]]}
rsn:{[s;x;n] rsv[s;x;n;fl x]}
rsv:{[s;x;n;v] rsw[s;x;n;$[((#v)=0); ,fillof x; $[((#v)=n); v; cyc[n;v]]]]}
rsw:{[s;x;n;w] $[(#s)=0; w@0; $[(#s)=1; w; $[((4:x)<0)|((4:x)>0); s#w; bildeep[s;w]]]]}

/ ---- atom operations ----
gcond:{[c]if[1; t:4:c; :($[(t>0); $[(c=1);1; $[(c=0);0; '"DOMAIN ERROR"]]; $[((t<0)&((#c)=1)); gcond[c@0]; '"DOMAIN ERROR"]])]}
arr1:{[f;x] $[((4:x)=0)&((#^x)>1); arr1go[f;x;fl x]; nul]}
arr1go:{[f;x;xf] $[numty[4:xf]; (^x)#f[xf]; nul]}
arr2a:{[f;x;y] $[((4:x)=0)&((4:y)=0)&((#^x)>1)&((^x)~^y); arr2a1[f;x;y;fl x]; nul]}
arr2a1:{[f;x;y;xf] $[numty[4:xf]; arr2a2[f;x;y;xf;fl y]; nul]}
arr2a2:{[f;x;y;xf;yf] $[numty[4:yf]; (^x)#f[xf;yf]; nul]}
arr2b:{[f;x;y] $[((4:x)=0)&((4:y)>0)&(numty[4:y])&((#^x)>1); arr2b1[f;x;y;fl x]; nul]}
arr2b1:{[f;x;y;xf] $[numty[4:xf]; (^x)#f[xf;y]; nul]}
arr2c:{[f;x;y] $[((4:x)>0)&(numty[4:x])&((4:y)=0)&((#^y)>1); arr2c1[f;x;y;fl y]; nul]}
arr2c1:{[f;x;y;yf] $[numty[4:yf]; (^y)#f[x;yf]; nul]}
arr2:{[f;x;y] $[((4:x)=0); $[((4:y)=0); arr2a[f;x;y]; arr2b[f;x;y]]; arr2c[f;x;y]]}
apfloor:{[x] $[((4:x)=2)|((4:x)=9); (_x)*1j; $[((4:x)=(-2))|((4:x)=(-9)); (_x)*1j; $[(4:x)=0; apfloora[arr1[apfloor;x];x]; x]]]}
apfloora:{[r;x] $[nul~r; mo[apfloor;x]; r]}
apceil:{[x] -apfloor[-x]}
sgn:{[x] $[x>0;1; $[x<0;-1;0]]}
fact:{[x] $[x<2;1j; $[x>20; '"DOMAIN ERROR"; x*fact[x-1]]]}
resat:{[x;y] y-x*(_ (y%x))}
lcmv:{[x;y] $[(4:x)>0; $[(4:y)>0; lcm[x;y]; lcmv1[x;y]]; lcmv1[x;y]]}
lcmv1:{[x;y] $[fast2[x;y]; lcm[x;y]; ew[{lcm[x;y]};x;y]]}
gcdv:{[x;y] $[(4:x)>0; $[(4:y)>0; gcd[x;y]; gcdv1[x;y]]; gcdv1[x;y]]}
gcdv1:{[x;y] $[fast2[x;y]; gcd[x;y]; ew[{gcd[x;y]};x;y]]}
chovold:{[x;y] $[y<x;0; (fact y)%(fact x)*fact[y-x]]}
chov:{[x;y] $[(4:x)>0; $[(4:y)>0; chovss[x;y]; chov1[x;y]]; chov1[x;y]]}
chovss:{[x;y] $[y<x;0; (fact y)%(fact x)*fact[y-x]]}
chov1:{[x;y] $[fast2[x;y]; $[&/[~((x<0)|(y<0)|(y>20))]; y choose x; ew[chovold;x;y]]; ew[chovold;x;y]]}


/ ---- array shape / transpose / axis helpers ----
axn:{[x] $[((#^x)=0); 1; (^x)@0]}
axck:{[ax;x] $[~isat ax; '"AXIS ERROR"; $[~(ax=_ ax); '"AXIS ERROR"; $[(((ax-sIO)<0)|(~((ax-sIO)<rnk x))); '"AXIS ERROR"; (ax-sIO)]]]}
prodv:{[v] $[((#v)=0); 1; */v]}
trperm:{[x;p]if[1; r:#^x; pv:$[isat p; ,p; p]; os:^x; ns:os@pv; n:prodv ns; xf:fl x; out:kv(n#0); o:0; while[o<n; q:o; oc:kv(r#0); k:r-1; while[~(k<0); oc[k]:q!ns@k; q:q div ns@k; k-:1]; sc:kv(r#0); k:0; while[k<r; sc[pv@k]:oc@k; k+:1]; si:0; j:0; while[j<r; $[(j=(r-1)); stride:1; stride:prodv os@(j+1+!((r-1)-j))]; si+:(sc@j)*stride; j+:1]; out[o]:xf@si; o+:1]; :(rs[ns;out])]}
invperm:{[p]if[1; r:#p; q:kv(r#0); k:0; while[k<r; q[p@k]:k; k+:1]; :(q)]}
axperm:{[r;ai]if[1; idx:!r; :((idx@&(~(idx=ai))),ai)]}

/ ---- take / drop on rank-N arrays ----
take2m:{[a;x]if[1;
  av:$[isat a; ,a; a];
  if[~isivec av; '"DOMAIN ERROR"];
  av:av+0j;
  r:rnk x;
  if[r=0;
    if[((#av)=1); :take1[av@0;x]];
    x:rs[((#av)#1);x]; r:#av];
  if[isat a; if[r>1; sh0:^x; sh0:sh0+0j; av:(,av@0),(sh0@(1+!((r-1))))]];
  if[~((#av)=r); '"LENGTH ERROR"];
  if[r=1; :take1[av@0;x]];
  sh:^x; target:abs av; ntot:prodv target; xf:fl x;
  if[ntot=0; :rs[target;0#xf]];
  xst:kv(r#0j); ost:kv(r#0j); acc:1; acco:1; k:r-1;
  while[~(k<0);
    xst[k]:acc; ost[k]:acco;
    acc:acc*(sh@k); acco:acco*(target@k);
    k-:1];
  idx:!ntot; src:ntot#0j; ok:ntot#1; k:0;
  while[k<r;
    ck:((idx div ost@k)!target@k); nk:av@k; mk:sh@k;
    if[~(nk<0); vld:ck<mk; sk:ck];
    if[nk<0;
      mm:-nk; cc:$[mm<mk;mm;mk]; off:mm-cc;
      vld:(~(ck<off))&(ck<(off+cc));
      sk:(mk-cc)+(ck-off)];
    ok:ok&vld;
    src:src+(@[sk;&~vld;:;0])*xst@k;
    k+:1];
  vals:xf@src;
  if[~(&/ok); vals:@[vals;&~ok;:;fillof x]];
  :(rs[target;vals])]}
drop2m:{[a;x]if[1;
  av:$[isat a; ,a; a];
  if[~isivec av; '"DOMAIN ERROR"];
  av:av+0j;
  r:rnk x;
  if[r=0;
    if[((#av)=1); :drop1[av@0;x]];
    x:rs[((#av)#1);x]; r:#av];
  if[isat a; if[r>1; av:(,av@0),((r-1)#0j)]];
  if[~((#av)=r); '"LENGTH ERROR"];
  if[r=1; :drop1[av@0;x]];
  sh:^x; start:kv(r#0j); cnt:kv(r#0j); k:0;
  while[k<r;
    nk:av@k; mk:sh@k;
    if[~(nk<0); c:$[nk<mk;nk;mk]; start[k]:c; cnt[k]:mk-c];
    if[nk<0; d:$[(-nk)<mk;(-nk);mk]; start[k]:0; cnt[k]:mk-d];
    k+:1];
  ntot:prodv cnt; xf:fl x;
  if[ntot=0; :rs[cnt;0#xf]];
  xst:kv(r#0j); ost:kv(r#0j); acc:1; acco:1; k:r-1;
  while[~(k<0);
    xst[k]:acc; ost[k]:acco;
    acc:acc*(sh@k); acco:acco*(cnt@k);
    k-:1];
  idx:!ntot; src:ntot#0j; k:0;
  while[k<r;
    ck:((idx div ost@k)!cnt@k);
    src:src+((start@k)+ck)*xst@k;
    k+:1];
  :(rs[cnt;xf@src])]}

/ ---- reverse / rotate ----
rotlast2:{[a;x]if[1;
  if[(rnk x)=0; :x];
  if[isat a;
    if[isbvx x; :rot1[x;a]];
    if[((#^x)=1); :rot1[x;a]];
    :rotlast2[a]' x];
  r:rnk x;
  if[r<2; '"RANK ERROR"];
  if[~((rnk a)=(r-1)); '"RANK ERROR"];
  if[~((^a)~((^x)@(!(r-1)))); '"LENGTH ERROR"];
  out:0#fl x;
  i:0; n:#a;
  while[i<n;
    out:out,fl rotlast2[a@i; x@i];
    i+:1];
  :(rs[(^x);out])]}
revaxm:{[ax;x]if[1; r:rnk x; ai:axck[ax;x]; out:x; if[r=1; out:revlast[x]]; if[r=2; out:$[(ai=0); revfirst[x]; revlast[x]]]; if[r>2; if[ai=(r-1); out:revlast[x]]; if[~(ai=(r-1)); p:axperm[r;ai]; y:trperm[x;p]; out:trperm[revlast[y];invperm[p]]]]; :(out)]}
rotaxd:{[ax;a;x]if[1; r:rnk x; ai:axck[ax;x]; out:nul; if[r=1; out:rotlast2[a;x]]; if[r=2; out:$[(ai=0); rotfirst2[a;x]; rotlast2[a;x]]]; if[r>2; if[ai=(r-1); out:rotlast2[a;x]]; if[~(ai=(r-1)); p:axperm[r;ai]; y:trperm[x;p]; out:trperm[rotlast2[a;y];invperm[p]]]]; :(out)]}
trans:{[x]if[1; r:rnk x; out:x; if[r=2; out:+x]; if[r>2; out:trperm[x;(r-1)-!r]]; :(out)]}
trans2:{[a;x]if[1; pv:$[isat a; ,a; a]; p:pv-sIO; r:rnk x; if[~((#p)=r); '"LENGTH ERROR"]; ok:1; i:0; while[(i<r)&ok; pi:p@i; if[(pi<0)|(~(pi<r))|(~(pi=_ pi)); ok:0]; i+:1]; if[ok=0; '"AXIS ERROR"]; if[(p~!r); :x]; if[((r=2)&(p~1 0)); :+x]; perm:1; i:0; while[(i<r)&perm; pi:p@i; j:i+1; while[(j<r)&perm; if[pi=(p@j); perm:0]; j+:1]; i+:1]; if[perm; :trperm[x;p]]; :(transdiag[p;x])]}
transdiag:{[p;x]if[1; p:0$$p; r:#p; k:1+|/p; sh:^x; seen:k#0; i:0; while[i<r; v:p@i; if[(v<0)|(~(v<r)); '"AXIS ERROR"]; seen[v]:1; i+:1]; if[~(&/seen); '"AXIS ERROR"]; outsh:k#0j; j:0; while[j<k; m:0; fst:1; i:0; while[i<r; if[(p@i)=j; if[fst; m:sh@i; fst:0]; if[~fst; if[(sh@i)<m; m:sh@i]]]; i+:1]; outsh[j]:0j+m; j+:1]; nout:prodv outsh; xf:fl x; if[nout=0; :rs[outsh;0#xf]]; st:r#0j; acc:1; i:r-1; while[~(i<0); st[i]:acc; acc:acc*sh@i; i-:1]; out:kv(nout#0); o:0; while[o<nout; q:o; oc:k#0j; j:k-1; while[~(j<0); tk:outsh@j; ck:q!tk; q:q div tk; oc[j]:ck; j-:1]; src:0; i:0; while[i<r; src:src+((oc[p@i])*st@i); i+:1]; out[o]:xf@src; o+:1]; :(rs[outsh;out])]}


circ1:{[x] x*3.141592653589793}
circm4:{[x]if[1; if[(abs x)<1; '"DOMAIN ERROR"]; :(sqrt[(x*x)-1])]}
circat:{[c;x]if[1; if[c=0; :sqrt[1-x*x]]; if[c=1; :sin[x]]; if[c=2; :cos[x]]; if[c=3; :tan[x]]; if[c=4; :sqrt[1+x*x]]; if[c=5; :sinh[x]]; if[c=6; :cosh[x]]; if[c=7; :tanh[x]]; if[c=(-1); :asin[x]]; if[c=(-2); :acos[x]]; if[c=(-3); :atan[x]]; if[c=(-4); :circm4 x]; if[c=(-5); :asinh[x]]; if[c=(-6); :acosh[x]]; if[c=(-7); :atanh[x]]; if[(c=9)|(c=(-9)); :x]; if[c=10; :abs x]; if[c=11; :0*x]; if[c=12; :(x<0)*3.141592653589793]; if[c=(-10); :x]; if[(c=8)|(c=(-8))|(c=(-11))|(c=(-12)); '"COMPLEX"]; :('"DOMAIN ERROR")]}
pick2:{[a;x]if[1; pv:$[isat a; ,a; a]; v:x; k:0; n:#pv; while[k<n; idx:pv@k; j:idx-sIO; if[isat v; '"INDEX ERROR"]; cnt:axn v; if[(j<0)|(~(j<cnt)); '"INDEX ERROR"]; v:v@j; k+:1]; :(v)]}

/ ---- primitive pairs ----
fasn:{[x] x}
/ GNU APL monadic ⊣ (Hide) discards the argument and returns scalar 0.
hide1:{[x] 0j}
sgnv:{[x]if[1; r:arr1[sgnv;x]; if[~nul~r; :r]; if[~(numty[4:x]); :mo[sgn;x]]; :((x>0)-(x<0))]}
numty:{[t] ((t=1)|(t=2)|(t=8)|(t=9))|((t=(-1))|(t=(-2))|(t=(-8))|(t=(-9)))}
factv:{[x] mo[fact;x]}
resv:{[x;y]if[1; if[~(fast2[x;y]); :ew[resat;x;y]]; :(y-x*_ (y%x))]}
fast2:{[x;y] (numty[4:x])&(numty[4:y])&$[((4:x)>0)|((4:y)>0); 1; (#x)=#y]}
safe2:{[x;y] ((|/x)<4000000000000000000j)&((&/x)>(-4000000000000000000j))&((|/y)<4000000000000000000j)&((&/y)>(-4000000000000000000j))}
safem:{[x;y] ((|/x)<3037000499j)&((&/x)>(-3037000499j))&((|/y)<3037000499j)&((&/y)>(-3037000499j))}
mx:{[x;y] $[((4:x)>0)&((4:y)>0); x|y; $[((4:x)=0)|((4:y)=0); mxa[arr2[mx;x;y];x;y]; $[fast2[x;y]; x|y; ew[{x|y};x;y]]]]}
mxa:{[r;x;y] $[nul~r; mx1[x;y]; r]}
mx1:{[x;y] $[fast2[x;y]; x|y; ew[{x|y};x;y]]}
mn:{[x;y] $[((4:x)>0)&((4:y)>0); x&y; $[((4:x)=0)|((4:y)=0); mna[arr2[mn;x;y];x;y]; $[fast2[x;y]; x&y; ew[{x&y};x;y]]]]}
mna:{[r;x;y] $[nul~r; mn1[x;y]; r]}
mn1:{[x;y] $[fast2[x;y]; x&y; ew[{x&y};x;y]]}
isint:{[t] (t=1)|(t=8)}
isivec:{[x] ((4:x)=1)|((4:x)=8)|((4:x)=(-1))|((4:x)=(-8))}
jmax:9223372036854775807j
jmin:-9223372036854775807j-1j
jmin1:jmin+1j
sneg:{[x] $[(4:x)=8; $[x=jmin; '"DOMAIN ERROR"; -x]; $[(4:x)=1; $[x=jmin; '"DOMAIN ERROR"; -(x+0j)]; -x]]}
sabs:{[x] $[(4:x)=8; $[x=jmin; '"DOMAIN ERROR"; abs x]; $[(4:x)=1; abs x+0j; abs x]]}
sadd:{[x;y]if[1; tx:4:x; ty:4:y; if[~((isint tx)&(isint ty)); :x+y]; if[~(tx=8); x:x+0j]; if[~(ty=8); y:y+0j]; if[y>0; if[x>(jmax-y); '"DOMAIN ERROR"]]; if[y<0; if[x<(jmin-y); '"DOMAIN ERROR"]]; :(x+y)]}
ssub:{[x;y]if[1; tx:4:x; ty:4:y; if[~((isint tx)&(isint ty)); :x-y]; if[~(tx=8); x:x+0j]; if[~(ty=8); y:y+0j]; if[y<0; if[x>(jmax+y); '"DOMAIN ERROR"]]; if[y>0; if[x<(jmin+y); '"DOMAIN ERROR"]]; :(x-y)]}
smul:{[x;y]if[1; tx:4:x; ty:4:y; if[~((isint tx)&(isint ty)); :x*y]; if[~(tx=8); x:x+0j]; if[~(ty=8); y:y+0j]; if[(x=0)|(y=0); :0j]; if[(x=1); :y]; if[(y=1); :x]; if[(x=jmin)|(y=jmin); '"DOMAIN ERROR"]; if[(x=(-1)); :0j-y]; if[(y=(-1)); :0j-x]; ax:abs x; ay:abs y; if[ax>(jmax div ay); '"DOMAIN ERROR"]; :(x*y)]}
addss:{[x;y] $[((4:x)=8)&((4:y)=8); $[((x<4000000000000000000j)&(x>(-4000000000000000000j)))&((y<4000000000000000000j)&(y>(-4000000000000000000j))); x+y; ew[sadd;x;y]]; $[(((4:x)=1)|((4:x)=8))&(((4:y)=1)|((4:y)=8)); $[((x<4000000000000000000j)&(x>(-4000000000000000000j)))&((y<4000000000000000000j)&(y>(-4000000000000000000j))); x+y; ew[sadd;x;y]]; x+y]]}
add2:{[x;y] $[((4:x)>0)&((4:y)>0); addss[x;y]; $[((4:x)=0)|((4:y)=0); add2a[arr2[add2;x;y];x;y]; add2n[x;y]]]}
add2a:{[r;x;y] $[nul~r; add2n[x;y]; r]}
add2n:{[x;y] $[fast2[x;y]; $[safe2[x;y]; x+y; ew[sadd;x;y]]; ew[sadd;x;y]]}
subss:{[x;y] $[((4:x)=8)&((4:y)=8); $[((x<4000000000000000000j)&(x>(-4000000000000000000j)))&((y<4000000000000000000j)&(y>(-4000000000000000000j))); x-y; ew[ssub;x;y]]; $[(((4:x)=1)|((4:x)=8))&(((4:y)=1)|((4:y)=8)); $[((x<4000000000000000000j)&(x>(-4000000000000000000j)))&((y<4000000000000000000j)&(y>(-4000000000000000000j))); x-y; ew[ssub;x;y]]; x-y]]}
sub2:{[x;y] $[((4:x)>0)&((4:y)>0); subss[x;y]; $[((4:x)=0)|((4:y)=0); sub2a[arr2[sub2;x;y];x;y]; sub2n[x;y]]]}
sub2a:{[r;x;y] $[nul~r; sub2n[x;y]; r]}
sub2n:{[x;y] $[fast2[x;y]; $[safe2[x;y]; x-y; ew[ssub;x;y]]; ew[ssub;x;y]]}
mulss:{[x;y] $[(((4:x)=1)|((4:x)=8))&(((4:y)=1)|((4:y)=8)); $[((x<3037000499j)&(x>(-3037000499j)))&((y<3037000499j)&(y>(-3037000499j))); x*y; ew[smul;x;y]]; x*y]}
mul2:{[x;y] $[((4:x)>0)&((4:y)>0); mulss[x;y]; $[((4:x)=0)|((4:y)=0); mul2a[arr2[mul2;x;y];x;y]; mul2n[x;y]]]}
mul2a:{[r;x;y] $[nul~r; mul2n[x;y]; r]}
mul2n:{[x;y] $[fast2[x;y]; $[safem[x;y]; x*y; ew[smul;x;y]]; ew[smul;x;y]]}
divatom:{[x;y]if[1; if[~((numty[4:x])&(numty[4:y])); '"DOMAIN ERROR"]; if[y=0; :$[x=0;1j; '"DOMAIN ERROR"]]; :(x%y)]}
divs:{[x;y] divatom[x;y]}
div1s:{[x] $[~numty[4:x]; '"DOMAIN ERROR"; $[x=0; '"DOMAIN ERROR"; %x]]}
div1v:{[x] $[~numty[4:x]; '"DOMAIN ERROR"; $[((#x)>0)&(|/x=0); '"DOMAIN ERROR"; %x]]}
div1:{[x] $[(4:x)>0; div1s x; $[(4:x)<0; div1v x; mo[div1;x]]]}
divs0:{[x]if[1; if[isat x; :$[x=0;1j; '"DOMAIN ERROR"]]; if[&/[x=0]; :(#x)#1j]; :('"DOMAIN ERROR")]}
divv3:{[x;y;zy;yd] @[(x%yd);&zy;:;1j]}
divv2:{[x;y;zy] divv3[x;y;zy;@[y;&zy;:;1]]}
divv1:{[x;y;zy] $[~(|/zy); x%y; $[(4:x)>0; $[x=0; divv2[x;y;zy]; '"DOMAIN ERROR"]; $[|/(zy&~(x=0)); '"DOMAIN ERROR"; divv2[x;y;zy]]]]}
divv:{[x;y] divv1[x;y;y=0]}
div2a:{[r;x;y] $[nul~r; div2n[x;y]; r]}
div2f:{[x;y] $[(4:y)>0; $[y=0; divs0 x; x%y]; divv[x;y]]}
div2n:{[x;y] $[fast2[x;y]; div2f[x;y]; ew[divs;x;y]]}
div2:{[x;y] $[((4:x)>0)&((4:y)>0); divatom[x;y]; $[((4:x)=0)|((4:y)=0); div2a[arr2[div2;x;y];x;y]; div2n[x;y]]]}
selprobe:{[x]if[1; if[~simplety[4:fl x]; '"NYI"]; n:*/^x; if[n=0; :rs[^x;0#0j]]; :(rs[^x;0j+1+!_ n])]}
selupd:{[x;p;r]if[1; pv:fl p; if[(#pv)=0; :x]; m:pv>0; idx:(pv@&m)-1; if[isat r; rv:(#idx)#r]; if[~isat r; if[~((^r)~^p); '"LENGTH ERROR"]; rr:fl r; rv:rr@&m]; if[(#idx)=0; :x]; xf:fl x; nf:@[xf;idx;:;rv]; :($[((#^x)=0); nf; rs[^x;nf]])]}
le:{[x;y] $[((4:x)>0)&((4:y)>0); (x<y)|(x=y); $[((4:x)=0)|((4:y)=0); lea[arr2[le;x;y];x;y]; $[fast2[x;y]; (x<y)|(x=y); ew[{(x<y)|(x=y)};x;y]]]]}
lea:{[r;x;y] $[nul~r; le1[x;y]; r]}
le1:{[x;y] $[fast2[x;y]; (x<y)|(x=y); ew[{(x<y)|(x=y)};x;y]]}
ge:{[x;y] $[((4:x)>0)&((4:y)>0); (x>y)|(x=y); $[((4:x)=0)|((4:y)=0); gea[arr2[ge;x;y];x;y]; $[fast2[x;y]; (x>y)|(x=y); ew[{(x>y)|(x=y)};x;y]]]]}
gea:{[r;x;y] $[nul~r; ge1[x;y]; r]}
ge1:{[x;y] $[fast2[x;y]; (x>y)|(x=y); ew[{(x>y)|(x=y)};x;y]]}
neq:{[x;y] $[((4:x)>0)&((4:y)>0); (x>y)|(x<y); $[((4:x)=0)|((4:y)=0); neqa[arr2[neq;x;y];x;y]; $[fast2[x;y]; (x>y)|(x<y); ew[{(x>y)|(x<y)};x;y]]]]}
neqa:{[r;x;y] $[nul~r; neq1[x;y]; r]}
neq1:{[x;y] $[fast2[x;y]; (x>y)|(x<y); ew[{(x>y)|(x<y)};x;y]]}
lt2:{[x;y] $[((4:x)>0)&((4:y)>0); x<y; $[((4:x)=0)|((4:y)=0); lt2a[arr2[lt2;x;y];x;y]; $[fast2[x;y]; x<y; ew[{x<y};x;y]]]]}
lt2a:{[r;x;y] $[nul~r; lt2n[x;y]; r]}
lt2n:{[x;y] $[fast2[x;y]; x<y; ew[{x<y};x;y]]}
gt2:{[x;y] $[((4:x)>0)&((4:y)>0); x>y; $[((4:x)=0)|((4:y)=0); gt2a[arr2[gt2;x;y];x;y]; $[fast2[x;y]; x>y; ew[{x>y};x;y]]]]}
gt2a:{[r;x;y] $[nul~r; gt2n[x;y]; r]}
gt2n:{[x;y] $[fast2[x;y]; x>y; ew[{x>y};x;y]]}
eq2:{[x;y] $[((4:x)>0)&((4:y)>0); x=y; $[((4:x)=0)|((4:y)=0); eq2a[arr2[eq2;x;y];x;y]; $[fast2[x;y]; x=y; ew[{x=y};x;y]]]]}
eq2a:{[r;x;y] $[nul~r; eq2n[x;y]; r]}
eq2n:{[x;y] $[fast2[x;y]; x=y; ew[{x=y};x;y]]}
nand2:{[x;y] $[((4:x)>0)&((4:y)>0); 1-(x&y); $[((4:x)=0)|((4:y)=0); nand2a[arr2[nand2;x;y];x;y]; $[fast2[x;y]; 1-(x&y); ew[{1-(x&y)};x;y]]]]}
nand2a:{[r;x;y] $[nul~r; nand2n[x;y]; r]}
nand2n:{[x;y] $[fast2[x;y]; 1-(x&y); ew[{1-(x&y)};x;y]]}
nor2:{[x;y] $[((4:x)>0)&((4:y)>0); 1-(x|y); $[((4:x)=0)|((4:y)=0); nor2a[arr2[nor2;x;y];x;y]; $[fast2[x;y]; 1-(x|y); ew[{1-(x|y)};x;y]]]]}
nor2a:{[r;x;y] $[nul~r; nor2n[x;y]; r]}
nor2n:{[x;y] $[fast2[x;y]; 1-(x|y); ew[{1-(x|y)};x;y]]}
allb:{[v] $[((4:v)>0); v; &/v]}
pow2a:{[r;x;y] $[nul~r; pown[x;y]; r]}
pown:{[x;y] $[fast2[x;y]; powr[x;y;x^y]; ew[{x^y};x;y]]}
powr:{[x;y;r] $[((isint[abs 4:x])&(isint[abs 4:y]))&((allb[~(y<0)])&(allb[(r=_ r)&(r<9.0e18)&(r>(-9.0e18))])); 0j+_r; r]}
pow2:{[x;y] $[((4:x)>0)&((4:y)>0); powr[x;y;x^y]; $[((4:x)=0)|((4:y)=0); pow2a[arr2[pow2;x;y];x;y]; pown[x;y]]]}


/ match / tally
depth:{[x]if[1; if[isat x; :0]; if[simplety[abs 4:x]; :1]; :(1+(|/depth' x))]}
tally:{[x] $[isat x; 1; (^x)@0]}
atomeq:{[x;y] $[(numty[4:x])&(numty[4:y]); x=y; x~y]}
matcheq:{[x;y] $[((4:x)>0)|((4:y)>0); $[((4:x)>0)&((4:y)>0); atomeq[x;y]; 0]; $[~((^x)~^y); 0; $[((#^x)=0); atomeq[x;y]; $[((4:x)=(-3))&((4:y)=(-3)); x~y; $[((4:x)<0)&((4:y)<0)&(numty[4:x])&(numty[4:y]); $[~((#x)=#y); 0; &/eq2[x;y]]; matchalleq[x;y]]]]]]}
matchalleq:{[x;y]if[1; n:#x; r:1; i:0; while[(i<n)&r; if[~(matcheq[x@i;y@i]); r:0]; i+:1]; :(r)]}
nonmatch2:{[x;y] 1-matcheq[x;y]}

/ rho
shp0:{[x] ^x}
rho2:{[a;x] rs[a;x]}

/ iota / index of
iotash:{[sh]if[1; j:0; bad:0; while[j<#sh; v:sh@j; if[(v<0)|(~(v=_ v)); bad:1]; j+:1]; if[bad=1; '"DOMAIN ERROR"]; n:#sh; tot:prodv sh; shn:sh,0j+n; if[tot=0; :rs[shn;0#0j]]; st:kv(n#0); acc:1; k:n-1; while[~(k<0); st[k]:acc; acc:acc*sh@k; k-:1]; out:kv((tot*n)#0j); i:0; while[i<tot; q:i; k:n-1; while[~(k<0); ck:q!sh@k; q:q div sh@k; out[(i*n)+k]:sIO+ck; k-:1]; i+:1]; :(rs[shn;out])]}
iota1:{[x] $[isat x; $[(x<0); '"DOMAIN ERROR"; $[(x=_ x); $[(4:x)=8; !x; 0j+!_ x]; '"DOMAIN ERROR"]]; $[((4:x)<0)&numty[4:x]; $[((#x)=0); 0#0j; $[((#x)=1); iota1[x@0]; iotash x]]; nyi x]]}
unboxshape:{[a]if[1;
  sh:^a; n:#sh;
  while[(n>1)&((sh@0)=1); sh:1_sh; n-:1];
  if[n=(#^a); :a];
  :(rs[sh;fl a])]}
iota2:{[x;y]if[1;
  if[((4:x)~0)|((4:y)~0);
    nx:#x; ny:#y; out:kv(ny#0); i:0;
    while[i<ny;
      yi:unboxshape[y@i];
      hit:nx; j:0;
      while[(j<nx)&(hit=nx);
        if[matcheq[unboxshape[x@j];yi]; hit:j];
        j+:1];
      out[i]:hit;
      i+:1];
    :prv out];
  p:numpair[x;y]; :((((p@0)?/)(p@1)))]}

/ comma / catenate
ravel:{[x] fl x}
fltty:{[t] (t=2)|(t=9)|(t=(-2))|(t=(-9))}
numi:{[x] $[((4:x)=8)|((4:x)=(-8)); x; x*1j]}
numf:{[x] $[((4:x)=2)|((4:x)=(-2)); x; x*1.0]}
numpair:{[x;y] $[(numty[4:x])&(numty[4:y]); $[((fltty[4:x])|(fltty[4:y])); ((numf x);(numf y)); ((numi x);(numi y))]; (x;y)]}
cat2:{[x;y] $[(numty[4:x])&(numty[4:y]); $[((fltty[4:x])|(fltty[4:y])); ((numf x),(numf y)); ((numi x),(numi y))]; (x,y)]}

/ reverse / rotate (last axis) and first-axis variants
revlast:{[x]if[1; if[isbvx x; :|x]; :($[(rnk x)=0; x; $[(rnk x)=1; |x; (revlast') x]])]}
revfirst:{[x] |x}
rot1:{[x;a]if[1; n:#x; if[n=0; :x]; k:a-(n*_ (a%n)); :(x@((k+!n)!n))]}

/ take / drop (rank 1)
take1:{[a;x]if[1; n:a; f:fillof x; m:#x; :($[(~(n<0)); tkp[x;n;m;f]; tkm[x;-n;m;f]])]}
tkp:{[x;n;m;f] $[(n<m); (n#x); (n=m); x; x,((n-m)#f)]}
tkm:{[x;n;m;f] $[(n<m); (m-n)_x; (n=m); x; ((n-m)#f),x]}
drop1:{[a;x]if[1; n:#x; :($[~(a<0); $[a>n; 0#0j; a_x]; $[(-a)>n; 0#0j; (n+a)#x]])]}
first1:{[x]if[1; if[isat x; :x]; if[(tally x)=0; :fillof x]; :x@0]}
/ transpose

/ grade
grade2:{[desc;a;x]if[1;
  av:$[isat a; ,a; a];
  t:4:av;
  if[~((t=(-3))|(t=(-4))); '"DOMAIN ERROR"];
  xf:fl x;
  if[~(((4:xf)=(-3))|((4:xf)=(-4))); '"DOMAIN ERROR"];
  n:#xf;
  if[n=0; :0#0j];
  m:kv(n#0);
  i:0;
  while[i<n; m[i]:iota2[av;xf@i]; i+:1];
  m:prv m;
  r:rnk x;
  if[r>1; m:rs[(^x);m]];
  :($[desc=0; <m; >m])]}
gup1:{[x] <x}
gdn1:{[x] >x}
gradeup2:{[a;x] grade2[0;a;x]}
gradedown2:{[a;x] grade2[1;a;x]}

/ enclose / disclose / pick
box:{[x] $[((4:x)=3); ,,x; ,x]}
pbuild:{[sh;cells]if[1; if[0=#sh; :cells]; n:sh@0; rest:1_sh; m:prodv rest; out:kv(n#0); i:0; while[i<n; out[i]:$[0=#rest; cells@i; pbuild[rest; cells@((i*m)+!m)]]; i+:1]; :(out)]}
part2:{[a;x]if[1; r:rnk x; if[r=0; '"DOMAIN ERROR"]; ta:4:a; if[(rnk a)>1; '"RANK ERROR"]; if[~numty[ta]; '"DOMAIN ERROR"]; av:$[(ta>0); ,a; a]; m:#av; j:0; bad:0; while[j<m; vj:av@j; if[vj<0; bad:1]; if[~(vj=_ vj); bad:1]; j+:1]; if[bad=1; '"DOMAIN ERROR"]; sh:^x; n:sh@(r-1); if[m=1; av:n#(av@0); m:n]; if[~(m=n); '"LENGTH ERROR"]; sts:kv 0#0; lns:kv 0#0; prev:0; st:0; inpart:0; i:0; while[i<n; v:av@i; if[v>prev; if[inpart=1; sts:sts,,st; lns:lns,,(i-st)]; st:i; inpart:1]; if[(inpart=1)&(v=0); sts:sts,,st; lns:lns,,(i-st); inpart:0]; prev:v; i+:1]; if[inpart=1; sts:sts,,st; lns:lns,,(n-st)]; np:#sts; if[r=1; out:kv 0#0; j:0; while[j<np; out:out,,x@((sts@j)+!((lns@j))); j+:1]; :out]; lsh:sh@(!(r-1)); nlead:prodv lsh; if[nlead=0; :0#0j]; xf:fl x; rows:kv(nlead#0); li:0; while[li<nlead; row:kv(np#0); j:0; while[j<np; row[j]:xf@((li*n)+(sts@j)+!((lns@j))); j+:1]; rows[li]:row; li+:1]; :(pbuild[lsh;rows])]}
mchild:{[v;i;n]if[1; if[(tally[v])=1; :first1[v]]; if[(tally[v])=n; :v@i]; :('"LENGTH ERROR")]}

/ unique / set ops
simplety:{[t] (t=1)|(t=2)|(t=3)|(t=4)|(t=8)|(t=9)|(t=(-1))|(t=(-2))|(t=(-3))|(t=(-4))|(t=(-8))|(t=(-9))}
kindsame:{[x;y] ((simplety[abs[4:x]])&((abs[4:x])=(abs[4:y])))}
hasit:{[it;y]if[1; yy:$[isat y; ,y; y]; n:#yy; r:0; i:0; while[i<n; if[matcheq[it;yy@i]; r:1; i:n]; i+:1]; :(r)]}
nubmask:{[x]if[1; if[isat x; :1]; if[simplety[abs 4:x]; if[(#x)=0; :0#0]; g:=x; m:((#x)#0); m:@[m;(g@'0);:;1]; :m]; n:#x; l:kv 0#0; i:0; while[i<n; hit:0; j:0; while[j<i; if[matcheq[x@j;x@i]; hit:1; j:i]; j+:1]; l:l,,$[hit;0;1]; i+:1]; :(prv l)]}
uniq:{[x]if[1; if[((4:x)>0); :x]; :?x]}
union2:{[x;y] uniq[x,y]}
inter2:{[x;y]if[1; if[(numty[abs 4:x])&(numty[abs 4:y]); p:numpair[x;y]; x:p@0; y:p@1]; if[kindsame[x;y]; yv:$[((4:y)>0); ,y; y]; if[((4:x)>0); if[(x lin yv); :x]; :(,x)@!0]; xs:x; r:xs@&(xs lin yv); :r]; n:#x; l:kv 0#0; i:0; while[i<n; if[hasit[x@i;y]; l:l,,x@i]; i+:1]; :($[(isat x)|((4:x)<0); prv l; l])]}
without1:{[x]if[1; n:#x; :($[((n=0)&((#^x)>0)); x; eq2[x;0]])]}
without2:{[x;y]if[1; if[(numty[abs 4:x])&(numty[abs 4:y]); p:numpair[x;y]; x:p@0; y:p@1]; if[kindsame[x;y]; yv:$[((4:y)>0); ,y; y]; if[((4:x)>0); if[(x lin yv); :(,x)@!0]; :x]; if[((4:y)>0); :x dv y]; :x dvl y]; n:#x; l:kv 0#0; i:0; while[i<n; if[~hasit[x@i;y]; l:l,,x@i]; i+:1]; :($[(isat x)|((4:x)<0); prv l; l])]}

/ where / interval
where1:{[x] $[((4:x)=2)|((4:x)=(-2)); wheref x; $[(4:x)=9; '"DOMAIN ERROR"; $[(4:x)=(-9); '"DOMAIN ERROR"; &x]]]}
wheref:{[x] $[~(allb[(~(x<0))&(x=_ x)]); '"DOMAIN ERROR"; &(0j+_x)]}

/ membership / find
enlist1:{[x] fl x}
member2:{[x;y] $[(numty[abs 4:x])&(numty[abs 4:y]); member2u[numpair[x;y]]; member2k[x;y]]}
member2u:{[p] member2k[p@0;p@1]}
member2k:{[x;y] $[kindsame[x;y]; x lin $[((4:y)>0); ,y; y]; member2l[x;y]]}
member2l:{[x;y]if[1; xs:$[isat x; ,x; x]; n:#xs; r:kv(n#0); i:0;
  while[i<n; r[i]:hasit[xs@i;y]; i+:1];
  :($[isat x; r@0; prv r])]}
/ encode / decode
isnumarr:{[x] numty[4:fl x]}
decode2:{[a;x]if[1;
  if[~isnumarr a; '"DOMAIN ERROR"];
  if[~isnumarr x; '"DOMAIN ERROR"];
  sx:^a; sy:^x; rx:rnk a; ry:rnk x;
  af:fl a; yf:fl x;
  xsc:(rx=0); ysc:(ry=0);
  xlen:$[xsc; 0; sx@(rx-1)];
  ylen:$[ysc; 0; sy@0];
  n:0;
  if[xsc&ysc; n:1];
  if[xsc&(~ysc); n:ylen];
  if[(~xsc)&ysc; n:xlen];
  if[(~xsc)&(~ysc);
    if[xlen=ylen; n:xlen];
    if[(~(xlen=ylen))&(xlen=1); n:ylen];
    if[(~(xlen=ylen))&(ylen=1); n:xlen];
    if[(~(xlen=ylen))&(~(xlen=1))&(~(ylen=1)); '"LENGTH ERROR"]];
  px:0#0j; if[rx>1; px:sx@(!(rx-1))];
  qy:0#0j; if[ry>1; qy:sy@(1+!((ry-1)))];
  P:prodv px; Q:prodv qy;
  outsh:px,qy;
  ntot:P*Q;
  if[ntot=0; :0#0j];
  o:!ntot; p:o div Q; q:o!Q;
  if[n=0; v:ntot#0j];
  if[n>0; v:$[ysc; yf@(ntot#0); yf@q]];
  k:1;
  while[k<n;
    d:$[ysc; yf@(ntot#0); $[ylen=1; yf@q; yf@((k*Q)+q)]];
    rr:$[xsc; af@(ntot#0); $[xlen=1; af@p; af@((p*n)+k)]];
    v:(v*rr)+d;
    k+:1];
  :($[((#outsh)=0); v@0; rs[outsh;v]])]}
encode2:{[a;x]if[1;
  if[~isnumarr a; '"DOMAIN ERROR"];
  if[~isnumarr x; '"DOMAIN ERROR"];
  sx:^a; sy:^x; rx:rnk a;
  af:fl a; yf:fl x;
  n:$[(rx=0); 1; sx@0];
  tprod:1;
  if[rx>1; tprod:prodv sx@(1+!((rx-1)))];
  yc:prodv sy;
  outx:$[(rx=0); 0#0j; sx];
  outsh:outx,sy;
  ntot:prodv outsh;
  if[ntot=0; :0#0j];
  l:kv(ntot#0);
  yidx:!yc;
  t:0;
  while[t<tprod;
    q:yf;
    i:n-1;
    while[~(i<0);
      r:af@((i*tprod)+t);
      if[r=0; d:q; q:0*q];
      if[~(r=0);
        d:q-(r*_ (q%r));
        q:_ (q%r)];
      l[(((i*tprod)+t)*yc)+yidx]:d;
      i-:1];
    t+:1];
  :($[((#outsh)=0); l@0; rs[outsh;l]])]}

/ format / execute
fmt1:{[x] fmtval x}
logb2:{[x;y] (log y)%log x}
left2:{[x;y] x}
right2:{[x;y] y}
fmt2spec:{[a]if[1;
  if[isat a;
    if[~(isint[4:a]); '"DOMAIN ERROR"];
    if[(a<0)|(a>9); '"DOMAIN ERROR"];
    :(0;a)];
  if[~isivec a; '"DOMAIN ERROR"];
  if[~((#a)=2); '"DOMAIN ERROR"];
  w:a@0; p:a@1;
  if[(w<0)|(p<0)|(p>9); '"DOMAIN ERROR"];
  :((w;p))]}
fmthasstar:{[s]if[1; r:0; bs:ic s; i:0; while[i<#bs; if[(bs@i)=42; r:1; i:#bs]; i+:1]; :(r)]}
fmt2one:{[v;w;p]if[1;
  s:$[(w>0); ((w+(p*0.1))$v); ((p*0.1)$v)];
  if[fmthasstar s; '"DOMAIN ERROR"];
  s:ssr[s;"-";"¯"];
  :($[(w>0); s; " ",s])]}
fmt2join:{[strs;n]if[1; r:""; i:0; while[i<n; if[i>0; r:r," "]; r:r,strs@i; i+:1]; :(r)]}
fmt2:{[a;x]if[1;
  wp:fmt2spec[a]; w:wp@0; p:wp@1;
  xf:fl x;
  if[~numty[4:xf]; '"DOMAIN ERROR"];
  n:#xf;
  if[n=0; :""];
  strs:kv(n#0);
  i:0; while[i<n; strs[i]:fmt2one[xf@i;w;p]; i+:1];
  r:rnk x;
  if[r=0; :strs@0];
  if[r=1; :fmt2join[strs;n]];
  mw:0; i:0; while[i<n; if[(#(strs@i))>mw; mw:#(strs@i)]; i+:1];
  if[mw=0; mw:1];
  i:0; while[i<n; s:strs@i; if[(#s)<mw; strs[i]:((mw-#s)#" "),s]; i+:1];
  sh:^x; ld:sh@(r-1); outer:prodv sh@(!(r-1));
  out:""; i:0;
  while[i<outer;
    j:0; row:""; base:i*ld;
    while[j<ld; if[j>0; row:row," "]; row:row,strs@(base+j); j+:1];
    out:out,row; i+:1];
  rowlen:(ld*mw)+$[(ld>0); ld-1; 0];
  :(rs[(sh@(!(r-1))),rowlen;out])]}

/ domino, index, pick

/ power, log, circle, roll

/ left / right

/ display. ⎕← prints and returns the value. A root ⎕← statement sets
/ dsproot so the session does not print that value again.
disp:{[x]if[1; "" 0: (fmtval x),"\n"; :(x)]}
/ ⎕p: same text as ⎕←, then the value itself.
ppass:{[x]if[1; "" 0: (fmtval x),"\n"; :(x)]}
Qp:(ppass;monoerr)
circ2v:{[x;y]if[1; if[((4:x)>0)&simplety[abs 4:y]; :circat[x;y]]; :(ew[circat;x;y])]}
roll1:{[x]if[1;
  if[isat x;
    if[x=0; :(1?0)@0];
    if[(x<0)|(~(x=_ x)); '"DOMAIN ERROR"];
    :sIO+((1?0j+_ x)@0)];
  if[~isnumarr x; '"DOMAIN ERROR"];
  :(mo[roll1;x])]}
roll2:{[x;y] $[(isat x)&(isat y); sIO+(x?-y); nyi2[x;y]]}
find2:{[x;y]if[1; nx:#x; ny:#y; r:kv(ny#0); xv:$[((4:x)>0); ,x; x]; if[nx>0; i:0; while[~((i+nx)>ny); if[xv~y@(i+!nx); r[i]:1]; i+:1]]; :(prv r)]}
nltv:{[a;b]if[1; if[matcheq[a;b]; :0]; g:<(a;b); :(((g@0)=0))]}
ipred:{[xs;n;v]if[1; c:0; j:0; while[j<n; xj:xs@j; if[nltv[xj;v]|matcheq[xj;v]; c+:1]; j+:1]; :(c-1)]}
intnst:{[x;y]if[1;
  nx:#x; ys:kv 0#0;
  if[(isbxx y)|(isat y); ys:ys,,y];
  if[(#ys)=0; if[(isbvx y)|(isnst y); ny:#y; i:0; while[i<ny; ys:ys,,y@i; i+:1]]];
  if[(#ys)=0; ny:#y; i:0; while[i<ny; ys:ys,,y@i; i+:1]];
  ny:#ys; r:kv(ny#0); i:0;
  while[i<ny; r[i]:ipred[x;nx;ys@i]; i+:1];
  :(prv r)]}
interval2:{[x;y]if[1;
  if[((#^y)=1)&((#y)=0); :0#0j];
  if[(isnst x)|(isnst y)|(isbxx x)|(isbxx y)|(isbvx x)|(isbvx y); :intnst[x;y]];
  if[(numty[abs 4:x])&(numty[abs 4:y]); p:numpair[x;y]; x:p@0; y:p@1];
  if[kindsame[x;y]; if[((4:x)<0)&numty[4:x]; ok:1; if[((#x)>1); ok:&/((1_x)>(-1_x))]; if[ok; r:x binl y; :r+((x at r)=y)]]];
  nx:#x; ny:#y; r:kv(ny#0); i:0;
  while[i<ny; vi:$[isat y; y; y@i]; c:0; j:0;
    while[j<nx; xj:$[isat x; x; x@j]; if[~(vi<xj); c+:1]; j+:1];
    r[i]:c; i+:1];
  :(prv r)]}
invok:{[m] $[(det m)=0; '"DOMAIN ERROR"; inv m]}
pinv:{[x]if[1; ty:+x; a:ty mul x; ai:invok a; :(ai mul ty)]}
dom1:{[x]if[1;
  if[isat x; :%x];
  r:rnk x;
  if[r=1; :x%(+/x*x)];
  if[r=2;
    sh:^x; m:sh@0; n:sh@1;
    if[m=n; :invok x];
    if[m>n; :pinv x];
    '"DOMAIN ERROR"];
  :(nyi x)]}
dom2:{[x;y]if[1;
  if[isat x;
    if[isat y; :x%y];
    if[(rnk y)=1; if[(#y)=1; :x%y]];
    '"LENGTH ERROR"];
  rx:rnk x; ry:rnk y;
  if[ry=1;
    if[rx=1;
      if[~((#x)=#y); '"LENGTH ERROR"];
      : (+/x*y)%(+/y*y)];
    if[rx=2;
      sh:^x; if[~((sh@0)=#y); '"LENGTH ERROR"];
      k:sh@1; v:((+x) mul y)%(+/y*y);
      : rs[(1;k);v]];
    '"LENGTH ERROR"];
  if[ry=2;
    sh:^y; m:sh@0; n:sh@1;
    if[m<n; '"DOMAIN ERROR"];
    if[rx=1; if[~((#x)=m); '"LENGTH ERROR"]];
    if[rx=2; if[~(((^x)@0)=m); '"LENGTH ERROR"]];
    if[m=n; : (invok y) mul x];
    ty:+y; a:ty mul y; ai:invok a;
    : ai mul (ty mul x)];
  :('"DOMAIN ERROR")]}
execstr:{[s]if[1; ts:lex s; c:mctx[1;.()]; r:pe[ts;c]; :($[(#(r@1))=0; . (r@0); '"SYNTAX ERROR"])]}
/ A root ⍎ of a quiet statement (assignment, or monadic ⊣) returns the value
/ and does not display it. Parentheses around that ⍎ still display.
shyline:{[s]if[1; got:@[{lex x};s;:]; if[(got@0)=1; :0]; ts:got@1; c:mctx[1;.()]; if[assignstart[ts;c]; :1]; if[(#ts)>1; t0:ts@0; if[(t0@0)=`fn; if[(t0@1)=`left; if[~((ts@1)@0)=`op; :1]]]]; :(0)]}
execroot:{[s]if[1; v:execstr s; if[shyline s; dsproot::1]; :(v)]}
index2:{[a;x]if[1;
  if[((4:a)=0)&((tally a)=1)&(~isfn a);
    idx:first1[a];
    :ixfirst[x;idx]];
  :(pick2[a;x])]}
isbxx:{[x] ((4:x)=0)&((#x)=1)}
isbvx:{[x] $[((4:x)=0); isbvx1[^x;x]; 0]}
isbvx1:{[sh;x] $[((#sh)=1); 1; $[((#sh)>1); $[((sh@1)=1); $[((#x)>1); 1; $[((#sh)=2); $[((#x)>0); ((4:x@0)=0); 0]; 0]]; 0]; 0]]}
isnst:{[x]if[1; if[~((4:x)=0); :0]; if[((#^x)=1); :1];
  if[((#x)=0); :0];
  :isnst[x@0]]}
lam2:{[x;y]if[1;
  bx:isbxx x; by:isbxx y; vx:isbvx x; vy:isbvx y;
  if[((4:x)<0)&((#x)=0)&(by|vy); :y];
  if[((4:y)<0)&((#y)=0)&(bx|vx); :x];
  if[vx&vy; :x,y];
  if[bx&by; :(x;y)];
  if[bx&vy; :(,x),y];
  if[vx&by; :x,(,y)];
  sx1:$[(~bx)&(~vx)&((#x)=1)&((4:x)<0); 1; 0];
  sy1:$[(~by)&(~vy)&((#y)=1)&((4:y)<0); 1; 0];
  if[bx&sy1; :(x;y)];
  if[sx1&by; :(x;y)];
  if[sx1&vy; :(,x),y];
  if[vx&sy1; :x,(,y)];
  rx:rnk x; ry:rnk y;
  if[(rx<2)&(ry<2); :x,y];
  if[~((rx=ry)); '"RANK ERROR"];
  sx:^x; sy:^y;
  if[rx=2; if[~((sx@1)=(sy@1)); '"LENGTH ERROR"]];
  if[rx>2; if[~((1_sx)~1_sy); '"LENGTH ERROR"]];
  tail:1_sx;
  nsh:((sx@0)+(sy@0)),tail;
  :(rs[nsh;cat2[fl x;fl y]])]}
/ axis-capable rotate helper (primitive pairs live in std/registry.k)
rotfirst2:{[a;x]if[1;
  r:rnk x;
  if[r=0; :x];
  if[(isnst x)|(isbvx x); if[isat a; :rot1[x;a]]; nyi2[a;x]];
  if[r=1; if[isat a; :rot1[x;a]]; nyi2[a;x]];
  sh:^x; m:sh@0; tail:1_sh; tsz:prodv tail;
  if[tsz=0; :x];
  if[isat a; sft:tsz#a];
  if[~isat a;
    if[~((rnk a)=#tail); '"RANK ERROR"];
    if[~((^a)~tail); '"LENGTH ERROR"];
    sft:fl a];
  nf:#sft;
  shifts:kv(nf#0j);
  i:0;
  while[i<nf; shifts[i]:((sft@i)-(m*_((sft@i)%m))); i+:1];
  xf:fl x; out:0#xf;
  i:0;
  while[i<m;
    j:0;
    while[j<tsz;
      out:out,xf@(((((i+(shifts@j))!m)*tsz)+j));
      j+:1];
    i+:1];
  :(rs[sh;out])]}
