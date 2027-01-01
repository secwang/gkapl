/ gkapl parser + compiler: APL tokens -> gk source (evaluated in gkapl namespace)

/ ---------- token helpers ----------
iskv:{[t;k;v] $[((t@0)=k); $[((t@1)=v);1;0]; 0]}
isp:{[t;v] $[((t@0)=`punct); $[((t@1)=v);1;0]; 0]}
isopent:{[t] $[((t@0)=`punct); ((t@1)=`lp)|((t@1)=`lb)|((t@1)=`lc); 0]}
iscloset:{[t] $[((t@0)=`punct); ((t@1)=`rp)|((t@1)=`rb)|((t@1)=`rc); 0]}
sx:{[xs] joins["";xs]}
joins:{[sep;xs]if[1; n:#xs; r:""; i:0; while[i<n; r:$[i=0; xs@i; r,sep,xs@i]; i+:1]; :(r)]}

/ extract block starting at an open token -> (inner ; rest after close)
blk:{[ts;o;c]if[1; n:#ts; i:1; d:1; while[(i<n)&(d>0); t:ts@i; if[isp[t;o]; d+:1]; if[isp[t;c]; d-:1]; i+:1]; :($[(d>0); '"SYNTAX ERROR"; ((ts@(1+!i-2)); (i_ts))])]}

/ split token list on punct separator at nesting depth 0
splitby:{[ts;k]if[1; res:kv 0#0; cur:kv 0#0; d:0; i:0; n:#ts; while[i<n; t:ts@i; sep:isp[t;k]; if[sep&(d=0); res:res,,cur; cur:kv 0#0]; if[~(sep&(d=0)); cur:cur,,t; if[isopent t; d+:1]; if[iscloset t; d-:1]]; i+:1]; res:res,,cur; :(res)]}

/ ---------- inverted node table ----------
/ One inverted table. Columns are zp zk zn ze zc zi. Children are allocated
/ before the parent. A root's parent is itself until a parent adopts it.
/ Each lowering pass reads these columns and writes them back. zemit is
/ the only place that builds gk source.
zp:()
zk:()
zn:()
ze:()
zc:()
zi:()
zlastdfn:-1
ztrunc:{[n]if[1; zp::n#zp; zk::n#zk; zn::n#zn; ze::n#ze; zc::n#zc; zi::n#zi; :(0)]}
znew:{[k;nm;ch;e]if[1; i:#zp; ee:e; j:0; while[j<#ch; c:ch@j; zp::@[zp;c;:;i]; ee:ee|(ze@c); j+:1]; zp::zp,,i; zk::zk,,k; zn::zn,,nm; ze::ze,,ee; zc::zc,,ch; zi::zi,,-1; :(i)]}
zraw:{[s] znew[`raw;s;0#0;0]}
zmut:{[i;k;nm;ch;e]if[1; zk::@[zk;i;:;k]; zn::@[zn;i;:;nm]; ze::@[ze;i;:;e]; zc::@[zc;i;:;ch]; zi::@[zi;i;:;-1]; j:0; while[j<#ch; zp::@[zp;ch@j;:;i]; j+:1]; :(i)]}
zcopy:{[i;o] zmut[i;zk@o;zn@o;zc@o;ze@o]}
zseti:{[i;v]if[1; zi::@[zi;i;:;v]; :(i)]}
zblank:{[s]if[1; r:0; if[nul~s; r:1]; if[r=0; if[(#s)=0; r:1]]; :(r)]}
zself:{[f] $[(zk@f)=`self; (zn@f)~"zzself"; 0]}
zinn:{[f;tab]if[1; k:zk@f; if[~((k=`prim)|(k=`raw)|(k=`self)); :nul]; if[(#(zc@f))>0; :nul]; :(tab[`$zn@f])]}
zinlm:{[f] zinn[f;inlm]}
zinld:{[f] zinn[f;inld]}
zelem:{[f]if[1; if[~((zk@f)=`prim); :0]; s:zn@f; if[~((#s)>1); :0]; bs:ic s; if[~((bs@0)=102); :0]; nm:`$1_s; e:reg[nm]; if[nul~e; :0]; if[~((e[`k])=`fn); :0]; v:e[`e]; if[nul~v; :0]; :(v=1)]}
zdfnid:{[f] $[((zk@f)=`dfn); zi@f; -1]}
zems:{[xs]if[1; n:#xs; o:(); i:0; while[i<n; o:o,,zemit[xs@i]; i+:1]; :(o)]}
zjoin:{[sep;xs] joins[sep;zems xs]}
zemitix:{[i]if[1; ch:zc@i; a:"`ax"; j:1; while[j<#ch; a:a,";(",(zemit[ch@j]),")"; j+:1]; :(sx[("ix[";zemit[ch@0];";(";a;")]")])]}
zemitdop:{[i]if[1; ch:zc@i; if[(zn@i)~"nopair"; :sx[("doprun[";zemit[ch@0];";";zemit[ch@1];";nopair]")]]; :(sx[("doprun[";zemit[ch@0];";";zemit[ch@1];";";zemit[ch@2];"]")])]}
zemitdy:{[i]if[1; h:zn@i; ch:zc@i; v:zemit[ch@0]; e:zemit[ch@1]; cm:zi@i; ef:ze@i; if[(ef=1)&(cm=1); :seqe[e;v;sx[("(";h;"[@R@;@L@])")]]]; if[(ef=1)&(cm=0); :seqe[e;v;sx[("(";h;"[@L@;@R@])")]]]; if[(ef=0)&(cm=1); :sx[("(";h;"[";e;";";v;"])")]]; :(sx[("(";h;"[";v;";";e;"])")])]}
zemit:{[i]if[1; k:zk@i; ch:zc@i; if[k=`raw; :zn@i]; if[k=`prim; :zn@i]; if[k=`self; :zn@i]; if[k=`dfn; :zn@i]; if[k=`par; :sx[("(";zemit[ch@0];")")]]; if[k=`id; :zemit[ch@0]]; if[k=`numv; :numvecsrc[zems ch]]; if[k=`strand; :sx[("(";zjoin[";";ch];")")]]; if[k=`papp1; :sx[("papp1[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`pappn; :sx[("pappn[";zemit[ch@0];";(";zjoin[";";1_ch];")]")]]; if[k=`ix; :zemitix i]; if[k=`post; :sx[(zn@i;"[";zemit[ch@0];"]")]]; if[k=`argop; :sx[(zn@i;"[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`compose; :sx[("opcompose[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`bindr; :sx[("opbindr[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`bindl; :sx[("opbindl[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`outer; :sx[("opouter[";zemit[ch@0];"]")]]; if[k=`at; :sx[("opat[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`axis; :sx[("opaxis[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`bap; :sx[("bap[";zemit[ch@0];";(";zjoin[";";1_ch];")]")]]; if[k=`dop; :zemitdop i]; if[k=`cfn; :sx[("constfn[";zemit[ch@0];"]")]]; if[k=`cfnp; :sx[("constfn[(";zemit[ch@0];")]")]]; if[k=`train; :sx[("tralist[(";zjoin[";";ch];")]")]]; if[k=`ap1; :sx[("ap1[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`ap2; :sx[("ap2[";zemit[ch@0];";";zemit[ch@1];";";zemit[ch@2];"]")]]; if[k=`tap1; :sx[("ap1[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`eap1; :seqe[zemit[ch@1];zemit[ch@0];"ap1[@L@;@R@]"]]; if[k=`eap2; :seqe[zemit[ch@2];zemit[ch@1];sx[("ap2[";zemit[ch@0];";@L@;@R@]")]]]; if[k=`zzm; :sx[("zzm[";zemit[ch@0];"]")]]; if[k=`zzd; :sx[("zzd[";zemit[ch@0];";";zemit[ch@1];"]")]]; if[k=`call; :sx[(zn@i;"[";zjoin[";";ch];"]")]]; if[k=`ltr; :sx[("$[0<#((",(zn@i),":",zemit[ch@0],");1);",zemit[ch@1],";0]")]]; if[k=`seq; :seqe[zemit[ch@0];zemit[ch@1];zn@i]]; if[k=`dycall; :zemitdy i]; :(' sx[("EMIT ";$k)])]}

/ one rule, one line. zmon and zdy read the columns and each rule writes its rows.
/ a kind that is absent is not called. a train tine appends one row and calls the same rules.
/ +/ stays opred[fplus]. a child vector is (a,b): gk reads a@i,b as a@(i,b).
zrops:("opred";"opred1";"opscan";"opscan1")
zrfns:("redlast";"redfirst";"scanlast";"scanfirst")
zpick:{[n;end;k]if[1; ids:(n+!(end-n)); :(ids@&((zk@ids)=k))]}
zcol:{[ids;j]if[1; n:#ids; o:n#0; i:0; while[i<n; o[i]:(zc@(ids@i))@j; i+:1]; :(o)]}
zarg:{[ids]if[1; n:#ids; o:n#-1; i:0; while[i<n; ch:zc@(ids@i); o[i]:$[(#ch)>0; ch@0; -1]; i+:1]; :(o)]}
zsub:{[v;m] v@(&m)}
zeq:{[s;xs] $[(#xs)=0; 0#0; {[x] x~s}'xs]}
zpost:{[fs;nm] $[(#fs)=0; 0#0; ((zk@fs)=`post)&zeq[nm;zn@fs]]}
zdf:{[fs] $[(#fs)=0; 0#0; {[f] $[f<0; 0; $[~((zdfnid f)<0); 1; 0]]}'fs]}
zhit:{[m] (+/m)>0}
zred:{[ids;f;x;inn]if[1; i:0; while[i<#ids; fi:f@i; if[(zk@fi)=`post; nm:zn@fi; j:$[nm~"opred";0; nm~"opred1";1; nm~"opscan";2; nm~"opscan1";3; -1]; if[~(j<0); id:ids@i; zmut[id;`call;zrfns@j;((inn@i),(x@i));ze@id]]]; i+:1]; :(0)]}
zself1:{[ids;f;x]if[1; i:0; while[i<#ids; fi:f@i; if[zself fi; id:ids@i; zmut[id;`zzm;"";,x@i;ze@id]]; i+:1]; :(0)]}
zeachm:{[ids;f;x;inn]if[1; i:0; while[i<#ids; fi:f@i; if[(zk@fi)=`post; if[(zn@fi)~"opeach"; ini:inn@i; xx:x@i; id:ids@i; el:zelem ini; if[el; im:zinlm ini; bk:zblank im; if[bk; zmut[id;`ap1;"";(ini,xx);ze@id]]; if[~bk; zmut[id;`call;im;,xx;ze@id]]]; if[~el; if[(zdfnid ini)<0; zmut[id;`call;"eachmrt";(ini,xx);ze@id]]]]]; i+:1]; :(0)]}
zax:{[ids;f;x]if[1; i:0; while[i<#ids; fi:f@i; if[(zk@fi)=`axis; ch:zc@fi; base:ch@0; ax:ch@1; bch:zc@base; ini:$[(#bch)>0; bch@0; -1]; if[(zk@base)=`post; bn:zn@base; id:ids@i; xx:x@i; if[(bn~"opred")|(bn~"opred1"); zmut[id;`call;"axred";(ini,ax,xx);ze@id]]; if[(bn~"opscan")|(bn~"opscan1"); zmut[id;`call;"axscan";(ini,ax,xx);ze@id]]]]; i+:1]; :(0)]}
zinl:{[ids;f;x]if[1; i:0; while[i<#ids; fi:f@i; if[~zself fi; im:zinlm fi; if[~zblank im; id:ids@i; zmut[id;`call;im;,x@i;ze@id]]]; i+:1]; :(0)]}
zself2:{[ids;f;l;y]if[1; i:0; while[i<#ids; fi:f@i; if[zself fi; id:ids@i; zmut[id;`zzd;"";((l@i),(y@i));ze@id]]; i+:1]; :(0)]}
zeachd:{[ids;f;l;y;inn]if[1; i:0; while[i<#ids; fi:f@i; if[(zk@fi)=`post; if[(zn@fi)~"opeach"; ini:inn@i; id:ids@i; ch:(ini,(l@i),y@i); el:zelem ini; if[el; zmut[id;`call;"evecdf";ch;ze@id]]; if[~el; if[(zdfnid ini)<0; zmut[id;`call;"eachdrt";ch;ze@id]]]]]; i+:1]; :(0)]}
zind:{[ids;f;l;y]if[1; i:0; while[i<#ids; fi:f@i; if[~zself fi; im:zinld fi; if[~zblank im; id:ids@i; zmut[id;`call;im;((l@i),(y@i));ze@id]]]; i+:1]; :(0)]}
zmona:{[ids]if[1; if[(#ids)=0; :0]; f:zcol[ids;0]; x:zcol[ids;1]; inn:zarg[f]; fk:zk@f; if[zhit[fk=`post]; zred[ids;f;x;inn]; zeachm[ids;f;x;inn]]; if[zhit[fk=`self]; zself1[ids;f;x]]; if[zhit[fk=`axis]; zax[ids;f;x]]; if[zhit[(fk=`prim)|(fk=`raw)|(fk=`self)]; zinl[ids;f;x]]; :(0)]}
zdyb:{[ids]if[1; if[(#ids)=0; :0]; f:zcol[ids;0]; l:zcol[ids;1]; y:zcol[ids;2]; inn:zarg[f]; fk:zk@f; if[zhit[fk=`post]; zeachd[ids;f;l;y;inn]]; if[zhit[fk=`self]; zself2[ids;f;l;y]]; if[zhit[(fk=`prim)|(fk=`raw)|(fk=`self)]; zind[ids;f;l;y]]; :(0)]}
zmon:{[n;end] zmona[zpick[n;end;`ap1]]}
zdy:{[n;end] zdyb[zpick[n;end;`ap2]]}
zuni:{[n;end]if[1; zmon[n;end]; zdy[n;end]; :(0)]}
zfin:{[a] $[nul~a; 0; zuni[a;a+1]]}
zpat1:{[m;x]if[1; k:m@0; :($[(k=`vecid); x; (k=`vecm); $[zblank m@2; znew[`ap1;"";(zraw[m@1],x);0]; znew[`call;m@2;,x;0]]; (k=`vecd); $[(m@3)=0; znew[`ap2;"";(zraw[m@1],x,zraw[m@4]);0]; znew[`ap2;"";(zraw[m@1],zraw[m@4],x);0]]; (k=`vecdfn); $[gdbg=0; znew[`call;"dfnappmV";(zraw[dfnval@(m@1)],x);0]; znew[`call;"dfnappmV";(zraw[$m@1],x);0]]; nul])]}
zdf1:{[id]if[1; ch:zc@id; f:ch@0; x:ch@1; inner:(zc@f)@0; m:dfnlowpat[zdfnid inner]; a:$[nul~m; nul; zpat1[m;x]]; zfin $[nul~a; a:znew[`call;"eachmrt";(inner,x);0]; a]; zcopy[id;a]; :(0)]}
zdf2:{[id]if[1; ch:zc@id; f:ch@0; l:ch@1; y:ch@2; inner:(zc@f)@0; did:zdfnid inner; m:dfnlowpat did; a:$[nul~m; nul; {[m;did;l;y]if[1; k:m@0; :($[(k=`vecdfn)|(k=`vecid)|(k=`vecm)|(k=`vecd); $[gdbg=0; znew[`call;"dfnappmd";(zraw[dfnval@did],l,y);0]; znew[`call;"dfnappmd";(zraw[$did],l,y);0]]; nul])]}[m;did;l;y]]; zfin $[nul~a; a:znew[`call;"eachdrt";(inner,l,y);0]; a]; zcopy[id;a]; :(0)]}
zreach:{[f]if[1; i:0; h:0; while[(i<#f)&(~h); fi:f@i; if[(zk@fi)=`post; if[(zn@fi)~"opeach"; h:1]]; i+:1]; :(h)]}
zdfe:{[a;b]if[1; if[(#a)>0; if[zreach[zcol[a;0]]; f:zcol[a;0]; m:zpost[f;"opeach"]; if[zhit[m]; s:zsub[a;m&zdf[zarg[f]]]; i:0; while[i<#s; zdf1[s@i]; i+:1]]]]; if[(#b)>0; if[zreach[zcol[b;0]]; f:zcol[b;0]; m:zpost[f;"opeach"]; if[zhit[m]; s:zsub[b;m&zdf[zarg[f]]]; i:0; while[i<#s; zdf2[s@i]; i+:1]]]]; :(0)]}
zfn1:{[f;x] $[zself f; nul; {[f;x]if[1; i:znew[`ap1;"";(f,x);0]; zmona[,i]; zdfe[,i;0#0]; :(i)]}[f;x]]}
zfn2:{[f;l;y] $[zself f; nul; {[f;l;y]if[1; i:znew[`ap2;"";(f,l,y);0]; zdyb[,i]; zdfe[0#0;,i]; :(i)]}[f;l;y]]}
zat:{[fs;x]if[1; a:$[(#fs)=2; zfn1[fs@1;x]; ztrain1[1_fs;x]]; :($[nul~a; nul; {[fs;a]if[1; b:zfn1[fs@0;a]; :($[nul~b; nul; b])]}[fs;a]])]}
zfk:{[fs;x]if[1; t:newtmp[]; tn:zraw t; fa:zfn1[fs@0;tn]; ha:$[(#fs)=3; zfn1[fs@2;tn]; ztrain1[2_fs;tn]]; :($[(nul~fa)|(nul~ha); nul; {[fs;t;x;fa;ha]if[1; ga:zfn2[fs@1;fa;ha]; :($[nul~ga; nul; znew[`ltr;t;(x,ga);0]])]}[fs;t;x;fa;ha]])]}
ztrain1:{[fs;x]if[1; n:#fs; :($[((n!2)=0)&(n>1); zat[fs;x]; ((n!2)=1)&(n>2); zfk[fs;x]; nul])]}
ztap:{[i]if[1; ch:zc@i; f:ch@0; x:ch@1; a:ztrain1[zc@f;x]; :($[nul~a; zmut[i;`ap1;"";(f,x);0]; {[i;a]if[1; zfin a; zcopy[i;a]; :(0)]}[i;a]])]}
ztrn:{[ids]if[1; if[(#ids)=0; :0]; i:0; while[i<#ids; ztap ids@i; i+:1]; :(0)]}
zlow:{[n]if[1; while[n<#zp; e:#zp; ids:(n+!(e-n)); kk:zk@ids; a:ids@&((kk=`ap1)); b:ids@&((kk=`ap2)); zmona[a]; zdyb[b]; zdfe[a;b]; ztrn[ids@&((kk=`tap1))]; n:e]; :(0)]}

/ ---------- context & unified scope ----------
/ ctx is the special-name dict (symbol -> source).  Scope information lives
/ in the single stack sst; each frame is (top?; names dict symbol -> kind).
/ A dfn push creates a frame with top=0; assignments inspect scopetop[] and
/ record local names in the same frame, so scope and locals have one source.
mctx:{[top;spec] spec}
sst:kv 0#0; sst:sst,,(1;.())
scopetop:{if[1;f:sst@((#sst)-1); :(f@0)]}
scopush:{[top] sst::sst,,(top;.())}
scopop:{sst::(-1)_sst}
putlv:{[nm;kind]if[1; n:#sst; f:sst@(n-1); :(if[(f@0)=0; d:f@1; d[`$(men nm)]:kind; sst::@[sst;(n-1);:;((f@0);d)]])]}
getlv:{[nm]if[1; k:`$(men nm); n:#sst; r:nul; i:n-1; while[~(i<0); f:sst@i; if[(f@0)=0; v:(f@1)[k]; if[~(nul~v); r:v; i:-1]]; i-:1]; :(r)]}
vkind:{[ctx;nm]if[1; v:getlv nm; :($[nul~v; `glob; v])]}
setvar:{[ctx;nm;kind]if[1; putlv[nm;kind]; :(ctx)]}
setspec:{[ctx;k;v] @[ctx;k;:;v]}
getspec:{[ctx;k]if[1; v:ctx[k]; :($[nul~v; $[(k=`alpha);'"VALUE ERROR"; $[(k=`omega);'"VALUE ERROR"; $[(k=`alphaop);'"SYNTAX ERROR"; $[(k=`omegaop);'"SYNTAX ERROR"; $[(k=`nabla);'"SYNTAX ERROR"; "0j"]]]]]; v])]}

/ global variable lookup (eval inside gkapl namespace)
qlc:{[s]if[1; bs:ic s; o:""; i:0; n:#bs; while[i<n; b:bs@i; if[(b>64)&(b<91); b+:32]; o:o,ci b; i+:1]; :(o)]}
/ quad spelling -> gk source. qsrcv is the value expression; qsrcn is the
/ name lkg classifies, because Qts[0j] is a call rather than the name Qts.
qkeys:`io`ts`kb`ai`arg`pp`pw`ml`rl`w
qsrcv:("sIO";"Qts[0j]";"Qkb[0j]";"Qai[0j]";"Qarg[0j]";"ppget[]";"sPW";"sML";"sRL";"Qw[0j]")
qsrcn:("sIO";"Qts";"Qkb";"Qai";"Qarg";"sPP";"sPW";"sML";"sRL";"Qw")
qpick:{[tab;q]if[1; i:qkeys?`$q; :($[i<#qkeys; tab@i; ""])]}
qsrc:{[v]if[1; q:qlc v; s:qpick[qsrcv;q]; :($[s~""; $[((#q)>2); $[(3#q)~"sql"; "S",q; "Q",q]; "Q",q]; s])]}
qlnm:{[v]if[1; q:qlc v; s:qpick[qsrcn;q]; :($[s~""; qsrc v; s])]}
qfnstart:{[ts] lkg[qlnm (ts@0)@1]}
qstartsval:{[ts] 1-lkg[qlnm (ts@0)@1]}
/ production dynamic name-class resolution: dfx maps mangled name -> forced
/ class 0 value, 1 function, 2 operator arity 1, 3 operator arity 2.
dfx:.()
dfxin:0
inpex:0
dfoplog:.()
dfxlogon:0
dynck:()
dyncv:()
dyncact:.()
dfxcls:{[qn] c:dfx[`$qn]; :($[~(nul~c); c; -1])}
lkg:{[qn]if[1; if[gdbg=0; c:dfx[`$qn]; if[~(nul~c); :$[(c=1);1;0]]]; r:@[.;qn;:]; :($[((r@0)=1); 0; isfn[r@1]])]}
lkgv:{[qn]if[1; r:@[.;qn;:]; :($[((r@0)=1); nul; r@1])]}
isopv:{[v] $[((4:v)=0)&((#v)>2); ((v@0)~`dop)&((4:(v@1))=7); 0]}
lkgop:{[qn]if[1; if[(gdbg=0)&(dfxlogon=1); dfoplog::@[dfoplog;`$qn;:;1]]; if[gdbg=0; c:dfx[`$qn]; if[~(nul~c); :$[((c=2)|(c=3));1;0]]]; r:@[.;qn;:]; :($[((r@0)=1); 0; isopv[r@1]])]}
gcls:{[v] $[isfn[v];1; $[isopv[v]; $[((v@2)=2);3;2]; 0]]}
isfname:{[nm;ctx]if[1; kd:vkind[ctx;nm]; if[kd=`fn; :1]; if[kd=`val; :0]; if[kd=`dyn; :($[((gdbg=0)&((dfxcls[men nm])=1));1;0])]; :lkg[men nm]]}

/ ---------- expression parser ----------
dspwrap:{[ts;ctx;root]if[1; rest:1_ts; if[((#rest)=0); :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; body:sx[("ap1[fdisplay;";(vp@0);"]")]; if[root=1; body:sx[("dspshow[";body;"]")]]; :((body; kv 0#0))]}
/ Root monadic ⊣ does not display (GNU Hide). ⊣¨ and ⊣/ stay ordinary calls.
hidewrap:{[ts;ctx]if[1; rest:1_ts; if[(#rest)=0; :nul]; if[((rest@0)@0)=`op; :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; :((sx[("dspshow[ap1[fleft;";(vp@0);"]]")]; kv 0#0))]}
/ Root ⍎ of a quiet statement returns the value and does not display it.
execwrap:{[ts;ctx]if[1; rest:1_ts; if[(#rest)=0; :nul]; if[((rest@0)@0)=`op; :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; :((sx[("execroot[";(vp@0);"]")]; kv 0#0))]}

fnstart:{[ts;ctx]if[1; t:ts@0; k:t@0; r:0; if[(k=`fn)|isp[t;`lc]; r:1]; if[(k=`op); if[~(nul~oplead[t@1]); r:1]]; if[isp[t;`lp]; r:isparenfn[ts;ctx]]; if[k=`name; r:isfname[t@1;ctx]]; if[k=`quad; r:qfnstart[ts]]; if[k=`spec; if[iskv[t;`spec;`alphaop]; r:1]; if[iskv[t;`spec;`omegaop]; r:1]; if[iskv[t;`spec;`nabla]; r:1]; if[iskv[t;`spec;`nablaop]; r:1]]; :(r)]}

lhsvar:{[t] $[((t@0)=`name); men t@1; qsrc t@1]}
/ ---- extended assignment: modified, indexed-modified, multiple/destructuring ----
asgseq:0
stmtix:0
newtmp:{[]if[1; asgseq::asgseq+1; :(sx[("Gtmp";($asgseq))])]}
findassign:{[ts]if[1; n:#ts; d:0; i:0; hit:-1; while[(i<n)&(hit<0); t:ts@i; if[isp[t;`assign]; if[d=0; hit:i]]; if[hit<0; if[isp[t;`lp]|isp[t;`lb]|isp[t;`lc]; d+:1]; if[isp[t;`rp]|isp[t;`rb]|isp[t;`rc]; d-:1]]; i+:1]; :(hit)]}
hasasg:{[ts]if[1; n:#ts; i:0; r:0; while[(i<n)&(r=0); t:ts@i; if[isp[t;`assign]; r:1]; if[iskv[t;`fn;`display]; r:1]; i+:1]; :(r)]}
seqe:{[rs;ls;ct]if[1; rv:newtmp[]; lv:newtmp[]; c:ssr[ssr[ct;"@R@";rv];"@L@";lv]; :(sx[("$[0<#((";rv;":";rs;");(";lv;":";ls;");1);";c;";0]")])]}
tparseone:{[ts]if[1; n:#ts; if[n=0; :nul]; t:ts@0; k:t@0;
  if[k=`name;
    if[n>1; if[isp[ts@1;`lb]; br:blk[1_ts;`lb;`rb]; :((`ix;t@1;br@0);br@1)]];
    :((`leaf;t@1);1_ts)];
  if[isp[t;`lp]; br:blk[ts;`lp;`rp]; rg:tparseseq[br@0]; if[nul~rg; :nul]; if[(#rg)=0; :nul]; :((`grp;rg);br@1)];
  :(nul)]}
tparseseq:{[ts]if[1; r:kv 0#0; rest:ts; ok:1;
  while[(ok=1)&((#rest)>0);
    p:@[{tparseone[x]};rest;:];
    if[(p@0)=1; ok:0];
    if[(p@0)=0; q:p@1; if[nul~q; ok:0]; if[~(nul~q); r:r,,q@0; rest:q@1]]];
  if[ok=0; :nul]; if[(#rest)>0; :nul]; :(r)]}

seltarget:{[ts]if[1; tgt:nul; d:0; i:0; n:#ts; while[i<n; t:ts@i; if[(d=0)&((t@0)=`name); tgt:t]; if[isp[t;`lb]|isp[t;`lp]|isp[t;`lc]; d+:1]; if[isp[t;`rb]|isp[t;`rp]|isp[t;`rc]; d-:1]; i+:1]; :(tgt)]}
pesrc:{[ts;ctx]if[1; oldst:stmtix; oldrt:rootstmt; r:@[{[a] pe[a@0;a@1]};(ts;ctx);:]; stmtix::oldst; rootstmt::oldrt; if[(r@0)=1; :nul]; q:r@1; if[~((#(q@1))=0); :nul]; :(q@0)]}
selok:{[ts]if[1; d:0; ok:1; i:0; n:#ts; while[(i<n)&ok; t:ts@i; k:t@0; if[(d=0)&(k=`fn); v:t@1; if[~((v=`take)|(v=`drop)|(v=`rev)|(v=`rev1)|(v=`transpose)|(v=`pick)|(v=`index)); ok:0]]; if[(d=0)&(k=`op); ok:0]; if[isp[t;`lb]|isp[t;`lp]|isp[t;`lc]; d+:1]; if[isp[t;`rb]|isp[t;`rp]|isp[t;`rc]; d-:1]; i+:1]; :(ok)]}
selparse:{[inner;ctx]if[1; if[(#inner)=0; :nul]; nn:0; i:0; while[i<#inner; if[~(((inner@i)@0)=`name); nn:1]; i+:1]; if[nn=0; :nul]; if[~(selok inner); :nul]; tgt:seltarget inner; if[nul~tgt; :nul]; isrc:pesrc[inner;ctx]; if[nul~isrc; :nul]; :((tgt@1;isrc))]}
parseassign:{[ts;ctx]if[1; ai:findassign[ts]; if[ai<0; :nul]; lhs:ai#ts; rhs:(ai+1)_ts; n:#lhs;
  if[n=0; :nul];
  if[isp[lhs@0;`lp]; br:blk[lhs;`lp;`rp]; if[(#(br@1))=0; sel:selparse[br@0;ctx]; if[~(nul~sel); :(`sel;sel;rhs)]]];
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
  :((`multi;tg;rhs))]}
isglassign:{[lhs]if[1; if[~((#lhs)=2); :0]; if[~(((lhs@0)@0)=`name); :0]; :(iskv[lhs@1;`op;`jot])]}
assignstart:{[ts;ctx]if[1; ai:findassign[ts]; if[ai<0; :0]; lhs:ai#ts; if[(#lhs)=0; :0]; t0:lhs@0;
  if[isglassign[lhs]; :1];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)=1); :1];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)>1)&isp[lhs@1;`lb];
    br:blk[1_lhs;`lb;`rb]; if[(#(br@1))=0; :1]];
  d:parseassign[ts;ctx]; :($[nul~d; 0; 1])]}
mkidxarg:{[inner;ctx]if[1; parts:splitby[inner;`semi]; isrcs:kv 0#0; i:0;
  while[i<#parts; if[((#(parts@i))>0); isrcs:isrcs,,((pe[parts@i;ctx])@0)]; if[((#(parts@i))=0); isrcs:isrcs,,"nul"]; i+:1];
  a:"`ax"; j:0; while[j<#isrcs; a:a,";(",(isrcs@j),")"; j+:1]; :(sx[("(";a;")")])]}
/ Plain name← localises. Modified name f← does not: it updates the global
/ when no enclosing dfn has the name. gk cannot write a captured local.
lvout:{[nm]if[1; k:`$(men nm); n:#sst; r:0; i:n-2; while[(~(i<0))&(r=0); f:sst@i; if[(f@0)=0; v:(f@1)[k]; if[~(nul~v); r:1]]; i-:1]; :(r)]}
/ 1 when ( ... names ... )← immediately precedes this assign and includes nm.
pw:{[nm;ts;i]if[1; j:i-2; dd:1; while[(~(j<0))&(dd>0); q:ts@j; if[isp[q;`rp]; dd+:1]; if[isp[q;`lp]; dd-:1]; j-:1]; a0:j+2; b0:i-2; ok:1; found:0; ii:a0; while[~(b0<ii); if[ok=1; q:ts@ii; if[(q@0)=`name; if[(q@1)~nm; found:1]]; if[~((q@0)=`name); ok:0]]; ii+:1]; :((ok=1)&(found=1))]}
/ 1 when this dfn plain-assigns nm: name←, (name)←, or (a b)← of only names.
/ Nested braces are skipped. Modified assignment does not count.
plainnm:{[nm]if[1; ts:dfninner@cdid; n:#ts; d:0; i:0; hit:0; while[(i<n)&(hit=0); t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; if[d>0; d-:1]]; if[(d=0)&(isp[t;`assign])&(i>0); p:ts@(i-1); if[((p@0)=`name); if[(p@1)~nm; hit:1]]; if[isp[p;`rp]; if[pw[nm;ts;i]; hit:1]]]; i+:1]; :(hit)]}
nodeups:{[nd;ve;mod;fs;op;ctx]if[1; ty:nd@0; out:kv 0#0;
  if[ty~`leaf;
    nm:men nd@1; opu:op;
    if[(mod=1)&(op~":"); if[~plainnm[nd@1]; if[~lvout[nd@1]; opu:"::"]]];
    if[opu~":"; putlv[nd@1;`val]];
    newv:$[mod=1; sx[("ap2[";fs;";";nm;";";ve;"]")];ve];
    if[opu~"::"; out:out,,sx[("gvbump[(";nm;"::";newv;")]")]];
    if[opu~":"; out:out,,sx[("(";nm;":";newv;")")]];
  ];
  if[ty~`ix;
    nm:men nd@1; if[op~":"; putlv[nd@1;`val]];
    idx:mkidxarg[nd@2;ctx]; ie:hasasg[nd@2];
    newv:$[mod=1; $[ie; seqe[idx;nm;sx[("modix[@L@;@R@;";fs;";";ve;"]")]]; sx[("modix[";nm;";";idx;";";fs;";";ve;"]")]]; $[ie; seqe[idx;nm;sx[("setix[@L@;@R@;";ve;"]")]]; sx[("setix[";nm;";";idx;";";ve;"]")]]];
    if[op~"::"; out:out,,sx[("gvbump[(";nm;"::";newv;")]")]];
    if[op~":"; out:out,,sx[("(";nm;":";newv;")")]];
  ];
  if[ty~`grp;
    ch:nd@1; n:#ch;
    if[n=1; out:out,nodeups[ch@0;ve;mod;fs;op;ctx]];
    if[n>1; i:0; while[i<n; v2:sx[("mchild[";ve;";";($i);";";($n);"]")]; out:out,nodeups[ch@i;v2;mod;fs;op;ctx]; i+:1]];
  ];
  :(out)]}
passigmulti:{[tg;rhsT;ctx;mod;fs]if[1; r:pe[rhsT;ctx]; rsrc:r@0; rest:r@1; tmp:newtmp[];
  op:$[(scopetop[])=1;"::";":"];
  ups:kv 0#0; n:#tg; fs2:fs;
  if[(mod=1)&(n>1); fs2:newtmp[]];
  if[n=1; ups:ups,nodeups[tg@0;tmp;mod;fs2;op;ctx]];
  if[n>1; i:0; while[i<n; v2:sx[("mchild[";tmp;";";($i);";";($n);"]")]; ups:ups,nodeups[tg@i;v2;mod;fs2;op;ctx]; i+:1]];
  seq:kv 0#0; seq:seq,,sx[("(";tmp;":";rsrc;")")];
  if[(mod=1)&(n>1); seq:seq,,sx[("(";fs2;":";fs;")")]];
  j:0; while[j<#ups; seq:seq,,sx[("(";ups@j;")")]; j+:1];
  body:joins[";";seq];
  src:sx[("$[0<#(";body;");";tmp;";0]")];
  :((src;rest))]}
passignsel:{[d;ctx]if[1; sel:d@1; tnm:sel@0; isrc:sel@1; rhs:d@2; r:pe[rhs;ctx]; if[~((#(r@1))=0); '"SYNTAX ERROR"]; tvar:men tnm; kd:vkind[ctx;tnm]; op:$[kd~`glob; "::"; ":"]; lam:sx[("({[";tvar;"]";isrc;"}[selprobe[";tvar;"]])")]; src:sx[("(";tvar;op;"selupd[";tvar;";";lam;";";(r@0);"])")]; if[op~"::"; src:sx[("gvbump[";src;"]")]]; :((src; r@1))]}
passignnew:{[d;ctx]if[1; ty:d@0;
  if[ty~`mod; :passigmulti[d@1;d@3;ctx;1;d@2]];
  if[ty~`multi; :passigmulti[d@1;d@2;ctx;0;""]];
  if[ty~`sel; :passignsel[d;ctx]];
  :('"SYNTAX ERROR")]}
passignany:{[ts;ctx]if[1; ai:findassign[ts]; if[ai<0; '"SYNTAX ERROR"']; lhs:ai#ts; if[(#lhs)=0; '"SYNTAX ERROR"']; t0:lhs@0;
  if[isglassign[lhs]; :passign[ts;ctx]];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)=1); :passign[ts;ctx]];
  if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)>1)&isp[lhs@1;`lb];
    br:blk[1_lhs;`lb;`rb]; if[(#(br@1))=0; :passign[ts;ctx]]];
  d:parseassign[ts;ctx]; if[nul~d; '"SYNTAX ERROR"'];
  :(passignnew[d;ctx])]}

rhsisfn:{[ts;ctx]if[1; if[(#ts)=0; :0]; if[~isp[ts@0;`lc]; :0]; br:blk[ts;`lc;`rc]; r:br@1; go:1; while[(go)&((#r)>0); t:r@0; if[(t@0)=`op; oe:opreg[t@1]; if[~(nul~oe); if[(oe[`m])~`post; r:1_r]; if[~((oe[`m])~`post); go:0]]; if[(t@0)=`op; if[nul~oe; go:0]]]; if[~((t@0)=`op); go:0]]; if[(#r)=0; :1]; if[startsval[r;ctx]; :0]; :(1)]}

/ ⎕pp← sets gk's \p. Indexed and modified forms are not a scalar precision.
ispp:{[t]if[1; r:0; if[(t@0)=`quad; if[(qlc t@1)~"pp"; r:1]]; :(r)]}
ppasg:{[rest0;ctx]if[1; sq:pseq[rest0;ctx]; if[nul~sq; rhs:pe[rest0;ctx]; :(sx[("ppset[";(rhs@0);"]")]; rhs@1)]; :((sx[("ppset[";(sq@0);"]")]; kv 0#0))]}

/ assignment
pseq:{[ts;ctx] pseq1[ts;ctx]}

passign:{[ts;ctx]if[1;
  gl:0;
  if[isp[ts@1;`assign]; rest0:2_ts];
  if[((#ts)>2)&iskv[ts@1;`op;`jot]&isp[ts@2;`assign]; gl:1; rest0:3_ts];
  if[((ts@0)@0)=`quad; if[(qlc (ts@0)@1)~"ct"; '"SYNTAX ERROR"]];
  lhs:lhsvar[ts@0]; if[lhs~"sIO"; '"SYNTAX ERROR"];
  if[ispp[ts@0]; if[~((gl=0)&isp[ts@1;`assign]); '"SYNTAX ERROR"]; :ppasg[rest0;ctx]];
  op:$[(gl=1);"::"; $[(scopetop[])=1;"::";":"]];
  r:nul;
  if[gl|isp[ts@1;`assign];
    pdyn:0;
    if[gdbg=0; if[(#dyncand[rest0;ctx])>0; pdyn:1]];
    if[(pdyn=0)&((op~":")&(((ts@0)@0)=`name)); if[rhsisfn[rest0;ctx]; putlv[(ts@0)@1;`fn]]];
    sq:nul;
    if[pdyn=0; sq:pseq[rest0;ctx]];
    rsrc:nul; isf:0;
    if[nul~sq;
      rhs:pe[rest0;ctx]; rsrc:rhs@0; isf:0;
      asrc:sx[("(";lhs;op;rsrc;")")];
      if[op~"::"; asrc:sx[("gvbump[";asrc;"]")]];
      r:(asrc; rhs@1)];
    if[~nul~sq;
      rsrc:sq@0; isf:1;
      asrc:sx[("(";lhs;op;rsrc;")")];
      if[op~"::"; asrc:sx[("gvbump[";asrc;"]")]];
      r:(asrc; kv 0#0)];
    if[((gl=0)&((ts@0)@0)=`name); ctx:setvar[ctx;(ts@0)@1;$[pdyn=1; $[((inpex=0)&(rhsfnlike[rest0;ctx]));`dyn;`val]; $[isf;`fn;`val]]]]];
  if[~isp[ts@1;`assign];
    if[~(gl=1); r:passignix[ts;ctx]]];
  :(r)]}

passignix:{[ts;ctx]if[1; sok:stmtix; stmtix::0; lhs:lhsvar[ts@0]; if[lhs~"sIO"; '"SYNTAX ERROR"]; op:$[(scopetop[])=1;"::";":"]; br:blk[1_ts;`lb;`rb]; idxs:splitby[br@0;`semi]; rest0:1_(br@1); eff:hasasg[rest0]; isrcs:kv 0#0; i:0; while[i<#idxs; if[hasasg[idxs@i]; eff:1]; if[((#(idxs@i))>0); isrcs:isrcs,(,(pe[idxs@i;ctx])@0)]; if[((#(idxs@i))=0); isrcs:isrcs,(,"nul")]; i+:1]; rhs:pe[rest0;ctx]; if[((ts@0)@0)=`name; ctx:setvar[ctx;(ts@0)@1;$[rhsisfn[rest0;ctx];`fn;`val]]]; argstr:"`ax"; j:0; while[j<#isrcs; argstr:argstr,";(",(isrcs@j),")"; j+:1]; src:nul; low:(sok=1)&(~eff)&(((ts@0)@0)=`name)&((#isrcs)=1); if[low; fb:sx[("(";lhs;op;"setix[";lhs;";(`ax;@L@);@R@])")]; nat:sx[("$[0<#((";lhs;"[@L@]";op;"ixval[";lhs;";@R@]);1);";lhs;";0]")]; ct:sx[("$[ixnat[";lhs;";@L@;@R@];";nat;";";fb;"]")]; src:seqe[(rhs@0);(isrcs@0);ct]]; if[(nul~src)&eff; src:seqe[(rhs@0);sx[("(";argstr;")")];sx[("(";lhs;op;"setix[";lhs;";@L@;@R@])")]]]; if[(nul~src)&(~eff); src:sx[("(";lhs;op;"setix[";lhs;";(";argstr;");";(rhs@0);"])")]]; if[op~"::"; src:sx[("gvbump[";src;"]")]]; :((src; rhs@1))]}


dfnvecok:{[ts]if[1; n:#ts; ok:1; ow:0; pv:0; i:0; while[(i<n)&ok; t:ts@i; k:t@0; vst:0; ven:0; if[k=`num; vst:1; ven:1]; if[k=`spec; if[~((t@1)~`omega); ok:0]; if[ok; ow:1; vst:1; ven:1]]; if[k=`fn; if[nul~pmeta t@1; ok:0]]; if[k=`punct; if[~(((t@1)=`lp)|((t@1)=`rp)); ok:0]; if[(t@1)=`lp; vst:1]; if[(t@1)=`rp; ven:1]]; if[~((k=`num)|(k=`spec)|(k=`fn)|(k=`punct)); ok:0]; if[(ok=1)&(pv=1)&(vst=1); ok:0]; pv:ven; i+:1]; if[(ok=0)|(ow=0); :0]; c:mctx[1;.()]; c:setspec[c;`omega;"Vztmp"]; olddin:dfxin; dfxin::1; r:@[{pe[ts;c]};0;:]; dfxin::olddin; if[(r@0)=1; :0]; q:r@1; if[~((#(q@1))=0); :0]; src:q@0; if[(#ss[src;"ap1[fless;"])>0; :0]; if[(#ss[src;"ap1[fequal;"])>0; :0]; if[(#ss[src;"ap1[fgreater;"])>0; :0]; :(1)]}
pmeta:{[nm]if[1; r:nul; e:reg[nm]; if[~nul~e; if[((e[`k])~`fn)&(~(nul~e[`e])); if[(e[`e])=1; r:1]]]; :(r)]}
dfnlowpat:{[id]if[1; r:nul; if[(id<0)|(~(id<#dfninner)); :nul]; ts:dfninner@id; n:#ts; if[n=1; if[iskv[ts@0;`spec;`omega]; r:(`vecid;"")]]; if[n=2; t0:ts@0; t1:ts@1; if[((t0@0)=`fn)&iskv[t1;`spec;`omega]; nm:t0@1; if[~(nul~pmeta nm); p:reg[nm][`p]; if[~((p@0)~monoerr); pb:"f",$nm; r:(`vecm;pb;inlm[`$pb])]]]]; if[n=3; t0:ts@0; t1:ts@1; t2:ts@2; if[iskv[t0;`spec;`omega]; if[((t1@0)=`fn)&((t2@0)=`num); nm:t1@1; if[~(nul~pmeta nm); pb:"f",$nm; r:(`vecd;pb;inld[`$pb];0;ntok t2)]]]; if[((t0@0)=`num)&((t1@0)=`fn)&iskv[t2;`spec;`omega]; nm:t1@1; if[~(nul~pmeta nm); pb:"f",$nm; r:(`vecd;pb;inld[`$pb];1;ntok t0)]]]; if[nul~r; if[dfnvecok[ts]=1; r:(`vecdfn;id)]]; :(r)]}

numvecsrc:{[srcs]if[1; hasf:0; i:0; while[i<#srcs; s:srcs@i; if[("." in s)|("e" in s); hasf:1]; i+:1]; out:joins[" ";srcs]; if[hasf>0; o:kv 0#0; i:0; while[i<#srcs; s:srcs@i; if[~(("." in s)|("e" in s)); s:((-1)_s),".0"]; o:o,,s; i+:1]; out:joins[" ";o]]; :(out)]}
startsval:{[ts;ctx]if[1; t:ts@0; k:t@0; :($[(k=`num);1; $[(k=`str);1; $[(k=`quad); qstartsval[ts]; $[(k=`name); $[isfname[t@1;ctx];0;1]; $[(isp[t;`lp]); $[isparenfn[ts;ctx];0;1]; $[(k=`spec); ((iskv[t;`spec;`zilde])|(iskv[t;`spec;`alpha])|(iskv[t;`spec;`omega])); 0]]]]]])]}
isminint:{[s]if[1; zs:$[((4:s)=3); ,s; s]; bs:ic zs; n:#bs; neg:0; i:0; if[n>0; if[(bs@0)=45; neg:1; i:1]]; go:1; while[(i<n)&go; if[(bs@i)=48; i+:1]; if[i<n; if[~((bs@i)=48); go:0]]]; if[neg=0; :0]; if[((n-i)=19); :(ci bs@(i+!19))~"9223372036854775808"]; :(0)]}
ntok:{[t]if[1; v:t@1; t4:4:v; s:t@2; :($[((t4=2)|(t4=9)); $[((s@0)="."); "0",s; $[((s@0)="-")&(((#s)>1)&((s@1)=".")); "-0",1_s; s]]; ((t4=1)|(t4=8)); $[(isminint s); "0Nj"; s,"j"]; s])]}

/ ---------- production dynamic name-class dispatch ----------
dynlocals:{[ts]if[1;o:kv 0#0; d:0; i:0; n:#ts; while[i<n; t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; if[d>0; d-:1]]; if[(d=0)&((t@0)=`name); j:i+1; isas:0; while[j<n; pj:ts@j; if[(isp[pj;`rp])|(isp[pj;`rb])|(isp[pj;`rc]); j+:1]; if[~((isp[pj;`rp])|(isp[pj;`rb])|(isp[pj;`rc])); if[isp[pj;`assign]; isas:1]; j:n]]; if[isas=1; nm:t@1; hit:0; q:0; while[(q<#o)&(hit=0); if[(o@q)~nm; hit:1]; q+:1]; if[hit=0; o:o,,nm]]]; i+:1]; :(o)]}
dyncand:{[ts;ctx]if[1;o:kv 0#0; lcs:dynlocals ts; d:0; i:0; n:#ts;while[i<n; t:ts@i;if[isp[t;`lc]; d+:1];if[isp[t;`rc]; if[d>0; d-:1]];if[(d=0)&((t@0)=`name);kd:vkind[ctx;t@1];if[(kd=`glob)|(kd=`dyn);nm:t@1; isl:0; q:0; while[(q<#lcs)&(isl=0); if[(lcs@q)~nm; isl:1]; q+:1]; if[isl=0; qn:men nm; hit:0; j:0;while[(j<#o)&(hit=0); if[(o@j)~qn; hit:1]; j+:1];if[hit=0; o:o,,qn]]]];i+:1];:(o)]}
rhsfnlike:{[ts;ctx]if[1;n:#ts;if[n=0;:0];ok:1;i:0;while[(i<n)&ok;t:ts@i;k:t@0;if[k=`name;kd:vkind[ctx;t@1];if[kd=`val;ok:0]];if[k=`num;ok:0];if[k=`str;ok:0];if[k=`quad;ok:0];if[k=`spec;if[~((iskv[t;`spec;`alphaop])|(iskv[t;`spec;`omegaop])|(iskv[t;`spec;`nabla])|(iskv[t;`spec;`nablaop]));ok:0]];if[k=`punct;if[(~isp[t;`lp])&(~isp[t;`rp]);ok:0]];i+:1];:(ok)]}
dynactcls:{[qn]if[1; if[lkgop[qn]; gv:lkgv[qn]; if[((4:gv)=0)&((#gv)>2)&((gv@2)=2); :3]; :2]; :($[lkg[qn];1;0])]}
dynmkey:{[map]if[1; ks:!map; if[(#ks)=0; :"base"]; ords:<ks; o:""; i:0; n:#ks; while[i<n; k:ks@(ords@i); c:map[k]; ac:dyncact[k]; if[~(c~ac); o:o,($k),":",($c),";"]; i+:1]; :(o)]}
dyncall:{[ts;ctx;map;st]if[1;dfx::map; oldin:dfxin; dfxin::1; oldipx:inpex; sst::st[`sst]; rootstmt::st[`root]; stmtix::st[`stix]; zlastdfn::st[`zlast]; cdid::st[`cdid]; valmode::st[`vm]; dfl::st[`dfl];r:@[{[a] pe1[a@0;a@1]};(ts;ctx);:];sout:sst; zlastdfn::st[`zlast]; cdid::st[`cdid]; valmode::st[`vm]; dfl::st[`dfl];sst::st[`sst];dfxin::oldin;inpex::oldipx;dfnrestore[st[`dn]];:(r;sout)]}
dynerrsrc:{[er] z:$[((4:er)=3); er; $er]; :sx[("'";(escs z))]}
dyncanon:{[rr;baserest]if[1;r:rr@0;if[(r@0)=1; :dynerrsrc[r@1]];sr:r@1;if[~((sr@1)~baserest); :dynerrsrc["SYNTAX ERROR"]];:(sr@0)]}
dynlookup:{[key]if[1; i:0; n:#dynck; r:nul; while[i<n; if[(dynck@i)~key; r:dyncv@i; i:n]; i+:1]; :(r)]}
dynstore:{[key;vv]if[1; dynck::dynck,,key; dyncv::dyncv,,vv; :0]}
dynleaf:{[ts;ctx;map;st;baserest]if[1; key:dynmkey[map]; v:dynlookup[key]; if[~(nul~v); :v]; src:dyncanon[dyncall[ts;ctx;map;st];baserest]; dynstore[key;src]; :src]}
dynmkbranch2:{[qn;a0;a1]if[1; if[a0~a1; :a0]; :sx[("$[isfn[";qn;"];(";a1;");(";a0;")]")]]}
dynmkbranch:{[qn;a0;a1;a2;a3]if[1; if[((a0~a1)&(a0~a2)&(a0~a3)); :a0]; if[(a0~a2)&(a0~a3)&~(a0~a1); :sx[("$[isfn[";qn;"];(";a1;");(";a0;")]")]]; if[(a1~a2)&(a1~a3)&~(a1~a0); :sx[("$[isfn[";qn;"];(";a1;");(";a0;")]")]]; if[(a0~a1)&(a2~a3)&~(a0~a2); :sx[("$[isopv[";qn;"];(";a2;");(";a0;")]")]]; :sx[("$[(gcls[";qn;"])=0;(";a0;");$[(gcls[";qn;"])=1;(";a1;");$[(gcls[";qn;"])=2;(";a2;");(";a3;")]]]")]]}
dynsel:{[ts;ctx;qns;qcs;idx;map;st;baserest]if[1; if[idx=#qns; :(dynleaf[ts;ctx;map;st;baserest])]; qn:qns@idx; cs:qcs@idx; if[(#cs)=2; m2:map; m2[`$qn]:cs@0; a0:dynsel[ts;ctx;qns;qcs;idx+1;m2;st;baserest]; m2:map; m2[`$qn]:cs@1; a1:dynsel[ts;ctx;qns;qcs;idx+1;m2;st;baserest]; :(dynmkbranch2[qn;a0;a1])]; m2:map; m2[`$qn]:0; a0:dynsel[ts;ctx;qns;qcs;idx+1;m2;st;baserest]; m2:map; m2[`$qn]:1; a1:dynsel[ts;ctx;qns;qcs;idx+1;m2;st;baserest]; m2:map; m2[`$qn]:2; a2:dynsel[ts;ctx;qns;qcs;idx+1;m2;st;baserest]; m2:map; m2[`$qn]:3; a3:dynsel[ts;ctx;qns;qcs;idx+1;m2;st;baserest]; :(dynmkbranch[qn;a0;a1;a2;a3])]}
pedyn:{[ts;ctx]if[1; oldck:dynck; oldcv:dyncv; oldact:dyncact; oldlog:dfxlogon; oldop:dfoplog; st:.();st[`sst]:sst; st[`root]:rootstmt; st[`stix]:stmtix; st[`asg]:asgseq; st[`zlast]:zlastdfn; st[`cdid]:cdid; st[`vm]:valmode; st[`dfl]:dfl; st[`dn]:#dfninner; dfoplog::.(); dfxlogon::1; barr:dyncall[ts;ctx;.();st]; dfxlogon::0; r0:barr@0; if[(r0@0)=1; dfx::.(); dfxlogon::oldlog; dfoplog::oldop; dynck::oldck; dyncv::oldcv; dyncact::oldact; sst::st[`sst]; ' (r0@1)]; basesr:r0@1; baserest:basesr@1; basekey:basesr@0; basesst:barr@1; lks:dyncand[ts;ctx]; act:.(); i:0; while[i<#lks; act[`$(lks@i)]:dynactcls[lks@i]; i+:1]; dyncact::act; dynck::(); dynck::dynck,,"base"; dyncv::(); dyncv::dyncv,,basekey; sens:kv 0#0; senscs:(); i:0; while[i<#lks; qn:lks@i; if[(#qn)>0; ac:dyncact[`$qn]; cs:$[~(nul~dfoplog[`$qn]); 0 1 2 3; 0 1]; sc:0; j:0; while[j<#cs; c:cs@j; if[~(c~(dyncact[`$qn])); m:.(); m[`$qn]:c; vsrc:dynleaf[ts;ctx;m;st;baserest]; if[~(vsrc~basekey); sc:1]]; j+:1]; if[sc=1; hit:0; t:0; while[(t<#sens)&(hit=0); if[(sens@t)~qn; hit:1]; t+:1]; if[hit=0; sens:sens,,qn; senscs:senscs,,cs]]]; i+:1]; if[(#sens)=0; dfx::.(); dfxlogon::oldlog; dfoplog::oldop; dynck::oldck; dyncv::oldcv; dyncact::oldact; sst::basesst; :(basekey;baserest)]; src:dynsel[ts;ctx;sens;senscs;0;.();st;baserest]; dfx::.(); dfxlogon::oldlog; dfoplog::oldop; dynck::oldck; dyncv::oldcv; dyncact::oldact; sst::basesst; :(src;baserest)]}
pe:{[ts;ctx]if[1; if[(gdbg=0)&(dfxin=0); :pedyn[ts;ctx]]; :pe1[ts;ctx]]}
pe1:{[ts;ctx]if[1; n:#zp; root:rootstmt; rootstmt::0; stmtix::0; r:@[{[a] pez[a@0;a@1;a@2;a@3]};(ts;ctx;root;n);:]; if[(r@0)=1; ztrunc n; ' (r@1)]; :(r@1)]}
pez:{[ts;ctx;root;n]if[1; q:pex[ts;ctx;root]; zlow n; s:zemit[q@0]; ztrunc n; :((s;q@1))]}
zpair:{[w] (znew[`raw;w@0;0#0;0];w@1)}
pex:{[ts;ctx;root]if[1; if[(#ts)=0; '"SYNTAX ERROR"]; if[((#ts)>1)&(((ts@0)@0)=`fn); nm:(ts@0)@1; if[nm=`display; w:dspwrap[ts;ctx;root]; if[~(nul~w); :zpair w]]; if[(root=1)&(nm=`left); w:hidewrap[ts;ctx]; if[~(nul~w); :zpair w]]; if[(root=1)&(nm=`execute); w:execwrap[ts;ctx]; if[~(nul~w); :zpair w]]]; if[assignstart[ts;ctx]; oldipx:inpex; inpex::oldipx+1; r:zpair[passignany[ts;ctx]]; inpex::oldipx; :r]; :($[fnstart[ts;ctx]; pefn[ts;ctx]; peval[ts;ctx]])]}
isparenfn:{[ts;ctx]if[1; r:0; if[isp[ts@0;`lp]; br:blk[ts;`lp;`rp]; inner:br@0; n:#zp; rr:@[{[a] ptrain[a@0;a@1]};(inner;ctx);:]; ztrunc n; if[(rr@0)=0; q:rr@1; r:0=#(q@1)]]; :(r)]}
fparse:{[ft;ctx]if[1; n:#ft; if[n=0; :nul]; allname:1; j:0; while[j<n; if[~((((ft@j)@0)=`name)); allname:0]; j+:1]; if[allname=1; :nul]; nb:#zp; r:@[{[a] pfn[a@0;a@1]};(ft;ctx);:]; if[(r@0)=1; ztrunc nb; :nul]; q:r@1; if[~((#(q@1))=0); ztrunc nb; :nul]; zlow nb; s:zemit[q@0]; ztrunc nb; :(s)]}
pseq1:{[ts;ctx]if[1; nb:#zp; r:@[{[a] ptrain[a@0;a@1]};(ts;ctx);:]; if[(r@0)=1; ztrunc nb; :nul]; q:r@1; if[~((0=#(q@1))); ztrunc nb; :nul]; id:q@0; if[(zk@id)=`bap; ztrunc nb; :nul]; zlow nb; s:zemit[id]; ztrunc nb; :((s;kv 0#0))]}

/ ---------- expressions ----------
pefn:{[ts;ctx]if[1; pr:ptrainpref[ts;ctx]; fs:pr@0; rest:pr@1; ftoks:((#ts)-(#rest))#ts; he:hasasg ftoks; f:$[(#fs)=1; fs@0; znew[`train;"";fs;0]]; if[(#rest)=0; :(f;rest)]; e:pex[rest;ctx;0]; es:e@0; er:e@1; if[((#fs)=1)&(zself f); :(znew[`zzm;"";,es;0];er)]; if[he; :(znew[`eap1;"";(f,es);1];er)]; if[(#fs)>1; :(znew[`tap1;"";(f,es);0];er)]; :((znew[`ap1;"";(f,es);0];er))]}
pbindl:{[v;le;rest;ctx]if[1; r2:pfoperand[rest;ctx]; rest2:r2@1; ftoks:((#rest)-(#rest2))#rest; be:le|hasasg[ftoks]; bs:nul; if[be=1; bs:znew[`seq;"opbindl[@R@;@L@]";((r2@0),v);1]]; if[be=0; bs:znew[`bindl;"";((r2@0),v);0]]; if[(#rest2)=0; :(bs;rest2)]; e:pex[rest2;ctx;0]; hef:be|hasasg[rest]; if[hef=1; :(znew[`eap1;"";(bs,e@0);1];e@1)]; :((znew[`ap1;"";(bs,e@0);0];e@1))]}
peval:{[ts;ctx]if[1; r:pval[ts;ctx]; v:r@0; rest:r@1; lts:((#ts)-(#rest))#ts; le:hasasg lts; if[(#rest)=0; :(v;rest)]; t:rest@0; if[iskv[t;`op;`jot]; if[((#rest)>1)&iskv[rest@1;`op;`dot]; fo:pfoperand[2_rest;ctx]; rts:fo@1; ftoks:((#rest)-(#rts))#rest; e:pex[rts;ctx;0]; frs:znew[`outer;"";,fo@0;0]; ef:le|hasasg[rts]|hasasg[ftoks]; nd:znew[`ap2;"";(frs,v,e@0);0]; if[ef=1; nd:znew[`eap2;"";(frs,v,e@0);1]]; :(nd;e@1)]; if[((#rest)>1)&fnstart[1_rest;ctx]; :pbindl[v;le;1_rest;ctx]]]; if[(t@0)=`op; if[iskv[t;`op;`at]; r2:pfoperand[1_rest;ctx]; rts:r2@1; gtoks:((#(1_rest))-(#rts))#(1_rest); be:le|hasasg[gtoks]; base:znew[`at;"";(v,r2@0);0]; if[be=1; base:znew[`seq;"(opat[@L@;@R@])";((r2@0),v);1]]; pr:pfnops[base;rts;ctx]; base:pr@0; rest2:pr@1; if[(#rest2)=0; :(base;rest2)]; e:pex[rest2;ctx;0]; nd:znew[`ap1;"";(base,e@0);0]; if[be=1; nd:znew[`eap1;"";(base,e@0);1]]; :(nd;e@1)]]; if[(t@0)=`op; opv:t@1; h:opdy[opv]; if[nul~h; h:""]; if[~(h~""); cm:0; if[((#rest)>1); if[iskv[rest@1;`op;`commute]; cm:1]]; rts:$[cm=1; 2_rest; 1_rest]; e:pex[rts;ctx;0]; ef:le|hasasg[rts]; id:znew[`dycall;h;(v,e@0);ef]; zseti[id;cm]; :(id;e@1)]; if[h~""; '"SYNTAX ERROR"]]; if[fnstart[rest;ctx]; fr:pfn[rest;ctx]; rts:fr@1; k0:(rest@0)@0; if[((#rts)=0)&~((k0=`fn)|(k0=`op)); :(zfnstrand[v;fr@0];rts)]; ftoks:((#rest)-(#rts))#rest; e:pex[rts;ctx;0]; es:e@0; ef:le|hasasg[rts]|hasasg[ftoks]; f:fr@0; if[zself f; nd:znew[`zzd;"";(v,es);0]; if[ef=1; nd:znew[`eap2;"";(f,v,es);1]]; :(nd;e@1)]; nd:znew[`ap2;"";(f,v,es);0]; if[ef=1; nd:znew[`eap2;"";(f,v,es);1]]; :(nd;e@1)]; :('"SYNTAX ERROR")]}

/ ---------- values ----------
pval:{[ts;ctx]if[1; r:pprim[ts;ctx]; srcs:,(r@0); rest:r@1; allnum:(((ts@0)@0)=`num); go:1; while[(go)&((#rest)>0); isval:startsval[rest;ctx]; if[isval; if[~(((rest@0)@0)=`num); allnum:0]; r2:pprim[rest;ctx]; srcs:srcs,r2@0; rest:r2@1]; if[~isval; go:0]]; if[(#srcs)=1; :(srcs@0;rest)]; if[isp[ts@0;`lp]; if[(#srcs)=2; :(znew[`papp1;"";((srcs@0),(srcs@1));0];rest)]; :(znew[`pappn;"";srcs;0];rest)]; if[allnum; :(znew[`numv;"";srcs;0];rest)]; :((znew[`strand;"";srcs;0];rest))]}
/ A dfn or named function with no argument, written after a value, is a strand item.
zfnstrand:{[v;f]if[1; k:zk@v; :($[(k=`strand)|(k=`numv); znew[`strand;"";(zc@v),f;0]; znew[`strand;"";(v,f);0]])]}
pixpost:{[src;rest;ctx]if[1; go:1; while[(go)&((#rest)>0); if[isp[rest@0;`lb]; br:blk[rest;`lb;`rb]; parts:splitby[br@0;`semi]; ids:0#0; j:0; while[j<#parts; if[((#(parts@j))>0); e:pex[parts@j;ctx;0]; ids:ids,e@0]; if[((#(parts@j))=0); ids:ids,zraw["nul"]]; j+:1]; src:znew[`ix;"";(,src),ids;0]; rest:br@1]; if[(#rest)=0; go:0]; if[(#rest)>0; if[~isp[rest@0;`lb]; go:0]]]; :((src;rest))]}
pprim:{[ts;ctx]if[1; t:ts@0; k:t@0; v:t@1; r:nul; if[k=`num; r:(zraw[ntok t];1_ts)]; if[k=`str; r:(zraw[escs v];1_ts)]; if[k=`name; r:(zraw[men v];1_ts)]; if[k=`quad; r:(zraw[qsrc v];1_ts)]; if[iskv[t;`spec;`zilde]; r:(zraw["emp"];1_ts)]; if[iskv[t;`spec;`alpha]; r:(zraw[getspec[ctx;`alpha]];1_ts)]; if[iskv[t;`spec;`omega]; r:(zraw[getspec[ctx;`omega]];1_ts)]; if[isp[t;`lp]; r:pparenv[ts;ctx]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; :(pixpost[r@0;r@1;ctx])]}
pparenv:{[ts;ctx]if[1; br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; e:pex[inner;ctx;0]; :($[(#(e@1))=0; (znew[`par;"";,e@0;0];rest); '"SYNTAX ERROR"])]}

/ ---------- functions ----------
trainarr:0
ptrainpref:{[ts;ctx]if[1; fs:0#0; r:pfn[ts;ctx]; fs:fs,r@0; rest:r@1; go:1; while[(go)&((#rest)>0); isf:fnstart[rest;ctx]; if[isf; r2:pfn[rest;ctx]; fs:fs,r2@0; rest:r2@1]; if[~isf; took:0; if[trainarr=1; if[startsval[rest;ctx]; pv:pval[rest;ctx]; if[((#(pv@1))>0); if[fnstart[pv@1;ctx]; fs:fs,znew[`cfnp;"";,pv@0;0]; rest:pv@1; took:1]]]]; if[took=0; go:0]]]; :((fs;rest))]}
ptrainv:{[ts;ctx]if[1; pv:pval[ts;ctx]; asrc:pv@0; rest0:pv@1; fs:0#0; rest:rest0; done:0; if[(#rest0)>1; if[iskv[rest0@0;`op;`jot]; if[~iskv[rest0@1;`op;`dot]; if[fnstart[1_rest0;ctx]; r2:pfoperand[1_rest0;ctx]; fs:,znew[`bindl;"";((r2@0),asrc);0]; rest:r2@1; if[(#rest)>0; if[fnstart[rest;ctx]; r3:ptrainpref[rest;ctx]; fs:fs,r3@0; rest:r3@1]]; done:1]]]]; if[done=0; if[((#rest0)>0)&iskv[rest0@0;`op;`at]; r2:pfoperand[1_rest0;ctx]; fs:,znew[`at;"";(asrc,r2@0);0]; rest:r2@1; if[(#rest)>0; if[fnstart[rest;ctx]; r3:ptrainpref[rest;ctx]; fs:fs,r3@0; rest:r3@1]]; done:1]]; if[done=0; if[~fnstart[rest0;ctx]; '"SYNTAX ERROR"]; r2:ptrainpref[rest0;ctx]; f2:r2@0; fs:(,znew[`cfn;"";,asrc;0]),f2; rest:r2@1; if[~((#f2)=2); '"SYNTAX ERROR"]]; :((fs;rest))]}
ptrain0:{[ts;ctx]if[1; fs:0#0; rest:ts; if[fnstart[ts;ctx]; r:ptrainpref[ts;ctx]; fs:r@0; rest:r@1]; if[~fnstart[ts;ctx]; r:ptrainv[ts;ctx]; fs:r@0; rest:r@1]; :($[(#fs)=1; (fs@0;rest); (znew[`train;"";fs;0];rest)])]}
ptrain:{[ts;ctx]if[1; old:trainarr; trainarr::1; r:@[{ptrain0[x@0;x@1]};(ts;ctx);:]; trainarr::old; :($[(r@0)=1; ' (r@1); r@1])]}
pfn:{[ts;ctx]if[1; r:pfnbase[ts;ctx]; :(pfnops[r@0;r@1;ctx])]}
pfnbase:{[ts;ctx]if[1; t:ts@0; k:t@0; v:t@1; r:nul; if[k=`fn; r:(znew[`prim;"f",$v;0#0;0];1_ts)]; if[k=`op; bv:opbare[t@1]; if[~(nul~bv); r:(zraw[bv];1_ts)]]; if[iskv[t;`spec;`nabla]; r:(znew[`self;getspec[ctx;`nabla];0#0;0];1_ts)]; if[iskv[t;`spec;`alphaop]; r:(zraw["f"];1_ts)]; if[iskv[t;`spec;`omegaop]; r:(zraw["g"];1_ts)]; if[iskv[t;`spec;`nablaop]; r:(zraw["oop"];1_ts)]; if[iskv[t;`op;`jot]; if[((#ts)>1); if[iskv[ts@1;`op;`dot]; r:obase[ts;ctx]]]]; if[k=`name; if[isfname[v;ctx]; r:(zraw[men v];1_ts)]]; if[k=`quad; if[lkg[qlnm v]; r:(zraw[qsrc v];1_ts)]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[isp[t;`lp]; r:pfparen[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; :(r)]}
obase:{[ts;ctx]if[1; r2:pfoperand[2_ts;ctx]; :((znew[`outer;"";,r2@0;0];r2@1))]}
pfparen:{[ts;ctx]if[1; br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; r:ptrain[inner;ctx]; :($[(#(r@1))=0; (r@0;rest); '"SYNTAX ERROR"])]}
pfnops:{[base;rest;ctx]if[1; go:1; while[(go)&((#rest)>0); t:rest@0; k:t@0; done:0; if[(~done)&(k=`op); oe:opreg[t@1]; if[~(nul~oe); om:oe[`m]; oc:oe[`c]; if[om~`post; base:znew[`post;oc;,base;0]; rest:1_rest; done:1]; if[om~`arg; r2:pfopr[1_rest;ctx]; base:znew[`argop;oc;(base,r2@0);0]; rest:r2@1; done:1]; if[om~`jot; if[(#rest)>1; if[fnstart[1_rest;ctx]; r2:pfoperand[1_rest;ctx]; base:znew[`compose;"";(base,r2@0);0]; rest:r2@1; done:1]; if[~done; if[~iskv[rest@1;`op;`dot]; r2:poprim[1_rest;ctx]; base:znew[`bindr;"";(base,r2@0);0]; rest:r2@1; done:1]]]; if[~done; '"SYNTAX ERROR"]; done:1]]]; if[(~done)&isp[t;`lc]&(isdop[rest;ctx]); opd:blk[rest;`lc;`rc]; dy:scanhas[opd@0;`omegaop]; dopsrc:dfnmake[opd@0;ctx;1]; ds:zraw dopsrc; if[dy; r2:pfoperand[opd@1;ctx]; base:znew[`dop;"";(ds,base,r2@0);0]; rest:r2@1]; if[~dy; base:znew[`dop;"nopair";(ds,base);0]; rest:opd@1]; done:1]; if[(~done)&(k=`name); opqn:men t@1; if[lkgop[opqn]; fc:$[gdbg=0; dfxcls[opqn]; -1]; dar:$[fc=2;1; $[fc=3;2; {[q] gv:lkgv[q]; $[((4:gv)=0)&((#gv)>2); gv@2; 2]}[opqn]]]; if[dar=2; r2:pfoperand[1_rest;ctx]; base:znew[`dop;"";(zraw[opqn],base,r2@0);0]; rest:r2@1]; if[dar=1; base:znew[`dop;"nopair";(zraw[opqn],base);0]; rest:1_rest]; done:1]]; if[(~done)&isp[t;`lb]; br:blk[rest;`lb;`rb]; rest2:br@1; if[(#rest2)=0; base:zbap[base;br@0;ctx]; rest:rest2; done:1]; if[(#rest2)>0; ax:paxis[br@0;ctx]; base:znew[`axis;"";(base,ax);0]; rest:rest2; done:1]]; if[~done; go:0]]; :((base;rest))]}
isdop:{[ts;ctx]if[1; r:0; if[((#ts)>0); if[isp[ts@0;`lc]; br:blk[ts;`lc;`rc]; r:scanhas[br@0;`alphaop]|scanhas[br@0;`omegaop]]]; :(r)]}
poprim:{[ts;ctx] $[((ts@0)@0)=`num; pnums[ts;ctx]; pprim[ts;ctx]]}
pnums:{[ts;ctx]if[1; srcs:0#0; rest:ts; go:1; while[(go)&((#rest)>0); t:rest@0; if[(t@0)=`num; srcs:srcs,zraw[ntok t]; rest:1_rest]; if[~((t@0)=`num); go:0]]; :($[((#srcs)=1); (srcs@0;rest); (znew[`strand;"";srcs;0];rest)])]}
pfoperand:{[ts;ctx]if[1; $[(#ts)=0; '"SYNTAX ERROR"; 0]; :($[fnstart[ts;ctx]; pfn[ts;ctx]; poprim[ts;ctx]])]}
pfopr:{[ts;ctx]if[1; $[(#ts)=0; '"SYNTAX ERROR"; 0]; :($[fnstart[ts;ctx]; pfnbase[ts;ctx]; poprim[ts;ctx]])]}
zbap:{[base;inner;ctx]if[1; parts:splitby[inner;`semi]; srcs:0#0; i:0; while[i<#parts; e:pex[parts@i;ctx;0]; srcs:srcs,e@0; i+:1]; :(znew[`bap;"";(,base),srcs;0])]}
paxis:{[inner;ctx]if[1; e:pex[inner;ctx;0]; :(e@0)]}
pdfnpair:{[ts;ctx]if[1; br:blk[ts;`lc;`rc]; inner:br@0; rest:br@1; top:$[dfl=0;1;0]; isop:(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]); src:dfnmake[inner;ctx;0]; zid:-1; if[(top=1)&(isop=0)&(valmode=0); zid:zlastdfn]; id:znew[`dfn;sx[("(";src;")")];0#0;0]; zi::@[zi;id;:;zid]; :((id;rest))]}

fnumtxt:{[s]if[1; s:$[((4:s)=3); ,s; s]; :($[((#s)>0)&((ic s@0)=45); "¯",1_s; s])]}
tokstr:{[t]if[1; k:t@0; v:t@1; r:""; if[k=`num; r:fnumtxt[t@2]]; if[k=`str; r:"'",(ssr[cvec v;"'";"''"]),"'"]; if[k=`name; r:cvec v]; if[k=`quad; r:"⎕",cvec v]; if[(k=`fn)|(k=`op)|(k=`spec)|(k=`punct); r:dfnglyph[v]; if[nul~r; r:$v]]; :(r)]}
wordt:{[t]if[1; k:t@0; :((k=`num)|(k=`str)|(k=`name)|(k=`quad))]}
dfntxt:{[id]if[1; ts:dfninner@id; n:#ts; o:""; prev:nul; i:0; while[i<n; t:ts@i; s:tokstr t; if[~(nul~prev); if[(wordt prev)&wordt t; o:o," "]; if[(prev@0)=`punct; if[(prev@1)=`diamond; o:o," "]]; if[(t@0)=`punct; if[(t@1)=`diamond; o:o," "]]]; o:o,s; prev:t; i+:1]; :("{",o,"}")]}
cltxt:{[ts]if[1; n:#ts; o:""; prev:nul; i:0; while[i<n; t:ts@i; s:tokstr t; if[~(nul~prev); if[(wordt prev)&wordt t; o:o," "]; if[(prev@0)=`punct; if[(prev@1)=`diamond; o:o," "]]; if[(t@0)=`punct; if[(t@1)=`diamond; o:o," "]]]; o:o,s; prev:t; i+:1]; :(o)]}
fnidscan:{[src;m]if[1; p:ss[src;m]; if[((#p)=0); :-1]; bs:ic src; i:(p@0)+#m; n:#bs; v:0; go:1; while[(i<n)&go; b:bs@i; if[(b>47)&(b<58); v:(v*10)+(b-48); i+:1]; if[~((b>47)&(b<58)); go:0]]; :(v)]}
/ tag >= 0 is the dfn id. tag <= -2 marks a nested wrapper (id = -2-tag)
/ whose body closes over outer locals and must run inside that wrapper.
isinta:{[x]if[1; t:4:x; :((t=1)|(t=8))]}
dfntag:{[x]if[1; h:0; n:-1; if[isfn x; if[(#x)>2; if[isinta x@2; h:1; n:x@2]]]; if[h=0; if[((4:x)=0)&((#x)>3); if[((x@0)~`dop); if[isinta x@3; h:1; n:x@3]]]]; :(n)]}
fnidof:{[x]if[1; n:dfntag x; :($[~(n<0); n; $[n<(-1); (-2)-n; -1]])]}
fncap:{[x] (dfntag x)<(-1)}

/ ---------- dfn compilation ----------
scanhas:{[ts;sym]if[1; d:0; i:0; n:#ts; hit:0; while[i<n; t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; d-:1]; if[d=0; if[(t@0)=`spec; if[(t@1)=sym; hit:1]]]; i+:1]; :(hit)]}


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
dfnwarnseen:{[id]if[1; i:0; r:0; while[i<#dfnwarnids; if[(dfnwarnids@i)=id; r:1]; i+:1]; :(r)]}
dfnwarn:{[]if[1;
  if[~(nul~getenv "GKAPL_NOWARN_DFN"); :0];
  if[dfnwarnseen[cdid]=1; :0];
  dfnwarnids::dfnwarnids,,cdid;
  senderr (($[gdbg; erloc; ""]),"warning: unreachable dfn clause after committing expression; assign side effects to a temporary (e.g. z←⎕sleep 100); set GKAPL_NOWARN_DFN=1 to silence");
  :(0)]}
cdid:0
mkcl:{[i] sx[("elcur::";($(((cdid+1)*10000)+(i+1))))]}
outerframes:{[]if[1; o:(); i:0; while[i<#sst; fr:sst@i; if[(fr@0)=0; o:o,,(fr@0;fr@1)]; i+:1]; :(o)]}
dfnreg:{[inner;ctx;isop;ar]if[1; id:#dfninner; dfninner::dfninner,,inner; dfnctx::dfnctx,,ctx; dfnisop::dfnisop,,isop; dfnar::dfnar,,ar; dfnep::dfnep,,-1j; dfnval::dfnval,,nul; dfnouter::dfnouter,,outerframes[]; dfnsrc::dfnsrc,,nul; :(id)]}
dfnrestore:{[n]if[1; dfninner::n#dfninner; dfnctx::n#dfnctx; dfnisop::n#dfnisop; dfnar::n#dfnar; dfnep::n#dfnep; dfnval::n#dfnval; dfnouter::n#dfnouter; dfnsrc::n#dfnsrc; :(1)]}
dfnsrcgen:{[id]if[1; old:cdid; cdid::id; r:@[{pdfnstart[dfninner@id;dfnctx@id;0]};0;:]; cdid::old; if[(r@0)=1; ' (r@1)]; :(r@1)]}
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
dfnmake:{[inner;ctx;op]if[1;
  isop:$[(op=1)|(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]);1;0];
  ar:$[scanhas[inner;`omegaop];2;1];
  id:dfnreg[inner;ctx;isop;ar];
  if[gdbg=0;
    olddfx:dfx; olddin:dfxin;
    dfx::.(); dfxin::0;
    oldvm:valmode; valmode::0;
    oldta:trainarr; trainarr::0;
    oldrt:rootstmt; rootstmt::0;
    oldstx:stmtix; stmtix::0;
    oldcd:cdid; cdid::id;
    r:@[{pdfnstart[dfninner@id;dfnctx@id;0]};0;:];
    cdid::oldcd; stmtix::oldstx; rootstmt::oldrt; trainarr::oldta; valmode::oldvm; dfx::olddfx; dfxin::olddin;
    if[(r@0)=1; dfnrestore[id+1]; ' (r@1)];
    zlastdfn::id;
    src:sx[("(";(r@1);")")];
    dfnval::@[dfnval;id;:;src];
    :src];
  oldvm:valmode; valmode::1;
  r:@[{dfnsrcgen[x]};id;:];
  valmode::oldvm;
  dfnrestore[id+1];
  if[(r@0)=1; ' (r@1)];
  zlastdfn::id;
  if[valmode=1; :"0j"];
  tag:$[dfl=0; $id; $((-2)-id)];
  if[dfl=0;
    if[isop; :sx[("(`dop;{[f;g] dfndopcall[";($id);";f;g]};";($ar);";";tag;")")]];
    :sx[("({[x] dfncallm[";($id);";x]};{[x;y] dfncalld[";($id);";x;y]};";tag;")")]];
  if[isop; :sx[("(`dop;{[f;g] zzov:elcur; zzpf:frpush[zzov]; zzds:dfnsrcon[";($id);"]; zzdf:. zzds; zzrv:(zzdf@1)[f;g]; zzpf:frpop[]; elcur::zzov; zzrv};";($ar);";";tag;")")]];
  :(sx[("({[x] zzov:elcur; zzpf:frpush[zzov]; zzds:dfnsrcon[";($id);"]; zzdf:. zzds; zzrv:(zzdf@0)[x]; zzpf:frpop[]; elcur::zzov; zzrv};{[x;y] zzov:elcur; zzpf:frpush[zzov]; zzds:dfnsrcon[";($id);"]; zzdf:. zzds; zzrv:(zzdf@1)[x;y]; zzpf:frpop[]; elcur::zzov; zzrv};";tag;")")])]}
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
pdfnstart:{[inner;ctx;op]if[1; scopush[0]; dfl::dfl+1; r:@[{pdfncore[inner;ctx;op]};0;:]; dfl::dfl-1; scopop[]; :($[((r@0)=1); ' (r@1); r@1])]}
pdfncore:{[inner;ctx;op] $[op=1; pdfndop[inner;ctx]; $[(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]); pdfndop[inner;ctx]; pdfndplain[inner;ctx]]]}

pdfndplain:{[inner;ctx]if[1; if[valmode=1; cdd:setspec[ctx;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; cdd:setspec[cdd;`nabla;"zzself"]; pdfnbody[inner;cdd;1]; :""]; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; cdm:setspec[ctx;`omega;"x"]; cdd:setspec[ctx;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; cdd:setspec[cdd;`nabla;"zzself"]; cdm:setspec[cdm;`nabla;"zzself"]; mbody:$[(halpha)&(~had); sx[("'";escs "VALUE ERROR")]; pdfnbody[inner;cdm;0]]; dbody:pdfnbody[inner;cdd;1]; msrc:sx[("{[x]";mbody;"}")]; dsrc:sx[("{[x;y]";dbody;"}")]; :($[hnabla; sx[("({zzm0:";msrc;"; zzd0:";dsrc;"; zzm:{[x] zzov:elcur; zzpf:frpush[zzov]; zzrv:zzm0[x]; zzpf:frpop[]; elcur::zzov; zzrv}; zzd:{[x;y] zzov:elcur; zzpf:frpush[zzov]; zzrv:zzd0[x;y]; zzpf:frpop[]; elcur::zzov; zzrv}; zzself:(zzm;zzd); zzself} 0)")]; sx[("(";msrc;";";dsrc;")")]])]}

pdfndop:{[inner;ctx]if[1; if[valmode=1; base:setspec[ctx;`alphaop;"f"]; base:setspec[base;`omegaop;"g"]; base:setspec[base;`nabla;"self"]; base:setspec[base;`omega;"y"]; base:setspec[base;`alpha;"x"]; pdfnbody[inner;base;1]; :""]; ar:1+$[scanhas[inner;`omegaop];1;0]; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; base:setspec[ctx;`alphaop;"f"]; base:setspec[base;`omegaop;"g"]; base:setspec[base;`nabla;"self"]; cdm:setspec[base;`omega;"x"]; cdd:setspec[base;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; mbody:$[(halpha)&(~had); sx[("'";escs "VALUE ERROR")]; pdfnbody[inner;cdm;0]]; dbody:pdfnbody[inner;cdd;1]; msrc:sx[("{[x]";mbody;"}")]; dsrc:sx[("{[x;y]";dbody;"}")]; oplam:$[hnabla; sx[("{[f;g] self:(0;0); m:";msrc;"; d:";dsrc;"; self[0]:m; self[1]:d; (m;d)}")]; sx[("{[f;g] m:";msrc;"; d:";dsrc;"; (m;d)}")]]; :(sx[("(`dop;";oplam;";";$ar;")")])]}

/ compile one plain statement; returns source string (rest must be empty)
pstmt:{[ts;ctx]if[1; stmtix::1; r:$[assignstart[ts;ctx]; passignany[ts;ctx]; pe[ts;ctx]]; stmtix::0; :($[(#(r@1))=0; r@0; '"SYNTAX ERROR"])]}

/ ---- branch arrow / labels in dfn bodies ----
isarrow:{[cl] $[((#cl)>0); isp[cl@0;`arrow]; 0]}
labprefix:{[cl]if[1; r:nul; if[(#cl)>1; if[(((cl@0)@0)=`name); if[isp[cl@1;`colon]; r:`$qlc (cl@0)@1]]]; :(r)]}
labcl:{[cl;ctx;tg]if[1; nm:labprefix cl; if[nul~nm; :0]; if[(#cl)=2; :1]; if[~(nul~tg[nm]); :1]; rest:2_ cl; if[(#rest)>0; if[isp[rest@0;`arrow]; :1]]; if[(#rest)>1; if[assignstart[rest;ctx]; :1]]; :(0)]}
islabcl:{[cl] $[((#cl)=2); ((~(nul~labprefix cl))&1); 0]}
hasbranch:{[cls;ctx]if[1; tg:arrowtargs cls; r:0; i:0; while[i<#cls; cl:cls@i; if[~((nul~labprefix cl)); if[labcl[cl;ctx;tg]; r:1]]; j:0; while[j<#cl; if[isp[cl@j;`arrow]; r:1]; j+:1]; i+:1]; :(r)]}
arrowslash:{[ts]if[1; n:#ts; d:0; idx:-1; i:0; while[i<n; t:ts@i; if[(d=0)&(idx<0)&iskv[t;`op;`slash]; idx:i]; if[isp[t;`lp]|isp[t;`lb]|isp[t;`lc]; d+:1]; if[isp[t;`rp]|isp[t;`rb]|isp[t;`rc]; d-:1]; i+:1]; :(idx)]}
arrowtargs:{[cls]if[1; tg:.(); i:0; while[i<#cls; cl:cls@i; j:0; while[j<#cl; if[isp[cl@j;`arrow]; rest:(j+1)_cl; si:arrowslash rest; tt:$[si<0; rest; (si+1)_rest]; if[(#tt)>0; if[((tt@0)@0)=`name; tg[`$qlc (tt@0)@1]:1]]]; j+:1]; i+:1]; :(tg)]}
arrtarget:{[tt;labs]if[1; if[(#tt)=0; :-1]; t:tt@0; if[(t@0)=`num; if[(t@1)=0; :-1]; '"SYNTAX ERROR"]; if[(t@0)=`name; k:`$qlc t@1; v:labs[k]; if[nul~v; '"VALUE ERROR"]; :v]; :('"SYNTAX ERROR")]}
parrowt:{[tid;idx;nxt;cs;has] $[has=0; sx[("if[zzbp=";($idx);";zzbp:";($tid);"]")]; sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbc:gcond[";cs;"];if[zzbc;zzbp:";($tid);"];if[~zzbc;zzbp:";($nxt);"]]")]]}
parrow:{[cl;idx;labs;ctx;nxt]if[1; rest:1_cl; si:arrowslash[rest]; cond:kv 0#0; tt:kv 0#0; hasc:0; if[si<0; tt:rest]; if[~(si<0); cond:si#rest; tt:(si+1)_rest; hasc:1]; tid:arrtarget[tt;labs]; cs:$[(hasc=1); (pe[cond;ctx])@0; ""]; :(parrowt[tid;idx;nxt;cs;hasc])]}
pbranchcl:{[cl;idx;labs;ctx;dy]if[1; nxt:idx+1; if[islabcl cl; :sx[("if[zzbp=";($idx);";zzbp:";($nxt);"]")]]; if[isarrow cl; :parrow[cl;idx;labs;ctx;nxt]]; isa:assignstart[cl;ctx]; if[isa; src:pstmt[cl;ctx]; :sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbr:";src;";zzbp:";($nxt);"]")]]; parts:splitby[cl;`colon]; if[(#parts)>1; c0:pe[parts@0;ctx]; vpart:parts@1; if[isarrow[vpart]; vrest:1_vpart; s2:arrowslash[vrest]; cond:kv 0#0; tt:kv 0#0; hasc:0; if[s2<0; tt:vrest]; if[~(s2<0); cond:s2#vrest; tt:(s2+1)_vrest; hasc:1]; tid:arrtarget[tt;labs]; if[hasc=0; q0:sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbc:gcond[";(c0@0);"];if[zzbc;zzbp:";($tid);"];if[~zzbc;zzbp:";($nxt);"]]")]; :q0]; c2:pe[cond;ctx]; q1:sx[("if[zzbp=";($idx);";";(mkcl idx);";if[gcond[";(c0@0);"];if[gcond[";(c2@0);"];zzbp:";($tid);"];if[~gcond[";(c2@0);"];zzbp:";($nxt);"]];if[~gcond[";(c0@0);"];zzbp:";($nxt);"]]")]; :q1]; v0:pe[parts@1;ctx]; q2:sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbc:gcond[";(c0@0);"];if[zzbc;zzbr:";(v0@0);";zzbp:-1];if[~zzbc;zzbp:";($nxt);"]]")]; :q2]; src:pstmt[cl;ctx]; :(sx[("if[zzbp=";($idx);";";(mkcl idx);";zzbr:";src;";zzbp:-1]")])]}
/ Emit each multi-statement dfn body as one if[1; ...; :result] expression.
/ gk keeps a parse tree per lambda statement, so this keeps compiled dfns small.
pdfnbranch:{[inner;ctx;dy]if[1; cls:splitcls inner; n:#cls; tg:arrowtargs cls; labs:.(); strp:kv(n#0); labonly:kv(n#0); i:0; while[i<n; cl:cls@i; cl2:cl; lbl:0; go:1; while[go; nm:labprefix cl2; if[nul~nm; go:0]; if[~(nul~nm); ok:labcl[cl2;ctx;tg]; if[ok; lbl:1; labs[nm]:i; cl2:2_ cl2]; if[~ok; go:0]]]; strp[i]:cl2; labonly[i]:(lbl=1)&((#cl2)=0); i+:1]; init:""; ctx2:ctx; i:0; while[i<n; cl:cls@i; if[aldefstart[cl]; if[dy=0; r0:adbind[cl;ctx]; init:$[((#init)=0); r0; sx[(init,";";r0)]]; ctx2:setspec[ctx2;`alpha;"ad"]]]; i+:1]; stmts:kv 0#0; i:0; while[i<n; cl:strp@i; corig:cls@i; nx:i+1; if[labonly@i; src:sx[("if[zzbp=";($i);";zzbp:";($nx);"]")]]; if[~labonly@i; if[aldefstart[corig]; src:sx[("if[zzbp=";($i);";zzbp:";($nx);"]")]]]; if[~labonly@i; if[~aldefstart[corig]; src:pbranchcl[cl;i;labs;ctx2;dy]]]; stmts:stmts,,src; i+:1]; rinit:$[dy=1;"y";"x"]; head:sx[("zzbp:0;zzbr:";rinit;";")]; if[((#init)>0); head:sx[(head;init;";")]]; :(sx[("if[1;";head;"while[~(zzbp<0);";joins[";";stmts];"];:zzbr]")])]}


/ compile dfn body (clauses separated by diamond/newline)
/ dy=0 monadic body, dy=1 dyadic body. Standard dfn order: assignments and
/ guards interleave; the first unguarded expression returns immediately.
/ ⍺←expr binds the default left argument only in the monadic body.
aldefstart:{[ts] $[((#ts)>1); iskv[ts@0;`spec;`alpha]&isp[ts@1;`assign]; 0]}
splitcls:{[inner]if[1; cls0:splitby[inner;`diamond]; cls:kv 0#0; i:0; while[i<#cls0; if[((#(cls0@i))>0); cls:cls,,cls0@i]; i+:1]; :(cls)]}
hasaldef:{[cls]if[1; r:0; i:0; while[i<#cls; if[aldefstart[cls@i]; r:1]; i+:1]; :(r)]}
adbind:{[cl;ctx]if[1; r:pe[2_cl;ctx]; :($[((#(r@1))=0); sx[("(ad:";(r@0);")")]; '"SYNTAX ERROR"])]}
pgrd:{[parts;ctx]if[1; c0:pe[parts@0;ctx]; $[((#(c0@1))=0); 0; '"SYNTAX ERROR"]; v0:pe[parts@1;ctx]; $[((#(v0@1))=0); 0; '"SYNTAX ERROR"]; :(sx[("if[gcond[";(c0@0);"]; :";(v0@0);"]")])]}
prelocf:{[cls]if[1; i:0; n:#cls; while[i<n; cl:cls@i; if[((#cl)>2); if[((((cl@0)@0)=`name)); if[isp[cl@1;`assign]; if[isp[cl@2;`lc]; putlv[(cl@0)@1;`fn]]]]]; i+:1]; :(1)]}
pdfnbody:{[inner;ctx;dy]if[1; cls:splitcls inner; prelocf cls; n:#cls; :($[(n=0); "0j"; $[hasbranch[cls;ctx]; pdfnbranch[inner;ctx;dy]; pdfnwalk[cls;n;ctx;dy]]])]}
/ Emit each multi-statement dfn body as one if[1; ...; :result] expression.
/ gk keeps a parse tree per lambda statement, so this keeps compiled dfns small.
pdfnwalk:{[cls;n;ctx;dy]if[1; st:kv 0#0; res:""; hasg:0; lastok:0; go:1; i:0; while[(i<n)&go; cl:cls@i; parts:splitby[cl;`colon]; ad:aldefstart[cl]; mk:mkcl i; if[go&ad; if[dy=0; src:adbind[cl;ctx]; st:st,,mk; st:st,,src; lastok:1; ctx:setspec[ctx;`alpha;"ad"]]; if[dy=1; tmp:adbind[cl;ctx]]; i+:1]; if[go&(~ad); isa:assignstart[cl;ctx]; if[isa; src:pstmt[cl;ctx]; st:st,,mk; st:st,,src; lastok:1; i+:1]; if[~isa; if[(#parts)>1; src:pgrd[parts;ctx]; st:st,,mk; st:st,,src; hasg:1; lastok:0; i+:1]; if[(#parts)=1; st:st,,mk; res:pstmt[cl;ctx]; if[(i+1)<n; zzww:dfnwarn[]]; go:0; i+:1]]]]; if[go; if[hasg&(~lastok); res:sx[("'";escs "DOMAIN ERROR")]]; if[~((hasg)&(~lastok)); if[(#st)>0; res:st@((#st)-1); st:(-1)_st]; if[(#st)=0; if[res~""; res:"0j"]]]]; if[(#st)=0; :res]; :(sx[("if[1;";(joins[";";st]);";:(";res;")]")])]}
