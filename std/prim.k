/ gkapl runtime: function values, array helpers, primitive pairs

/ ---- system variables ----
sIO:0
sCT:1e-14
sPP:10
sPW:120
sML:1
sRL:0
emp:0#0j
kevsrc:""
kevset:{[s] kevsrc::s}
gz:0
gvbump:{[v] gz::gz+1; v}

/ ---- function values: pair (monadic; dyadic) of gk verbs ----
isfn:{[v] $[((4:v)=0); $[((#v)=2)|((#v)=4); (((4:(v@0))=7)&((4:(v@1))=7)); 0]; 0]}
ap1:{[f;x] $[isfn f; (f@0)[x]; '"VALUE ERROR"]}
ap2:{[f;x;y] $[isfn f; (f@1)[x;y]; '"VALUE ERROR"]}
pstrand1:{[f;x] o:kv(2#0); o[0]:f; o[1]:x; o}
pstrandv:{[f;xs] n:#xs; o:kv((n+1)#0); o[0]:f; i:0; while[i<n; o[i+1]:xs@i; i+:1]; o}
papp1:{[f;x] $[isfn f; ap1[f;x]; pstrand1[f;x]]}
pappn:{[f;xs] $[isfn f; ap1[f;xs]; pstrandv[f;xs]]}
monoerr:{[x] '"VALENCE ERROR"}
bmap:ci !256
nopair:(monoerr;monoerr)
nyi:{[x] '"NYI"}
nyi2:{[x;y] '"NYI"}

/ ---- name mangling & source formatting ----
men:{[nm] bs:ic nm; o:"V"; i:0; n:#bs; while[i<n; b:bs@i; $[(b=113); o:o,"qq"; ((b>47)&b<58)|((b>64)&b<91)|((b>96)&b<123); o:o,ci b; o:o,"q",hb ,ci b]; i+:1]; o}
escs:{[s] bs:ic s; o:""; i:0; n:#bs; while[i<n; b:bs@i; $[b=34; o:o,"\\\""; b=92; o:o,"\\\\"; b=10; o:o,"\\n"; b=9; o:o,"\\t"; (b>31)&b<127; o:o,ci b; b>127; o:o,ci b; o:o,"\\",hb ,ci b]; i+:1]; "\"",o,"\""}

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
mksts:{[xs] n:#xs; l:kv(n#0); i:0; while[i<n; l[i]:xs@i; i+:1]; l}
normsh:{[sh] $[(4:sh)>0; ,sh; sh]}
cyc:{[n;v] $[n=0; 0#0j; n#v]}
fillof:{[x] t:4:x; $[(t=-3);" "; (t=-4);`; ((t=-2)|(t=2));0.0; ((t=-8)|(t=8));0j; 0]}
bildeep:{[s;v] $[1=#s; cyc[s@0;v]; bd2[s;v]]}
bd2:{[s;v] h:s@0; tail:1_s; w:*/tail; sub:kv(h#0); i:0; while[i<h; sub[i]:bildeep[tail;v@(i*w)+!w]; i+:1]; sub}
rs:{[sh;x] s:normsh sh; n:*/s; r:0#0j; if[n>0; v:fl x; if[(#v)=0; v:,fillof x]; w:$[((#v)=n); v; cyc[n;v]]; if[1=#s; r:w]; if[1<#s; if[((4:x)<0)|((4:x)>0); r:s#w]; if[((4:x)=0); r:bildeep[s;w]]]]; r}

/ ---- atom operations ----
gcond:{[c] t:4:c; $[(t>0); $[(c=1);1; $[(c=0);0; '"DOMAIN ERROR"]]; $[((t<0)&((#c)=1)); gcond[c@0]; '"DOMAIN ERROR"]]}
apfloor:{[x] t:4:x; $[((t=2)|(t=9)); (_x)*1j; $[((t=(-2))|(t=(-9))); (_x)*1j; $[(t=0); (mo[apfloor])' x; x]]]}
apceil:{[x] -apfloor[-x]}
sgn:{[x] $[x>0;1; $[x<0;-1;0]]}
fact:{[x] $[x<2;1j; $[x>20; '"DOMAIN ERROR"; x*fact[x-1]]]}
resat:{[x;y] y-x*(_ (y%x))}
lcmv:{[x;y] ew[{lcm[x;y]};x;y]}
gcdv:{[x;y] ew[{gcd[x;y]};x;y]}
chov:{[x;y] ew[{ $[y<x;0; (fact y)%(fact x)*fact[y-x]] };x;y]}


/ ---- array shape / transpose / axis helpers ----
axn:{[x] $[((#^x)=0); 1; (^x)@0]}
axck:{[ax;x] r:rnk x; if[~isat ax; '"AXIS ERROR"]; if[~(ax=_ ax); '"AXIS ERROR"]; ai:ax-sIO; if[((ai<0)|(~(ai<r))); '"AXIS ERROR"]; ai}
prodv:{[v] $[((#v)=0); 1; */v]}
trperm:{[x;p] r:#^x; pv:$[isat p; ,p; p]; os:^x; ns:os@pv; n:prodv ns; xf:fl x; out:kv(n#0); o:0; while[o<n; q:o; oc:kv(r#0); k:r-1; while[~(k<0); oc[k]:q!ns@k; q:q div ns@k; k-:1]; sc:kv(r#0); k:0; while[k<r; sc[pv@k]:oc@k; k+:1]; si:0; j:0; while[j<r; $[(j=(r-1)); stride:1; stride:prodv os@(j+1+!((r-1)-j))]; si+:(sc@j)*stride; j+:1]; out[o]:xf@si; o+:1]; rs[ns;out]}
invperm:{[p] r:#p; q:kv(r#0); k:0; while[k<r; q[p@k]:k; k+:1]; q}
axperm:{[r;ai] idx:!r; (idx@&(~(idx=ai))),ai}

/ ---- take / drop on rank-2 arrays ----
zrows:{[n;w;f] l:kv(n#0); i:0; row:w#f; while[i<n; l[i]:row; i+:1]; l}
takerows:{[r;x;m;w;f] $[(~(r<0)); $[(~(m<r)); r#x; x,zrows[r-m;w;f]]; $[(~((r*-1)>m)); ((m+r))_x; (zrows[(r*-1)-m;w;f]),x]]}
droprows:{[r;x;m] $[(~(r<0)); $[(~(r<m)); kv 0#0; r_x]; $[~((r*-1)<m); kv 0#0; ((m+r))#x]]}
tk2m:{[r;c;x] m:axn x; w:((^x)@1); f:fillof x; rr:takerows[r;x;m;w;f]; out:kv 0#0; i:0; while[i<#rr; out:out,,take1[c;rr@i]; i+:1]; out}
dr2m:{[r;c;x] m:axn x; rr:droprows[r;x;m]; out:kv 0#0; i:0; while[i<#rr; out:out,,drop1[c;rr@i]; i+:1]; out}
take2m:{[a;x] aw:$[isat a; ,a; a]; $[((#aw)=1); take1[aw@0;x]; $[((#aw)=2); tk2m[aw@0;aw@1;x]; '"LENGTH ERROR"]]}
drop2m:{[a;x] aw:$[isat a; ,a; a]; $[((#aw)=1); drop1[aw@0;x]; $[((#aw)=2); dr2m[aw@0;aw@1;x]; '"LENGTH ERROR"]]}

/ ---- reverse / rotate ----
rotlast2:{[a;x] $[(isat a)&((#^x)=1); rot1[x;a]; $[(isat a); ({rotlast2[a;x]})' x; nyi2[a;x]]]}
revaxm:{[ax;x] r:rnk x; ai:axck[ax;x]; out:x; if[r=1; out:revlast[x]]; if[r=2; out:$[(ai=0); revfirst[x]; revlast[x]]]; if[r>2; if[ai=(r-1); out:revlast[x]]; if[~(ai=(r-1)); p:axperm[r;ai]; y:trperm[x;p]; out:trperm[revlast[y];invperm[p]]]]; out}
rotaxd:{[ax;a;x] r:rnk x; ai:axck[ax;x]; out:nul; if[r=1; out:rotlast2[a;x]]; if[r=2; out:$[(ai=0); rotfirst2[a;x]; rotlast2[a;x]]]; if[r>2; if[ai=(r-1); out:rotlast2[a;x]]; if[~(ai=(r-1)); p:axperm[r;ai]; y:trperm[x;p]; out:trperm[rotlast2[a;y];invperm[p]]]]; out}
trans:{[x] r:rnk x; out:x; if[r=2; out:+x]; if[r>2; out:trperm[x;(r-1)-!r]]; out}
trans2:{[a;x] pv:$[isat a; ,a; a]; p:pv-sIO; r:rnk x; out:nul; if[~((#p)=r); '"LENGTH ERROR"]; ok:1; i:0; while[(i<r)&ok; pi:p@i; if[(pi<0)|(~(pi<r))|(~(pi=_ pi)); ok:0]; j:i+1; while[(j<r)&ok; if[pi=(p@j); ok:0]; j+:1]; i+:1]; if[ok=0; '"AXIS ERROR"]; if[(p~!r); out:x]; if[~((p~!r)); out:$[((r=2)&(p~1 0)); +x; trperm[x;p]]]; out}


circat:{[c;x] $[(c=0); sqrt[1-x*x]; $[(c=1); sin[x]; $[(c=2); cos[x]; $[(c=3); tan[x]; $[(c=5); sinh[x]; $[(c=6); cosh[x]; $[(c=7); tanh[x]; $[(c=(-1)); asin[x]; $[(c=(-2)); acos[x]; $[(c=(-3)); atan[x]; $[(c=(-5)); asinh[x]; $[(c=(-6)); acosh[x]; $[(c=(-7)); atanh[x]; nyi2[c;x]]]]]]]]]]]]]]}
pick2:{[a;x] pv:$[isat a; ,a; a]; v:x; k:0; n:#pv; while[k<n; idx:pv@k; j:idx-sIO; if[isat v; '"INDEX ERROR"]; cnt:axn v; if[(j<0)|(~(j<cnt)); '"INDEX ERROR"]; v:v@j; k+:1]; v}
encl:{[a;x] v:x; n:#a; r:kv(n#0); i:n-1; q:v; while[~(i<0); r[i]:q!a@i; q:q div a@i; i-:1]; prv r}

/ ---- primitive pairs ----
fasn:{[x] x}
sgnv:{[x] mo[sgn;x]}
factv:{[x] mo[fact;x]}
resv:{[x;y] ew[resat;x;y]}
mx:{[x;y] ew[{x|y};x;y]}
mn:{[x;y] ew[{x&y};x;y]}
isint:{[t] (t=1)|(t=8)}
isivec:{[x] t:4:x; (t=1)|(t=8)|(t=(-1))|(t=(-8))}
jmax:9223372036854775807j
jmin:-9223372036854775807j-1j
jmin1:jmin+1j
sneg:{[x] tx:4:x; if[~isint tx; :-x]; if[~(tx=8); x:x+0j]; if[x=jmin; '"DOMAIN ERROR"]; -x}
sabs:{[x] tx:4:x; if[~isint tx; :abs x]; if[~(tx=8); x:x+0j]; if[x=jmin; '"DOMAIN ERROR"]; abs x}
sadd:{[x;y] tx:4:x; ty:4:y; if[~((isint tx)&(isint ty)); :x+y]; if[~(tx=8); x:x+0j]; if[~(ty=8); y:y+0j]; if[y>0; if[x>(jmax-y); '"DOMAIN ERROR"]]; if[y<0; if[x<(jmin-y); '"DOMAIN ERROR"]]; x+y}
ssub:{[x;y] tx:4:x; ty:4:y; if[~((isint tx)&(isint ty)); :x-y]; if[~(tx=8); x:x+0j]; if[~(ty=8); y:y+0j]; if[y<0; if[x>(jmax+y); '"DOMAIN ERROR"]]; if[y>0; if[x<(jmin+y); '"DOMAIN ERROR"]]; x-y}
smul:{[x;y] tx:4:x; ty:4:y; if[~((isint tx)&(isint ty)); :x*y]; if[~(tx=8); x:x+0j]; if[~(ty=8); y:y+0j]; if[(x=0)|(y=0); :0j]; if[(x=1); :y]; if[(y=1); :x]; if[(x=jmin)|(y=jmin); '"DOMAIN ERROR"]; if[(x=(-1)); :0j-y]; if[(y=(-1)); :0j-x]; ax:abs x; ay:abs y; if[ax>(jmax div ay); '"DOMAIN ERROR"]; x*y}
add2:{[x;y] ew[sadd;x;y]}
sub2:{[x;y] ew[ssub;x;y]}
mul2:{[x;y] ew[smul;x;y]}
div2:{[x;y] ew[{x%y};x;y]}
le:{[x;y] ew[{(x<y)|(x=y)};x;y]}
ge:{[x;y] ew[{(x>y)|(x=y)};x;y]}
neq:{[x;y] ew[{(x>y)|(x<y)};x;y]}
lt2:{[x;y] ew[{x<y};x;y]}
gt2:{[x;y] ew[{x>y};x;y]}
eq2:{[x;y] ew[{x=y};x;y]}
nand2:{[x;y] ew[{1-(x&y)};x;y]}
nor2:{[x;y] ew[{1-(x|y)};x;y]}
pow2:{[x;y] ew[{x^y};x;y]}


/ match / tally
depth:{[x] $[isat x; 0; 1+(|/depth' x)]}
tally:{[x] $[isat x; 1; (^x)@0]}
atomeq:{[x;y] tx:4:x; ty:4:y; $[((numty tx)&(numty ty)); x=y; x~y]}
matcheq:{[x;y] tx:4:x; ty:4:y; $[((tx>0)|(ty>0)); $[((tx>0)&(ty>0)); atomeq[x;y]; 0]; $[~((^x)~^y); 0; $[((#^x)=0); atomeq[x;y]; $[((tx=(-3))&(ty=(-3))); x~y; matchalleq[x;y]]]]]}
matchalleq:{[x;y] n:#x; r:1; i:0; while[(i<n)&r; if[~(matcheq[x@i;y@i]); r:0]; i+:1]; r}

/ rho
shp0:{[x] ^x}
rho2:{[a;x] rs[a;x]}

/ iota / index of
iota1:{[x] $[isat x; $[(x<0); nyi x; $[(x=_ x); sIO+!_ x; '"DOMAIN ERROR"]]; $[((4:x)<0); $[((#x)=1); iota1[x@0]; nyi x]; nyi x]]}
iota2:{[x;y] p:numpair[x;y]; sIO+(((p@0)?/)(p@1))}

/ comma / catenate
ravel:{[x] fl x}
numty:{[t] ((t=1)|(t=2)|(t=8)|(t=9))|((t=(-1))|(t=(-2))|(t=(-8))|(t=(-9)))}
fltty:{[t] (t=2)|(t=9)|(t=(-2))|(t=(-9))}
numpair:{[x;y] tx:4:x; ty:4:y; $[((numty[tx])&(numty[ty])); $[((fltty[tx])|(fltty[ty])); ((x*1.0);(y*1.0)); ((x*1j);(y*1j))]; (x;y)]}
cat2:{[x;y] p:numpair[x;y]; (p@0),p@1}

/ reverse / rotate (last axis) and first-axis variants
revlast:{[x] $[((#^x)<2); |x; (revlast') x]}
revfirst:{[x] $[isat x; x; |x]}
rotate2:{[a;x] $[(isat a)&(1=#^x); rot1[x;a]; nyi2[a;x]]}
rot1:{[x;a] n:#x; if[n=0; :x]; k:a-(n*_ (a%n)); x@((k+!n)!n)}

/ take / drop (rank 1)
take1:{[a;x] n:a; f:fillof x; m:#x; $[(~(n<0)); tkp[x;n;m;f]; tkm[x;-n;m;f]]}
tkp:{[x;n;m;f] $[(n<m); (n#x); (n=m); x; x,((n-m)#f)]}
tkm:{[x;n;m;f] $[(n<m); (m-n)_x; (n=m); x; ((n-m)#f),x]}
drop1:{[a;x] n:#x; $[~(a<0); $[a>n; 0#0j; a_x]; $[(-a)>n; 0#0j; (n+a)#x]]}
first1:{[x] $[isat x; x; x@0]}
take2:{[a;x] $[(1=#^x); take1[a;x]; nyi2[a;x]]}
drop2:{[a;x] $[(1=#^x); drop1[a;x]; nyi2[a;x]]}

/ transpose

/ grade

/ enclose / disclose / pick
box:{[x] ,x}

/ unique / set ops
hasit:{[it;y] yy:$[isat y; ,y; y]; n:#yy; r:0; i:0; while[i<n; if[it~yy@i; r:1; i:n]; i+:1]; r}
nubmask:{[x] n:#x; l:kv 0#0; i:0; while[i<n; hit:0; j:0; while[j<i; if[(x@j)~x@i; hit:1; j:i]; j+:1]; l:l,,$[hit;0;1]; i+:1]; prv l}
uniq:{[x] n:#x; l:kv 0#0; i:0; while[i<n; if[~hasit[x@i;l]; l:l,,x@i]; i+:1]; $[(isat x)|((4:x)<0); prv l; l]}
union2:{[x;y] uniq[x,y]}
inter2:{[x;y] n:#x; l:kv 0#0; i:0; while[i<n; if[hasit[x@i;y]; l:l,,x@i]; i+:1]; $[(isat x)|((4:x)<0); prv l; l]}
without2:{[x;y] n:#x; l:kv 0#0; i:0; while[i<n; if[~hasit[x@i;y]; l:l,,x@i]; i+:1]; $[(isat x)|((4:x)<0); prv l; l]}

/ where / interval
where1:{[x] sIO+&x}

/ membership / find
enlist1:{[x] fl x}
member2:{[x;y] xs:$[isat x; ,x; x]; n:#xs; r:kv(n#0); i:0; while[i<n; r[i]:hasit[xs@i;y]; i+:1]; $[isat x; r@0; prv r]}
/ encode / decode
decode2:{[a;x] v:x; r:0; i:0; n:#v; while[i<n; r:(r*a)+v@i; i+:1]; r}
encode2:{[a;x] $[isat a; x!a; encl[a;x]]}

/ format / execute
fmt:{[x] 5:x}

/ domino, index, pick

/ power, log, circle, roll

/ left / right

/ display
disp:{[x] "" 0: (fmtval x),"\n"; nul}
circ2v:{[x;y] ew[circat;x;y]}
roll1:{[x] $[isat x; $[x=0; (1?0)@0; sIO+((1?x)@0)]; nyi x]}
roll2:{[x;y] $[(isat x)&(isat y); sIO+(x?-y); nyi2[x;y]]}
find2:{[x;y] nx:#x; ny:#y; r:kv(ny#0); xv:$[((4:x)>0); ,x; x]; if[nx>0; i:0; while[~((i+nx)>ny); if[xv~y@(i+!nx); r[i]:1]; i+:1]]; prv r}
interval2:{[x;y] ny:#y; r:kv(ny#0); i:0; while[i<ny; vi:y@i; c:0; j:0; while[j<#x; if[~(vi<(x@j)); c+:1]; j+:1]; r[i]:c; i+:1]; prv r}
invok:{[m] $[(det m)=0; '"DOMAIN ERROR"; inv m]}
pinv:{[x] ty:+x; a:ty mul x; ai:invok a; ai mul ty}
dom1:{[x]
  if[isat x; :%x];
  r:rnk x;
  if[r=1; :x%(+/x*x)];
  if[r=2;
    sh:^x; m:sh@0; n:sh@1;
    if[m=n; :invok x];
    if[m>n; :pinv x];
    '"DOMAIN ERROR"];
  nyi x}
dom2:{[x;y]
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
  '"DOMAIN ERROR"}
execstr:{[s] ts:lex s; c:mctx[1;.()]; r:pe[ts;c]; $[(#(r@1))=0; . (r@0); '"SYNTAX ERROR"]}
index2:{[a;x] pick2[a;x]}
lam2:{[x;y] $[((rnk x)<2)&((rnk y)<2); x,y; $[(((#^x)=2)&((#^y)=2)&((((^x)@1)=((^y)@1)))); x,y; nyi2[x;y]]]}
/ ---- pair table ----
fplus:(fasn;add2)
fminus:(sneg;sub2)
ftimes:(sgnv;mul2)
fdivide:(%;div2)
fceil:(apceil;mx)
ffloor:(apfloor;mn)
fabs:(sabs;resv)
fbinom:(factv;chov)
fand:(monoerr;lcmv)
for:(monoerr;gcdv)
fnand:(monoerr;nand2)
fnor:(monoerr;nor2)
flt:(monoerr;lt2)
fle:(monoerr;le)
feq:(monoerr;eq2)
fge:(monoerr;ge)
fgt:(monoerr;gt2)
fneq:(nubmask;neq)
fmatch:(depth;matcheq)
ftally:(tally;{[x;y] 1-matcheq[x;y]})
frho:(shp0;rho2)
fiota:(iota1;iota2)
fcomma:(ravel;cat2)
fcomma1:(fasn;lam2)
frev:(revlast;rotate2)
frev1:(revfirst;rotate2)
ftake:(first1;take2)
fdrop:(monoerr;drop2)
ftrans:(trans;nyi2)
fgrade:({[x] sIO+<x};nyi2)
fgraded:({[x] sIO+>x};nyi2)
fbox:(box;nyi2)
fdisclose:(first1;pick2)
funion:(uniq;union2)
finter:(monoerr;inter2)
fwithout:(monoerr;without2)
fwhere:(where1;monoerr)
finterval:(where1;interval2)
fmember:(enlist1;member2)
ffind:(monoerr;find2)
fdecode:(monoerr;decode2)
fencode:(monoerr;encode2)
fformat:({[x] fmtval x};nyi2)
fexecute:(execstr;nyi2)
fdomino:(dom1;dom2)
findex:(monoerr;index2)
fpower:({[x] mo[exp;x]};pow2)
floga:({[x] mo[log;x]};{[x;y] (mo[log;y])%mo[log;x]})
fcircle:({[x] x*3.141592653589793};circ2v)
froll:(roll1;roll2)
fleft:(fasn;{x})
fright:(fasn;{y})
fdisplay:(disp;monoerr)
/ aliases matching glyph canonical names
fceiling:fceil
fless:flt
fequal:feq
fgreater:fgt
fnotmatch:ftally
ftranspose:ftrans
fenclose:fbox
fpick:fdisclose
fgradeup:fgrade
fgradedown:fgraded

/ axis-capable overrides (must come after helper definitions)
rotfirst2:{[a;x] $[isat a; rot1[x;a]; nyi2[a;x]]}
frev:(revlast;rotlast2;revaxm;rotaxd)
frev1:(revfirst;rotfirst2;revaxm;rotaxd)
ftranspose:(trans;trans2;nyi2;nyi2)
ftake:(first1;take2m;nyi2;nyi2)
fdrop:(monoerr;drop2m;nyi2;nyi2)
