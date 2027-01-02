/ gkapl parser + compiler: APL tokens -> gk source (evaluated in gkapl namespace)

/ ---------- token helpers ----------
iskv:{[t;k;v] $[((t@0)=k); $[((t@1)=v);1;0]; 0]}
isp:{[t;v] $[((t@0)=`punct); $[((t@1)=v);1;0]; 0]}
sx:{[xs] $[((#xs)=0); ""; ,/xs]}
joins:{[sep;xs] $[((#xs)=0); ""; 1_ ,/{(sep,x)}'xs]}

/ extract block starting at an open token -> (inner ; rest after close)
blk:{[ts;o;c]if[1; n:#ts; i:1; d:1; while[(i<n)&(d>0); t:ts@i; if[isp[t;o]; d+:1]; if[isp[t;c]; d-:1]; i+:1]; :($[(d>0); '"SYNTAX ERROR"; ((ts@(1+!i-2)); (i_ts))])]}

/ split token list on punct separator at nesting depth 0
splitby:{[ts;k]if[1; n:#ts; res:kv((n+1)#0); m:0; st:0; d:0; i:0; while[i<n; t:ts@i; kt:t@0; vv:t@1; sep:0; if[kt=`punct; sep:vv=k]; if[sep&(d=0); res[m]:$[(i>st); ts@(st+!(i-st)); kv 0#0]; m:m+1; st:i+1]; if[~(sep&(d=0)); if[kt=`punct; if[(vv=`lp)|(vv=`lb)|(vv=`lc); d+:1]; if[(vv=`rp)|(vv=`rb)|(vv=`rc); d-:1]]]; i+:1]; res[m]:$[(n>st); ts@(st+!(n-st)); kv 0#0]; m:m+1; :(m#res)]}

/ ---------- expression tree & emitter ----------
/ node = (kind; name/source; children; extra).  One recursive emitter lowers
/ and writes gk source directly; there is no global node table or multi-pass.
zrfns:("redlast";"redfirst";"scanlast";"scanfirst")
zgfns:("slashd";"slash1d";"bslashd";"bslash1d")
zlastdfn:-1
zself:{[f] $[((f@0)=`self); (f@1)~"zzself"; 0]}
zdfnid:{[f] $[((f@0)=`dfn); f@3; -1]}
zblank:{[s] $[nul~s; 1; $[((#s)=0); 1; 0]]}
zelem:{[f] if[1; if[~((f@0)=`prim); :0]; s:f@1; if[~((#s)>1); :0]; if[~(((ic s)@0)=102); :0]; :($[~(nul~elem[`$(1_s)]);1;0])]}
zargp:{[x] sx[(";(";ze x;")")]}
zpat1s:{[m;x] if[1; k:m@0; if[k=`vecid; :(ze x)]; if[k=`vecm; if[zblank m@2; :sx[("ap1[";m@1;";";ze x;"]")]]; :sx[(m@2;"[";ze x;"]")]]; if[k=`vecd; im:m@2; a1:$[(m@3)=0; ze x; m@4]; a2:$[(m@3)=0; m@4; ze x]; :$[zblank im; sx[("ap2[";m@1;";";a1;";";a2;"]")]; sx[(im;"[";a1;";";a2;"]")]]]; if[k=`vecdfn; :sx[("dfnappmV[";dfnval@(m@1);";";ze x;"]")]]; :nul]}
zfn1s:{[f;xs] $[zself f; nul; ze (`ap1;"";(f;(`raw;xs;0#0;0));0)]}
zfn2s:{[f;ls;ys] $[zself f; nul; ze (`ap2;"";(f;(`raw;ls;0#0;0);(`raw;ys;0#0;0));0)]}
ztrains:{[fs;xs] if[1; n:#fs; if[((n!2)=0)&(n>1); a:$[(n=2); zfn1s[fs@1;xs]; ztrains[1_fs;xs]]; if[nul~a; :nul]; :zfn1s[fs@0;a]]; if[((n!2)=1)&(n>2); t:newtmp[]; fa:zfn1s[fs@0;t]; ha:$[(n=3); zfn1s[fs@2;t]; ztrains[2_fs;t]]; if[(nul~fa)|(nul~ha); :nul]; ga:zfn2s[fs@1;fa;ha]; if[nul~ga; :nul]; :sx[("$[0<#((";t;":";xs;");1);";ga;";0]")]]; :nul]}
zgv:{[x] $[((x@0)=`gvar);1;0]}
isgvname:{[ts;ctx] if[(#ts)=0; :0]; t:ts@0; if[~((t@0)=`name); :0]; kd:vkind[ctx;t@1]; :$[((kd=`glob)|(kd=`dyn));1;0]}
zhgv:{[fs] h:0; i:0; while[i<#fs; if[zgv fs@i; h:1]; i+:1]; h}
zerr:{[s] sx[("'";escs s)]}
zrd2:{[nm;a0;a1] if[a0~a1; :a0]; :sx[("$[isfn[";nm;"];(";a1;");(";a0;")]")]}
zrd4:{[nm;a0;a1;a2;a3] if[((a0~a1)&(a2~a3)); :$[a0~a2; a0; sx[("$[isopv[";nm;"];(";a2;");(";a0;")]")]]]; if[((a0~a1)&(a0~a2)&(a0~a3)); :a0]; :sx[("$[(gcls[";nm;"])=0;(";a0;");$[(gcls[";nm;"])=1;(";a1;");$[(gcls[";nm;"])=2;(";a2;");(";a3;")]]]")]}
zdch:{[xs;srcs;i;pfx] if[1; n:#xs; if[~(i<(n-1)); :$[((#pfx)=0); srcs@i; sx[("(";joins[";";pfx,zexp xs@i];")")]]]; x:xs@i; if[zgv x; vn:x@1; rim:zdch[xs;srcs;i+1;0#0]; lp:nul; if[(#pfx)>0; lp:sx[("(";joins[";";pfx];")")]]; call:$[lp~nul; sx[("ap1[";vn;";";rim;"]")]; sx[("ap2[";vn;";";lp;";";rim;"]")]]; slf:zdch[xs;srcs;i+1;pfx,,srcs@i]; :zrd2[vn; slf; call]]; zs:$[((#pfx)=0)&((x@0)=`numv); ,(ze x); zexp x]; :zdch[xs;srcs;i+1;pfx,zs]]}
zdchain:{[xs] if[1; if[(#xs)=1; :ze xs@0]; srcs:ze'xs; :zdch[xs;srcs;0;kv 0#0]]}
zstrand:{[xs] sx[("(";joins[";";xs];")")]}
zflatb:{[xs] r:kv 0#0; i:0; while[i<#xs; r:r,zexp xs@i; i+:1]; :r}
zdtop:{[xs;fs;es] if[1; n:#xs; out:sx[("ap2[";fs;";";zstrand[zflatb xs];";";es;"]")]; i:n-2; while[i>(-1); x:xs@i; if[zgv x; vn:x@1; suf:zflatb[(i+1)_xs]; arg:es; if[(#suf)>0; arg:sx[("ap2[";fs;";";zstrand suf;";";es;"]")]]; call:nul; if[i=0; call:sx[("ap1[";vn;";";arg;"]")]]; if[i>0; pref:zflatb[i#xs]; call:sx[("ap2[";vn;";";zstrand pref;";";arg;"]")]]; out:zrd2[vn; out; call]]; i-:1]; :out]}
zexp:{[x] if[1; k:x@0; if[(k=`numv)|(k=`strand); :ze'x@2]; :,ze x]}
ztrainv:{[fs] a:fs@0; b:fs@1; ak:a@0; bk:b@0; if[~((ak=`gvar)|(bk=`gvar)); :sx[("tralist[(";ze a;";";ze b;")]")]]; if[(ak=`gvar)&(bk=`gvar); :zrd2[a@1; sx[("(";a@1;";";b@1;")")]; sx[("ap1[";a@1;";";b@1;"]")]]]; if[bk=`gvar; :zrd4[b@1; ze (`ap1;"";(a;b);0); sx[("tralist[(";ze a;";";b@1;")]")]; sx[("doprun[";b@1;";";ze a;";nopair]")]; zerr "SYNTAX ERROR"]]; :zrd2[a@1; zerr "SYNTAX ERROR"; sx[("tralist[(";ze a;";";ze b;")]")]]}
ztraina:{[fs;x] a:fs@0; b:fs@1; ak:a@0; bk:b@0; as:ze a; xs:ze x; if[(ak=`gvar)&(bk=`gvar); :zrd2[a@1; zrd2[b@1; sx[("ap2[";b@1;";";a@1;";";xs;"]")]; sx[("(";a@1;";";b@1;";";xs;")")]]; zrd2[b@1; sx[("ap1[";a@1;";(";b@1;";";xs;")]")]; sx[("ap1[";a@1;";ap1[";b@1;";";xs;"]]")]]]]; if[bk=`gvar; :zrd4[b@1; ze (`ap1;"";(a;(`strand;"";(b;x);0));0); ze (`ap1;"";(a;(`fc1;"";(b;x);0));0); sx[("ap1[doprun[";b@1;";";as;";nopair];";xs;"]")]; sx[("doprun[";b@1;";";as;";";xs;"]")]]]; :zrd2[a@1; ze (`ap2;"";(b;a;x);0); ze (`fc1;"";(a;(`ap1;"";(b;x);0));0)]}
za1gvar:{[f;a] :zrd2[f@1; sx[("(";f@1;";";ze a;")")]; sx[("ap1[";f@1;";";ze a;"]")]]}
za1post:{[f;a] fn:f@1; ini:(f@2)@0; if[(ini@0)=`gvar; j:$[fn~"opred";0; fn~"opred1";1; fn~"opscan";2; fn~"opscan1";3; -1]; if[j>(-1); :sx[((zgfns@j);"[";ini@1;";";ze a;"]")]]; :zrd2[ini@1; zerr "SYNTAX ERROR"; sx[("eachmrt[";ini@1;";";ze a;"]")]]]; if[fn~"opeach"; ini:(f@2)@0; if[zelem ini; pn:ini@1; im:inlm[`$pn]; if[zblank im; :sx[("ap1[";ze ini;";";ze a;"]")]]; :sx[(im;"[";ze a;"]")]]; did:zdfnid ini; if[did<0; :sx[("eachmrt[";ze ini;";";ze a;"]")]]; m:dfnlowpat did; if[nul~m; :sx[("eachmrt[";ze ini;";";ze a;"]")]]; :zpat1s[m;a]]; j:$[fn~"opred";0; fn~"opred1";1; fn~"opscan";2; fn~"opscan1";3; -1]; if[j>(-1); :sx[((zrfns@j);"[";ze (f@2)@0;";";ze a;"]")]]; :nul}
za1axis:{[f;a] base:(f@2)@0; ax:(f@2)@1; if[(base@0)=`gvar; :zrd2[base@1; sx[("(";ze (`ix;"";(base;ax);0);";";ze a;")")]; sx[("ap1[opaxis[";base@1;";";ze ax;"];";ze a;"]")]]]; if[(base@0)=`post; bn:base@1; ini:(base@2)@0; if[(bn~"opred")|(bn~"opred1"); :sx[("axred[";ze ini;";";ze ax;";";ze a;"]")]]; if[(bn~"opscan")|(bn~"opscan1"); :sx[("axscan[";ze ini;";";ze ax;";";ze a;"]")]]]; :nul}
za1prim:{[f;a] pn:f@1; im:inlm[`$pn]; if[~zblank im; :sx[(im;"[";ze a;"]")]]; :sx[("ap1[";ze f;";";ze a;"]")]}
za1:{[x] if[1; c:x@2; f:c@0; a:c@1; fk:f@0; if[fk=`gvar; :za1gvar[f;a]]; if[fk=`post; q:za1post[f;a]; if[~(nul~q); :q]]; if[(fk=`self)&zself f; :sx[("zzm[";ze a;"]")]]; if[fk=`axis; q:za1axis[f;a]; if[~(nul~q); :q]]; if[((fk=`prim)|(fk=`raw)|(fk=`self))&(~zself f); :za1prim[f;a]]; :sx[("ap1[";ze f;";";ze a;"]")]]}
za2:{[x] if[1; c:x@2; f:c@0; l:c@1; y:c@2; fk:f@0; if[fk=`gvar; :zrd2[f@1; sx[("(";ze l;";";f@1;";";ze y;")")]; sx[("ap2[";f@1;";";ze l;";";ze y;"]")]]]; if[zgv l; fnb:sx[("ap1[";l@1;";";ze (`ap1;"";(f;y);0);"]")]; valb:ze (`ap2;"";(f;(`raw;l@1;0#0;0);y);0); :zrd2[l@1; valb; fnb]]; if[fk=`post; if[(f@1)~"opeach"; ini:(f@2)@0; if[zelem ini; :sx[("evecdf[";ze ini;";";ze l;";";ze y;"]")]]; did:zdfnid ini; if[did<0; :sx[("eachdrt[";ze ini;";";ze l;";";ze y;"]")]]; m:dfnlowpat did; if[~(nul~m); :sx[("dfnappmd[";dfnval@did;";";ze l;";";ze y;"]")]]; :sx[("eachdrt[";ze ini;";";ze l;";";ze y;"]")]]]; if[(fk=`self)&zself f; :sx[("zzd[";ze l;";";ze y;"]")]]; if[((fk=`prim)|(fk=`raw)|(fk=`self))&(~zself f); pn:f@1; im:inld[`$pn]; if[~zblank im; :sx[(im;"[";ze l;";";ze y;"]")]]]; :sx[("ap2[";ze f;";";ze l;";";ze y;"]")]]}
zdyc:{[x] if[1; h:x@1; c:x@2; v:c@0; e:c@1; ex:x@3; cm:ex@0; ef:ex@1; if[ef=1; if[cm=1; :seqe[ze e;ze v;sx[("(";h;"[@R@;@L@])")]]]; :seqe[ze e;ze v;sx[("(";h;"[@L@;@R@])")]]]; if[cm=1; :sx[("(";h;"[";ze e;";";ze v;"])")]]; :sx[("(";h;"[";ze v;";";ze e;"])")]]}
zedyntrain:{[c] a:ze c@0; bs:ze c@1; bn:(c@1)@1; a0:sx[("ap1[";a;";";bs;"]")]; a1:sx[("tralist[(";a;";";bs;")]")]; a2:sx[("doprun[";bs;";";a;";nopair]")]; :zrd4[bn;a0;a1;a2;a2]}
zegopapp:{[c] b:ze c@0; opn:c@1; a0:ze c@3; a2:sx[("doprun[";opn;";";b;";nopair]")]; a3:zerr "SYNTAX ERROR"; if[~(nul~c@2); a2:sx[("ap1[doprun[";opn;";";b;";nopair];";ze c@2;"]")]; a3:sx[("doprun[";opn;";";b;";";ze c@2;"]")]]; :zrd4[opn;a0;a0;a2;a3]}
zegdapp2:{[c] a0:sx[("(";ze c@1;";";c@0;";";ze c@2;")")]; a1:sx[("ap2[";c@0;";";ze c@1;";";ze c@2;"]")]; :zrd2[c@0;a0;a1]}
zedapp1:{[c] :zrd2[(c@0)@1; sx[("(";ze c@0;";";ze c@1;")")]; sx[("ap1[";ze c@0;";";ze c@1;"]")]]}
zedapp2h:{[c] :zrd2[(c@0)@1; sx[("(";ze c@0;";";ze c@1;")")]; sx[("ap1[";ze c@0;";";ze c@1;"]")]]}
zedapp2:{[c] :zrd2[(c@0)@1; zrd2[(c@1)@1; sx[("(";ze c@0;";";ze c@1;";";ze c@2;")")]; sx[("ap2[";ze c@1;";";ze c@0;";";ze c@2;"]")]]; zrd2[(c@1)@1; sx[("ap1[";ze c@0;";(";ze c@1;";";ze c@2;")]")]; sx[("ap1[";ze c@0;";ap1[";ze c@1;";";ze c@2;"]]")]]]}
zeix:{[c] if[(zgv c@0); :zrd2[(c@0)@1; sx[("ix[";ze c@0;";(`ax";,/zargp'1_c;")]")]; sx[("bap[";ze c@0;";(";joins[";";ze'1_c];")]")]]]; :sx[("ix[";ze c@0;";(`ax";,/zargp'1_c;")]")]}
zebap:{[c] if[(zgv c@0); :zrd2[(c@0)@1; sx[("ix[";ze c@0;";(`ax";joins[";";zargp'1_c];")]")]; sx[("bap[";ze c@0;";(";joins[";";ze'1_c];")]")]]]; :sx[("bap[";ze c@0;";(";joins[";";ze'1_c];")]")]}
zedop:{[n;c] if[n~"nopair"; :sx[("doprun[";ze c@0;";";ze c@1;";nopair]")]]; :sx[("doprun[";ze c@0;";";ze c@1;";";ze c@2;"]")]}
zecfnp:{[c] if[zgv c@0; gv:ze c@0; :sx[("$[isfn[";gv;"];(";gv;");(constfn[";gv;"])]")]]; :sx[("constfn[(";ze c@0;")]")]}
zetrain:{[c] if[((#c)=2)&zhgv c; :ztrainv c]; :sx[("tralist[(";joins[";";ze'c];")]")]}
zetap1:{[c] fs:(c@0)@2; if[zhgv fs; :ztraina[fs;c@1]]; a:ztrains[fs;ze c@1]; :$[nul~a; sx[("ap1[";ze c@0;";";ze c@1;"]")]; a]}
zeeap1:{[c] if[zgv c@0; :seqe[ze c@1;ze c@0;"$[isfn[@L@];(ap1[@L@;@R@]);((@L@;@R@))]"]]; :seqe[ze c@1;ze c@0;"ap1[@L@;@R@]"]}
zeeap2:{[c] if[zgv c@0; pn:(c@0)@1; :seqe[ze c@2;ze c@1;sx[("$[isfn[";pn;"];(ap2[";pn;";@L@;@R@]);((@L@;";pn;";@R@))]")]]]; :seqe[ze c@2;ze c@1;sx[("ap2[";ze c@0;";@L@;@R@]")]]}
ze1:{[x;k;n;c] if[k=`raw; :n]; if[k=`prim; :n]; if[k=`self; :n]; if[k=`dfn; :n]; if[k=`gvar; :n]; if[k=`dchain; :zdchain c]; if[k=`dtop; :zdtop[c@0;ze c@1;ze c@2]]; if[k=`dyntrain; :zedyntrain[c]]; if[k=`gopapp; :zegopapp[c]]; if[k=`gdsel; :zrd2[c@0; ze c@2; ze c@1]]; if[k=`gdapp2; :zegdapp2[c]]; if[k=`dapp1; :zedapp1[c]]; if[k=`dapp2h; :zedapp2h[c]]; if[k=`dapp2; :zedapp2[c]]; :nul}
ze2:{[x;k;n;c] if[k=`fc1; :sx[("ap1[";ze c@0;";";ze c@1;"]")]]; if[k=`fc2; :sx[("ap2[";ze c@0;";";ze c@1;";";ze c@2;"]")]]; if[k=`par; :sx[("(";ze c@0;")")]]; if[k=`numv; :numvecsrc[ze'c]]; if[k=`strand; :sx[("(";joins[";";ze'c];")")]]; if[k=`papp1; :sx[("papp1[";ze c@0;";";ze c@1;"]")]]; if[k=`pappn; :sx[("pappn[";ze c@0;";(";joins[";";ze'1_c];")]")]]; if[k=`ix; :zeix[c]]; :nul}
ze3:{[x;k;n;c] if[k=`post; :sx[(n;"[";ze c@0;"]")]]; if[k=`argop; :sx[(n;"[";ze c@0;";";ze c@1;"]")]]; if[k=`compose; :sx[("opcompose[";ze c@0;";";ze c@1;"]")]]; if[k=`bindr; :sx[("opbindr[";ze c@0;";";ze c@1;"]")]]; if[k=`bindl; :sx[("opbindl[";ze c@0;";";ze c@1;"]")]]; if[k=`outer; :sx[("opouter[";ze c@0;"]")]]; if[k=`at; :sx[("opat[";ze c@0;";";ze c@1;"]")]]; if[k=`axis; :sx[("opaxis[";ze c@0;";";ze c@1;"]")]]; if[k=`bap; :zebap[c]]; if[k=`dop; :zedop[n;c]]; if[k=`cfn; :sx[("constfn[";ze c@0;"]")]]; if[k=`cfnp; :zecfnp[c]]; if[k=`train; :zetrain[c]]; :nul}
ze4:{[x;k;n;c] if[k=`ap1; :za1 x]; if[k=`ap2; :za2 x]; if[k=`tap1; :zetap1[c]]; if[k=`eap1; :zeeap1[c]]; if[k=`eap2; :zeeap2[c]]; if[k=`zzm; :sx[("zzm[";ze c@0;"]")]]; if[k=`zzd; :sx[("zzd[";ze c@0;";";ze c@1;"]")]]; if[k=`call; :sx[(n;"[";joins[";";ze'c];"]")]]; if[k=`ltr; :sx[("$[0<#((";n;":";ze c@0;");1);";ze c@1;";0]")]]; if[k=`seq; :seqe[ze c@0;ze c@1;n]]; if[k=`dycall; :zdyc x]; :nul}
ze:{[x] if[1; k:x@0; n:x@1; c:x@2; q:ze1[x;k;n;c]; if[~(nul~q); :q]; q:ze2[x;k;n;c]; if[~(nul~q); :q]; q:ze3[x;k;n;c]; if[~(nul~q); :q]; q:ze4[x;k;n;c]; if[~(nul~q); :q]; :(' sx[("EMIT ";$k)])]}

/ ---------- context & unified scope ----------
/ ctx is the special-name dict (symbol -> source).  Scope information lives
/ in the single stack sst; each frame is (top?; names dict symbol -> kind).
/ A dfn push creates a frame with top=0; assignments inspect scopetop[] and
/ record local names in the same frame, so scope and locals have one source.
sst:kv 0#0; sst:sst,,(1;.())
scopetop:{if[1;f:sst@((#sst)-1); :(f@0)]}
scopush:{[top] sst::sst,,(top;.())}
scopop:{sst::(-1)_sst}
putlv:{[nm;kind]if[1; n:#sst; if[(sst[(n-1);0])=0; sst[(n-1);1;`$(men nm)]:kind]; :(1)]}
getlv:{[nm]if[1; k:`$(men nm); n:#sst; r:nul; i:n-1; while[~(i<0); f:sst@i; if[(f@0)=0; v:(f@1)[k]; if[~(nul~v); r:v; i:-1]]; i-:1]; :(r)]}
vkind:{[ctx;nm]if[1; v:getlv nm; :($[nul~v; `glob; v])]}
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
/ dynamic name-class resolution: dfx maps mangled name -> forced
/ class 0 value, 1 function, 2 operator arity 1, 3 operator arity 2.
inpex:0
lkg:{[qn]if[1; r:@[.;qn;:]; :($[((r@0)=1); 0; isfn[r@1]])]}
lkgv:{[qn]if[1; r:@[.;qn;:]; :($[((r@0)=1); nul; r@1])]}
isopv:{[v] $[((4:v)=0)&((#v)>2); ((v@0)~`dop)&((4:(v@1))=7); 0]}
lkgop:{[qn]if[1; r:@[.;qn;:]; :($[((r@0)=1); 0; isopv[r@1]])]}
gcls:{[v] $[isfn[v];1; $[isopv[v]; $[((v@2)=2);3;2]; 0]]}
isfname:{[nm;ctx] vkind[ctx;nm]~`fn}

/ ---------- expression parser ----------
dspwrap:{[ts;ctx;root]if[1; rest:1_ts; if[((#rest)=0); :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; body:sx[("ap1[fdisplay;";(vp@0);"]")]; if[root=1; body:sx[("dspshow[";body;"]")]]; :((body; kv 0#0))]}
/ Root monadic ⊣ does not display (GNU Hide). ⊣¨ and ⊣/ stay ordinary calls.
hidewrap:{[ts;ctx]if[1; rest:1_ts; if[(#rest)=0; :nul]; if[((rest@0)@0)=`op; :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; :((sx[("dspshow[ap1[fleft;";(vp@0);"]]")]; kv 0#0))]}
/ Root ⍎ of a quiet statement returns the value and does not display it.
execwrap:{[ts;ctx]if[1; rest:1_ts; if[(#rest)=0; :nul]; if[((rest@0)@0)=`op; :nul]; vr:@[{pe[rest;ctx]};0;:]; if[(vr@0)=1; :nul]; vp:vr@1; if[((#(vp@1))>0); :nul]; :((sx[("execroot[";(vp@0);"]")]; kv 0#0))]}

fnstart:{[ts;ctx]if[1; t:ts@0; k:t@0; v:t@1; r:0; if[k=`fn; r:1]; if[k=`op; if[~(nul~oplead[v]); r:1]]; if[k=`punct; if[v=`lc; r:1]; if[v=`lp; r:isparenfn[ts;ctx]]]; if[k=`name; r:isfname[v;ctx]]; if[k=`quad; r:qfnstart[ts]]; if[k=`spec; if[(v=`alphaop)|(v=`omegaop)|(v=`nabla)|(v=`nablaop); r:1]]; :(r)]}

lhsvar:{[t] $[((t@0)=`name); men t@1; qsrc t@1]}
/ ---- extended assignment: modified, indexed-modified, multiple/destructuring ----
asgseq:0
stmtix:0
newtmp:{[]if[1; asgseq::asgseq+1; :(sx[("Gtmp";($asgseq))])]}
findassign:{[ts]if[1; n:#ts; d:0; i:0; hit:-1; while[(i<n)&(hit<0); t:ts@i; kt:t@0; vv:t@1; if[(kt=`punct); if[vv=`assign; if[d=0; hit:i]]; if[hit<0; if[(vv=`lp)|(vv=`lb)|(vv=`lc); d+:1]; if[(vv=`rp)|(vv=`rb)|(vv=`rc); d-:1]]]; i+:1]; :(hit)]}
hasasg:{[ts]if[1; n:#ts; i:0; r:0; while[(i<n)&(r=0); t:ts@i; kt:t@0; vv:t@1; if[kt=`punct; if[vv=`assign; r:1]]; if[kt=`fn; if[vv=`display; r:1]]; i+:1]; :(r)]}
seqe:{[rs;ls;ct]if[1; rv:newtmp[]; lv:newtmp[]; c:ssr[ssr[ct;"@R@";rv];"@L@";lv]; :(sx[("$[0<#((";rv;":";rs;");(";lv;":";ls;");1);";c;";0]")])]}
tparseone:{[ts]if[1; n:#ts; if[n=0; :nul]; t:ts@0; k:t@0; if[k=`name; if[n>1; if[isp[ts@1;`lb]; br:blk[1_ts;`lb;`rb]; :((`ix;t@1;br@0);br@1)]]; :((`leaf;t@1);1_ts)]; if[isp[t;`lp]; br:blk[ts;`lp;`rp]; rg:tparseseq[br@0]; if[nul~rg; :nul]; if[(#rg)=0; :nul]; :((`grp;rg);br@1)]; :(nul)]}
tparseseq:{[ts]if[1; r:kv 0#0; rest:ts; ok:1; while[(ok=1)&((#rest)>0); p:@[{tparseone[x]};rest;:]; if[(p@0)=1; ok:0]; if[(p@0)=0; q:p@1; if[nul~q; ok:0]; if[~(nul~q); r:r,,q@0; rest:q@1]]]; if[ok=0; :nul]; if[(#rest)>0; :nul]; :(r)]}

seltarget:{[ts]if[1; tgt:nul; d:0; i:0; n:#ts; while[i<n; t:ts@i; kt:t@0; vv:t@1; if[(d=0)&(kt=`name); tgt:t]; if[kt=`punct; if[(vv=`lb)|(vv=`lp)|(vv=`lc); d+:1]; if[(vv=`rb)|(vv=`rp)|(vv=`rc); d-:1]]; i+:1]; :(tgt)]}
pesrc:{[ts;ctx]if[1; oldst:stmtix; oldrt:rootstmt; r:@[{[a] pe[a@0;a@1]};(ts;ctx);:]; stmtix::oldst; rootstmt::oldrt; if[(r@0)=1; :nul]; q:r@1; if[~((#(q@1))=0); :nul]; :(q@0)]}
selok:{[ts]if[1; d:0; ok:1; i:0; n:#ts; while[(i<n)&ok; t:ts@i; k:t@0; v:t@1; if[(d=0)&(k=`fn); if[~((v=`take)|(v=`drop)|(v=`rev)|(v=`rev1)|(v=`transpose)|(v=`pick)|(v=`index)); ok:0]]; if[(d=0)&(k=`op); ok:0]; if[k=`punct; if[(v=`lb)|(v=`lp)|(v=`lc); d+:1]; if[(v=`rb)|(v=`rp)|(v=`rc); d-:1]]; i+:1]; :(ok)]}
selparse:{[inner;ctx]if[1; if[(#inner)=0; :nul]; nn:0; i:0; while[i<#inner; if[~(((inner@i)@0)=`name); nn:1]; i+:1]; if[nn=0; :nul]; if[~(selok inner); :nul]; tgt:seltarget inner; if[nul~tgt; :nul]; isrc:pesrc[inner;ctx]; if[nul~isrc; :nul]; :((tgt@1;isrc))]}
parseassign:{[ts;ctx]if[1; ai:findassign[ts]; if[ai<0; :nul]; lhs:ai#ts; rhs:(ai+1)_ts; n:#lhs; if[n=0; :nul]; if[isp[lhs@0;`lp]; br:blk[lhs;`lp;`rp]; if[(#(br@1))=0; sel:selparse[br@0;ctx]; if[~(nul~sel); :(`sel;sel;rhs)]]]; k:n-1; found:nul; while[(k>0)&(nul~found); tt:k#lhs; ft:k_lhs; fs:fparse[ft;ctx]; if[~(nul~fs); tg:tparseseq[tt]; if[~(nul~tg); found:(`mod;tg;fs;rhs)]]; k-:1]; if[~(nul~found); :found]; if[((lhs@0)@0)=`name; if[fnstart[lhs;ctx]; :nul]]; tg:tparseseq[lhs]; if[nul~tg; :nul]; if[(#tg)=0; :nul]; :((`multi;tg;rhs))]}
isglassign:{[lhs]if[1; if[~((#lhs)=2); :0]; if[~(((lhs@0)@0)=`name); :0]; t:lhs@1; :$[((t@0)=`op); (t@1)=`jot; 0]]}
assignstart:{[ts;ctx]if[1; ai:findassign[ts]; if[ai<0; :0]; lhs:ai#ts; if[(#lhs)=0; :0]; t0:lhs@0; if[isglassign[lhs]; :1]; if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)=1); :1]; if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)>1)&isp[lhs@1;`lb]; br:blk[1_lhs;`lb;`rb]; if[(#(br@1))=0; :1]]; d:parseassign[ts;ctx]; :$[nul~d; 0; 1]]}
mkidxarg:{[inner;ctx]if[1; parts:splitby[inner;`semi]; n:#parts; isrcs:kv(n#0); i:0; while[i<n; if[((#(parts@i))>0); isrcs[i]:(pe[parts@i;ctx])@0]; if[((#(parts@i))=0); isrcs[i]:"nul"]; i+:1]; a:kv((n+1)#0); a[0]:"`ax"; j:0; while[j<n; a[j+1]:(";(",(isrcs@j),")"); j+:1]; :(sx[("(";,/a;")")])]}
/ Plain name← localises. Modified name f← does not: it updates the global
/ when no enclosing dfn has the name. gk cannot write a captured local.
lvout:{[nm]if[1; k:`$(men nm); n:#sst; r:0; i:n-2; while[(~(i<0))&(r=0); f:sst@i; if[(f@0)=0; v:(f@1)[k]; if[~(nul~v); r:1]]; i-:1]; :(r)]}
/ 1 when ( ... names ... )← immediately precedes this assign and includes nm.
pw:{[nm;ts;i]if[1; j:i-2; dd:1; while[(~(j<0))&(dd>0); q:ts@j; if[isp[q;`rp]; dd+:1]; if[isp[q;`lp]; dd-:1]; j-:1]; a0:j+2; b0:i-2; ok:1; found:0; ii:a0; while[~(b0<ii); if[ok=1; q:ts@ii; if[(q@0)=`name; if[(q@1)~nm; found:1]]; if[~((q@0)=`name); ok:0]]; ii+:1]; :((ok=1)&(found=1))]}
/ 1 when this dfn plain-assigns nm: name←, (name)←, or (a b)← of only names.
/ Nested braces are skipped. Modified assignment does not count.
plainnm:{[nm]if[1; ts:dfninner@cdid; n:#ts; d:0; i:0; hit:0; while[(i<n)&(hit=0); t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; if[d>0; d-:1]]; if[(d=0)&(isp[t;`assign])&(i>0); p:ts@(i-1); if[((p@0)=`name); if[(p@1)~nm; hit:1]]; if[isp[p;`rp]; if[pw[nm;ts;i]; hit:1]]]; i+:1]; :(hit)]}
nodeups:{[nd;ve;mod;fs;op;ctx]if[1; ty:nd@0; out:kv 0#0; if[ty~`leaf; nm:men nd@1; opu:op; if[(mod=1)&(op~":"); if[~plainnm[nd@1]; if[~lvout[nd@1]; opu:"::"]]]; if[opu~":"; putlv[nd@1;`val]]; newv:$[mod=1; sx[("ap2[";fs;";";nm;";";ve;"]")];ve]; if[opu~"::"; out:out,,sx[("gvbump[(";nm;"::";newv;")]")]]; if[opu~":"; out:out,,sx[("(";nm;":";newv;")")]]; ]; if[ty~`ix; nm:men nd@1; if[op~":"; putlv[nd@1;`val]]; idx:mkidxarg[nd@2;ctx]; ie:hasasg[nd@2]; newv:$[mod=1; $[ie; seqe[idx;nm;sx[("modix[@L@;@R@;";fs;";";ve;"]")]]; sx[("modix[";nm;";";idx;";";fs;";";ve;"]")]]; $[ie; seqe[idx;nm;sx[("setix[@L@;@R@;";ve;"]")]]; sx[("setix[";nm;";";idx;";";ve;"]")]]]; if[op~"::"; out:out,,sx[("gvbump[(";nm;"::";newv;")]")]]; if[op~":"; out:out,,sx[("(";nm;":";newv;")")]]; ]; if[ty~`grp; ch:nd@1; n:#ch; if[n=1; out:out,nodeups[ch@0;ve;mod;fs;op;ctx]]; if[n>1; i:0; while[i<n; v2:sx[("mchild[";ve;";";($i);";";($n);"]")]; out:out,nodeups[ch@i;v2;mod;fs;op;ctx]; i+:1]]; ]; :(out)]}
passigmulti:{[tg;rhsT;ctx;mod;fs]if[1; r:pe[rhsT;ctx]; rsrc:r@0; rest:r@1; tmp:newtmp[]; op:$[(scopetop[])=1;"::";":"]; ups:kv 0#0; n:#tg; fs2:fs; if[(mod=1)&(n>1); fs2:newtmp[]]; if[n=1; ups:ups,nodeups[tg@0;tmp;mod;fs2;op;ctx]]; if[n>1; i:0; while[i<n; v2:sx[("mchild[";tmp;";";($i);";";($n);"]")]; ups:ups,nodeups[tg@i;v2;mod;fs2;op;ctx]; i+:1]]; seq:kv 0#0; seq:seq,,sx[("(";tmp;":";rsrc;")")]; if[(mod=1)&(n>1); seq:seq,,sx[("(";fs2;":";fs;")")]]; j:0; while[j<#ups; seq:seq,,sx[("(";ups@j;")")]; j+:1]; body:joins[";";seq]; src:sx[("$[0<#(";body;");";tmp;";0]")]; :((src;rest))]}
passignsel:{[d;ctx]if[1; sel:d@1; tnm:sel@0; isrc:sel@1; rhs:d@2; r:pe[rhs;ctx]; if[~((#(r@1))=0); '"SYNTAX ERROR"]; tvar:men tnm; kd:vkind[ctx;tnm]; op:$[kd~`glob; "::"; ":"]; lam:sx[("({[";tvar;"]";isrc;"}[selprobe[";tvar;"]])")]; src:sx[("(";tvar;op;"selupd[";tvar;";";lam;";";(r@0);"])")]; if[op~"::"; src:sx[("gvbump[";src;"]")]]; :((src; r@1))]}
passignnew:{[d;ctx]if[1; ty:d@0; if[ty~`mod; :passigmulti[d@1;d@3;ctx;1;d@2]]; if[ty~`multi; :passigmulti[d@1;d@2;ctx;0;""]]; if[ty~`sel; :passignsel[d;ctx]]; :('"SYNTAX ERROR")]}
passignany:{[ts;ctx]if[1; ai:findassign[ts]; if[ai<0; '"SYNTAX ERROR"']; lhs:ai#ts; if[(#lhs)=0; '"SYNTAX ERROR"']; t0:lhs@0; if[isglassign[lhs]; :passign[ts;ctx]]; if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)=1); :passign[ts;ctx]]; if[(((t0@0)=`name)|((t0@0)=`quad))&((#lhs)>1)&isp[lhs@1;`lb]; br:blk[1_lhs;`lb;`rb]; if[(#(br@1))=0; :passign[ts;ctx]]]; d:parseassign[ts;ctx]; if[nul~d; '"SYNTAX ERROR"']; :(passignnew[d;ctx])]}

hasglob:{[ts;ctx]if[1; i:0; n:#ts; h:0; while[(i<n)&(h=0); t:ts@i; if[((t@0)=`name); if[vkind[ctx;t@1]~`glob; h:1]]; i+:1]; :(h)]}
rhsisfn:{[ts;ctx]if[1; if[(#ts)=0; :0]; if[~isp[ts@0;`lc]; :0]; br:blk[ts;`lc;`rc]; r:br@1; go:1; while[(go)&((#r)>0); t:r@0; if[(t@0)=`op; oe:opreg[t@1]; if[~(nul~oe); if[(oe[`m])~`post; r:1_r]; if[~((oe[`m])~`post); go:0]]; if[(t@0)=`op; if[nul~oe; go:0]]]; if[~((t@0)=`op); go:0]]; if[(#r)=0; :1]; if[startsval[r;ctx]; :0]; :(1)]}

/ ⎕pp← sets gk's \p. Indexed and modified forms are not a scalar precision.
ispp:{[t]if[1; r:0; if[(t@0)=`quad; if[(qlc t@1)~"pp"; r:1]]; :(r)]}
ppasg:{[rest0;ctx]if[1; sq:pseq1[rest0;ctx]; if[nul~sq; rhs:pe[rest0;ctx]; :(sx[("ppset[";(rhs@0);"]")]; rhs@1)]; :((sx[("ppset[";(sq@0);"]")]; kv 0#0))]}

/ assignment
passign:{[ts;ctx]if[1; gl:0; if[isp[ts@1;`assign]; rest0:2_ts]; if[((#ts)>2)&iskv[ts@1;`op;`jot]&isp[ts@2;`assign]; gl:1; rest0:3_ts]; if[((ts@0)@0)=`quad; if[(qlc (ts@0)@1)~"ct"; '"SYNTAX ERROR"]]; lhs:lhsvar[ts@0]; if[lhs~"sIO"; '"SYNTAX ERROR"]; if[ispp[ts@0]; if[~((gl=0)&isp[ts@1;`assign]); '"SYNTAX ERROR"]; :ppasg[rest0;ctx]]; op:$[(gl=1);"::"; $[(scopetop[])=1;"::";":"]]; r:nul; if[gl|isp[ts@1;`assign]; pdyn:0; if[hasglob[rest0;ctx]; pdyn:1]; if[(pdyn=0)&((op~":")&(((ts@0)@0)=`name)); if[rhsisfn[rest0;ctx]; putlv[(ts@0)@1;`fn]]]; sq:nul; if[pdyn=0; sq:pseq1[rest0;ctx]]; rsrc:nul; isf:0; if[nul~sq; rhs:pe[rest0;ctx]; rsrc:rhs@0; isf:0; asrc:sx[("(";lhs;op;rsrc;")")]; if[op~"::"; asrc:sx[("gvbump[";asrc;"]")]]; r:(asrc; rhs@1)]; if[~nul~sq; rsrc:sq@0; isf:1; asrc:sx[("(";lhs;op;rsrc;")")]; if[op~"::"; asrc:sx[("gvbump[";asrc;"]")]]; r:(asrc; kv 0#0)]; if[((gl=0)&((ts@0)@0)=`name); putlv[(ts@0)@1;$[((pdyn=1)&(inpex=0)); `dyn; $[isf;`fn;`val]]]]]; if[~isp[ts@1;`assign]; if[~(gl=1); r:passignix[ts;ctx]]]; :(r)]}

passignix:{[ts;ctx]if[1; sok:stmtix; stmtix::0; lhs:lhsvar[ts@0]; if[lhs~"sIO"; '"SYNTAX ERROR"]; op:$[(scopetop[])=1;"::";":"]; br:blk[1_ts;`lb;`rb]; idxs:splitby[br@0;`semi]; rest0:1_(br@1); eff:hasasg[rest0]; isrcs:kv 0#0; i:0; while[i<#idxs; if[hasasg[idxs@i]; eff:1]; if[((#(idxs@i))>0); isrcs:isrcs,(,(pe[idxs@i;ctx])@0)]; if[((#(idxs@i))=0); isrcs:isrcs,(,"nul")]; i+:1]; rhs:pe[rest0;ctx]; if[((ts@0)@0)=`name; putlv[(ts@0)@1;$[rhsisfn[rest0;ctx];`fn;`val]]]; argstr:"`ax"; j:0; while[j<#isrcs; argstr:argstr,";(",(isrcs@j),")"; j+:1]; src:nul; low:(sok=1)&(~eff)&(((ts@0)@0)=`name)&((#isrcs)=1); if[low; fb:sx[("(";lhs;op;"setix[";lhs;";(`ax;@L@);@R@])")]; nat:sx[("$[0<#((";lhs;"[@L@]";op;"ixval[";lhs;";@R@]);1);";lhs;";0]")]; ct:sx[("$[ixnat[";lhs;";@L@;@R@];";nat;";";fb;"]")]; src:seqe[(rhs@0);(isrcs@0);ct]]; if[(nul~src)&eff; src:seqe[(rhs@0);sx[("(";argstr;")")];sx[("(";lhs;op;"setix[";lhs;";@L@;@R@])")]]]; if[(nul~src)&(~eff); src:sx[("(";lhs;op;"setix[";lhs;";(";argstr;");";(rhs@0);"])")]]; if[op~"::"; src:sx[("gvbump[";src;"]")]]; :((src; rhs@1))]}


dfnvecok:{[ts]if[1; n:#ts; ok:1; ow:0; pv:0; i:0; while[(i<n)&ok; t:ts@i; k:t@0; vst:0; ven:0; if[k=`num; vst:1; ven:1]; if[k=`spec; if[~((t@1)~`omega); ok:0]; if[ok; ow:1; vst:1; ven:1]]; if[k=`fn; if[nul~pmeta t@1; ok:0]]; if[k=`punct; if[~(((t@1)=`lp)|((t@1)=`rp)); ok:0]; if[(t@1)=`lp; vst:1]; if[(t@1)=`rp; ven:1]]; if[~((k=`num)|(k=`spec)|(k=`fn)|(k=`punct)); ok:0]; if[(ok=1)&(pv=1)&(vst=1); ok:0]; pv:ven; i+:1]; if[(ok=0)|(ow=0); :0]; c:.(); c:setspec[c;`omega;"Vztmp"]; r:@[{pe[ts;c]};0;:]; if[(r@0)=1; :0]; q:r@1; if[~((#(q@1))=0); :0]; src:q@0; if[(#ss[src;"ap1[fless;"])>0; :0]; if[(#ss[src;"ap1[fequal;"])>0; :0]; if[(#ss[src;"ap1[fgreater;"])>0; :0]; :(1)]}
pmeta:{[nm] $[~(nul~elem[nm]);1;nul]}
dfnlowpat:{[id]if[1; r:nul; if[(id<0)|(~(id<#dfninner)); :nul]; ts:dfninner@id; n:#ts; if[n=1; if[iskv[ts@0;`spec;`omega]; r:(`vecid;"")]]; if[n=2; t0:ts@0; t1:ts@1; if[((t0@0)=`fn)&iskv[t1;`spec;`omega]; nm:t0@1; if[~(nul~pmeta nm); pb:"f",$nm; if[((#inlm[`$pb])>0); r:(`vecm;pb;inlm[`$pb])]]]]; if[n=3; t0:ts@0; t1:ts@1; t2:ts@2; if[iskv[t0;`spec;`omega]; if[((t1@0)=`fn)&((t2@0)=`num); nm:t1@1; if[~(nul~pmeta nm); pb:"f",$nm; r:(`vecd;pb;inld[`$pb];0;ntok t2)]]]; if[((t0@0)=`num)&((t1@0)=`fn)&iskv[t2;`spec;`omega]; nm:t1@1; if[~(nul~pmeta nm); pb:"f",$nm; r:(`vecd;pb;inld[`$pb];1;ntok t0)]]]; if[nul~r; if[dfnvecok[ts]=1; r:(`vecdfn;id)]]; :(r)]}

numvecsrc:{[srcs]if[1; hasf:0; i:0; while[i<#srcs; s:srcs@i; if[("." in s)|("e" in s); hasf:1]; i+:1]; out:joins[" ";srcs]; if[hasf>0; o:kv 0#0; i:0; while[i<#srcs; s:srcs@i; if[~(("." in s)|("e" in s)); s:((-1)_s),".0"]; o:o,,s; i+:1]; out:joins[" ";o]]; :(out)]}
startsval:{[ts;ctx]if[1; t:ts@0; k:t@0; v:t@1; if[(k=`num)|(k=`str); :1]; if[k=`quad; :qstartsval ts]; if[k=`name; :$[isfname[v;ctx];0;1]]; if[k=`punct; if[v=`lp; :$[isparenfn[ts;ctx];0;1]]]; if[k=`spec; :((v=`zilde)|(v=`alpha)|(v=`omega))]; :0]}
isminint:{[s]if[1; zs:$[((4:s)=3); ,s; s]; bs:ic zs; n:#bs; neg:0; i:0; if[n>0; if[(bs@0)=45; neg:1; i:1]]; go:1; while[(i<n)&go; if[(bs@i)=48; i+:1]; if[i<n; if[~((bs@i)=48); go:0]]]; if[neg=0; :0]; if[((n-i)=19); :(ci bs@(i+!19))~"9223372036854775808"]; :(0)]}
ntok:{[t]if[1; v:t@1; t4:4:v; s:t@2; :($[((t4=2)|(t4=9)); $[((s@0)="."); "0",s; $[((s@0)="-")&(((#s)>1)&((s@1)=".")); "-0",1_s; s]]; ((t4=1)|(t4=8)); $[(isminint s); "0Nj"; s,"j"]; s])]}

/ ---------- dynamic name-class dispatch ----------
pe:{[ts;ctx] pe1[ts;ctx]}
pe1:{[ts;ctx]if[1; root:rootstmt; rootstmt::0; stmtix::0; r:@[{[a] pez[a@0;a@1;a@2]};(ts;ctx;root);:]; if[(r@0)=1; ' (r@1)]; :(r@1)]}
pez:{[ts;ctx;root]if[1; q:pex[ts;ctx;root]; :((ze q@0;q@1))]}
zpair:{[w] ((`raw;w@0;0#0;0);w@1)}
pex:{[ts;ctx;root]if[1; if[(#ts)=0; '"SYNTAX ERROR"]; if[((#ts)>1)&(((ts@0)@0)=`fn); nm:(ts@0)@1; if[nm=`display; w:dspwrap[ts;ctx;root]; if[~(nul~w); :zpair w]]; if[(root=1)&(nm=`left); w:hidewrap[ts;ctx]; if[~(nul~w); :zpair w]]; if[(root=1)&(nm=`execute); w:execwrap[ts;ctx]; if[~(nul~w); :zpair w]]]; if[assignstart[ts;ctx]; oldipx:inpex; inpex::oldipx+1; r:zpair[passignany[ts;ctx]]; inpex::oldipx; :r]; :($[fnstart[ts;ctx]; pefn[ts;ctx]; peval[ts;ctx]])]}
isparenfn:{[ts;ctx]if[1; r:0; if[isp[ts@0;`lp]; br:blk[ts;`lp;`rp]; inner:br@0; rr:@[{[a] ptrain[a@0;a@1]};(inner;ctx);:]; if[(rr@0)=0; q:rr@1; r:0=#(q@1)]]; :(r)]}
fparse:{[ft;ctx]if[1; n:#ft; if[n=0; :nul]; allname:1; j:0; while[j<n; if[~((((ft@j)@0)=`name)); allname:0]; j+:1]; if[allname=1; :nul]; r:@[{[a] pfn[a@0;a@1]};(ft;ctx);:]; if[(r@0)=1; :nul]; q:r@1; if[~((#(q@1))=0); :nul]; :(ze q@0)]}
pseq1:{[ts;ctx]if[1; r:@[{[a] ptrain[a@0;a@1]};(ts;ctx);:]; if[(r@0)=1; :nul]; q:r@1; if[~((0=#(q@1))); :nul]; id:q@0; if[((id@0)=`bap); :nul]; :((ze id;kv 0#0))]}

/ ---------- expressions ----------
pefn:{[ts;ctx]if[1; pr:ptrainpref[ts;ctx]; fs:pr@0; rest:pr@1; ftoks:((#ts)-(#rest))#ts; he:hasasg ftoks; f:$[(#fs)=1; fs@0; (`train;"";fs;0)]; if[(#rest)=0; :(f;rest)]; e:pex[rest;ctx;0]; es:e@0; er:e@1; if[((#fs)=1)&isgvname[rest;ctx]; nnd:nul; if[zself f; nnd:(`zzm;"";,es;0)]; if[~zself f; nnd:$[he; (`eap1;"";(f;es);1); (`ap1;"";(f;es);0)]]; arg2:nul; if[((#rest)>1); w:@[{pex[x@0;x@1;0]};(1_rest;ctx);:]; if[((w@0)=0)&((#((w@1)@1))=0); arg2:(w@1)@0]]; :((`gopapp;"";(f;men (rest@0)@1;arg2;nnd);0);er)]; if[((#fs)=1)&(zself f); :((`zzm;"";,es;0);er)]; if[he; :((`eap1;"";(f;es);1);er)]; if[(#fs)>1; :((`tap1;"";(f;es);0);er)]; :(((`ap1;"";(f;es);0);er))]}
pbindl:{[v;le;rest;ctx]if[1; r2:pfoperand[rest;ctx]; rest2:r2@1; ftoks:((#rest)-(#rest2))#rest; be:le|hasasg[ftoks]; bs:nul; if[be=1; bs:(`seq;"opbindl[@R@;@L@]";((r2@0);v);1)]; if[be=0; bs:(`bindl;"";((r2@0);v);0)]; if[(#rest2)=0; :(bs;rest2)]; e:pex[rest2;ctx;0]; hef:be|hasasg[rest]; if[hef=1; :((`eap1;"";(bs;e@0);1);e@1)]; :(((`ap1;"";(bs;e@0);0);e@1))]}
pevalop:{[v;rest;ctx] if[((#rest)>1)&isgvname[rest;ctx]; if[(((rest@1)@0)=`op); nm:men (rest@0)@1; pr:pfnops[(`gvar;nm;0#0;0);1_rest;ctx]; fb:pr@0; rr:pr@1; if[(#rr)>0; e:pex[rr;ctx;0]; :((`ap2;"";(fb;v;e@0);0);e@1)]]]; :nul}
pevalgds:{[v;rest;ctx] if[((#rest)>1)&isgvname[rest;ctx]&(~zgv v); if[fnstart[1_rest;ctx]; nm:men (rest@0)@1; e:pex[1_rest;ctx;0]; fnnd:(`ap2;"";((`gvar;nm;0#0;0);v;e@0);0); :((`gdsel;"";(nm;fnnd;(`raw;"'SYNTAX ERROR";0#0;0));0);e@1)]]; :nul}
pevalpar:{[v;rest;ctx] if[((#rest)>0)&((v@0)=`par); if[isgvname[rest;ctx]; fr:pfn[rest;ctx]; fb:fr@0; rts:fr@1; if[(#rts)>0; e:pex[rts;ctx;0]; if[((fb@0)=`gvar); :((`gdapp2;"";((fb@1);v;e@0);0);e@1)]; :(((`ap2;"";(fb;v;e@0);0));e@1)]]]; :nul}
pevaldc:{[v;rest;ctx] if[(#rest)>0; if[(startsval[rest;ctx])&((zgv v)|isgvname[rest;ctx]); items:,(v); go:1; lasttoks:nul; while[(go)&((#rest)>0); isval:startsval[rest;ctx]; if[isval; lasttoks:rest; r2:pvalx[rest;ctx;0]; items:items,,r2@0; rest:r2@1]; if[~isval; go:0]]; v:(`dchain;"";items;0); if[(#rest)>0; hf:fnstart[rest;ctx]; if[hf; fr:pfn[rest;ctx]; rts:fr@1; e:pex[rts;ctx;0]; v:(`dtop;"";(items;fr@0;e@0);0); rest:e@1]; if[~hf; e2:pex[lasttoks;ctx;0]; items:((-1)_items),,e2@0; rest:e2@1; v:(`dchain;"";items;0)]]]]; :((v;rest))}
pevaljot:{[v;rest;ctx;t;le] if[iskv[t;`op;`jot]; if[((#rest)>1)&iskv[rest@1;`op;`dot]; fo:pfoperand[2_rest;ctx]; rts:fo@1; ftoks:((#rest)-(#rts))#rest; e:pex[rts;ctx;0]; frs:(`outer;"";,(fo@0);0); ef:le|hasasg[rts]|hasasg[ftoks]; nd:(`ap2;"";(frs;v;e@0);0); if[ef=1; nd:(`eap2;"";(frs;v;e@0);1)]; :(nd;e@1)]; if[((#rest)>1)&(fnstart[1_rest;ctx]|isgvname[1_rest;ctx]); :pbindl[v;le;1_rest;ctx]]]; :nul}
pevalgvop:{[v;rest;ctx;t] if[zgv v; if[(t@0)=`op; hz:opdy[t@1]; if[(nul~hz)|(hz~""); pr:pfnops[v;rest;ctx]; fb:pr@0; rr:pr@1; if[(#rr)=0; :(fb;rr)]; e:pex[rr;ctx;0]; :((`ap1;"";(fb;e@0);0);e@1)]]]; :nul}
pevalat:{[v;rest;ctx;t;le] if[(t@0)=`op; if[iskv[t;`op;`at]; r2:pfoperand[1_rest;ctx]; rts:r2@1; gtoks:((#(1_rest))-(#rts))#(1_rest); be:le|hasasg[gtoks]; base:(`at;"";(v;r2@0);0); if[be=1; base:(`seq;"(opat[@L@;@R@])";((r2@0);v);1)]; pr:pfnops[base;rts;ctx]; base:pr@0; rest2:pr@1; if[(#rest2)=0; :(base;rest2)]; e:pex[rest2;ctx;0]; nd:(`ap1;"";(base;e@0);0); if[be=1; nd:(`eap1;"";(base;e@0);1)]; :(nd;e@1)]]; :nul}
pevaldy:{[v;rest;ctx;t;le] if[(t@0)=`op; opv:t@1; h:opdy[opv]; if[nul~h; h:""]; if[~(h~""); cm:0; if[((#rest)>1); if[iskv[rest@1;`op;`commute]; cm:1]]; rts:$[cm=1; 2_rest; 1_rest]; e:pex[rts;ctx;0]; ef:le|hasasg[rts]; nd:(`dycall;h;(v;e@0);(cm;ef)); :(nd;e@1)]; if[h~""; '"SYNTAX ERROR"]]; :nul}
pevalfn:{[v;rest;ctx;le] if[fnstart[rest;ctx]; fr:pfn[rest;ctx]; rts:fr@1; k0:(rest@0)@0; if[((#rts)=0)&~((k0=`fn)|(k0=`op)); :(zfnstrand[v;fr@0];rts)]; ftoks:((#rest)-(#rts))#rest; e:pex[rts;ctx;0]; es:e@0; ef:le|hasasg[rts]|hasasg[ftoks]; f:fr@0; if[zself f; nd:(`zzd;"";(v;es);0); if[ef=1; nd:(`eap2;"";(f;v;es);1)]; :(nd;e@1)]; nd:(`ap2;"";(f;v;es);0); if[ef=1; nd:(`eap2;"";(f;v;es);1)]; :(nd;e@1)]; :nul}
peval:{[ts;ctx]if[1; r:pval[ts;ctx]; v:r@0; rest:r@1; q:pevalop[v;rest;ctx]; if[~(nul~q); :q]; q:pevalgds[v;rest;ctx]; if[~(nul~q); :q]; q:pevalpar[v;rest;ctx]; if[~(nul~q); :q]; q:pevaldc[v;rest;ctx]; v:q@0; rest:q@1; lts:((#ts)-(#rest))#ts; le:hasasg lts; if[(#rest)=0; :(v;rest)]; t:rest@0; q:pevaljot[v;rest;ctx;t;le]; if[~(nul~q); :q]; q:pevalgvop[v;rest;ctx;t]; if[~(nul~q); :q]; q:pevalat[v;rest;ctx;t;le]; if[~(nul~q); :q]; q:pevaldy[v;rest;ctx;t;le]; if[~(nul~q); :q]; q:pevalfn[v;rest;ctx;le]; if[~(nul~q); :q]; :('"SYNTAX ERROR")]}

/ ---------- values ----------
pval:{[ts;ctx] :pvalx[ts;ctx;1]}
pvalx:{[ts;ctx;pp]if[1; r:pprim[ts;ctx]; srcs:,(r@0); rest:r@1; allnum:(((ts@0)@0)=`num); go:1; if[zgv r@0; go:0]; while[(go)&((#rest)>0); isval:startsval[rest;ctx]; if[isval; if[isgvname[rest;ctx]; go:0]]; if[(go)&isval; if[~(((rest@0)@0)=`num); allnum:0]; r2:pprim[rest;ctx]; srcs:srcs,,r2@0; rest:r2@1]; if[~isval; go:0]]; if[(#srcs)=1; :(srcs@0;rest)]; if[pp=1; if[isp[ts@0;`lp]; if[(#rest)=0; if[(#srcs)=2; :((`papp1;"";((srcs@0);(srcs@1));0);rest)]; :((`pappn;"";srcs;0);rest)]]]; if[allnum; :((`numv;"";srcs;0);rest)]; :((`strand;"";srcs;0);rest)]}
/ A dfn or named function with no argument, written after a value, is a strand item.
zfnstrand:{[v;f]if[1; k:v@0; :($[(k=`strand)|(k=`numv); (`strand;"";((v@2),,f);0); (`strand;"";(v;f);0)])]}
pixpost:{[src;rest;ctx]if[1; go:1; while[go; if[(#rest)=0; go:0]; if[go; t:rest@0; ok:0; if[(t@0)=`punct; ok:(t@1)=`lb]; if[~ok; go:0]; if[ok; br:blk[rest;`lb;`rb]; parts:splitby[br@0;`semi]; ids:0#0; j:0; while[j<#parts; if[((#(parts@j))>0); e:pex[parts@j;ctx;0]; ids:ids,,e@0]; if[((#(parts@j))=0); ids:ids,,(`raw;"nul";0#0;0)]; j+:1]; src:(`ix;"";((,src),ids);0); rest:br@1]]]; :((src;rest))]}
pprim:{[ts;ctx]if[1; t:ts@0; k:t@0; v:t@1; if[k=`num; :pixpost[(`raw;ntok t;0#0;0);1_ts;ctx]]; if[k=`str; :pixpost[(`raw;escs v;0#0;0);1_ts;ctx]]; if[k=`name; kd:vkind[ctx;v]; :pixpost[($[((kd=`glob)|(kd=`dyn));`gvar;`raw];men v;0#0;0);1_ts;ctx]]; if[k=`quad; :pixpost[(`raw;qsrc v;0#0;0);1_ts;ctx]]; if[k=`punct; if[v=`lp; r:pparenv[ts;ctx]; :pixpost[r@0;r@1;ctx]]; if[v=`lc; r:pdfnpair[ts;ctx]; :pixpost[r@0;r@1;ctx]]; '"SYNTAX ERROR"]; if[k=`spec; if[v=`zilde; :pixpost[(`raw;"emp";0#0;0);1_ts;ctx]]; if[v=`alpha; :pixpost[(`raw;getspec[ctx;`alpha];0#0;0);1_ts;ctx]]; if[v=`omega; :pixpost[(`raw;getspec[ctx;`omega];0#0;0);1_ts;ctx]]; '"SYNTAX ERROR"]; '"SYNTAX ERROR"]}
pparenv:{[ts;ctx]if[1; br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; e:pex[inner;ctx;0]; :($[(#(e@1))=0; ((`par;"";,(e@0);0);rest); '"SYNTAX ERROR"])]}

/ ---------- functions ----------
trainarr:0
ptrainpref:{[ts;ctx]if[1; fs:0#0; r:pfn[ts;ctx]; fs:fs,,r@0; rest:r@1; go:1; while[(go)&((#rest)>0); isf:fnstart[rest;ctx]; if[isf; r2:pfn[rest;ctx]; fs:fs,,r2@0; rest:r2@1]; if[~isf; took:0; if[trainarr=1; if[startsval[rest;ctx]; pv:pval[rest;ctx]; if[((#(pv@1))>0); if[fnstart[pv@1;ctx]; fs:fs,,(`cfnp;"";,(pv@0);0); rest:pv@1; took:1]]]]; if[took=0; go:0]]]; :((fs;rest))]}
ptrainv:{[ts;ctx]if[1; pv:pval[ts;ctx]; asrc:pv@0; rest0:pv@1; fs:0#0; rest:rest0; done:0; if[(#rest0)>1; if[iskv[rest0@0;`op;`jot]; if[~iskv[rest0@1;`op;`dot]; if[fnstart[1_rest0;ctx]; r2:pfoperand[1_rest0;ctx]; fs:,(`bindl;"";((r2@0);asrc);0); rest:r2@1; if[(#rest)>0; if[fnstart[rest;ctx]; r3:ptrainpref[rest;ctx]; fs:fs,r3@0; rest:r3@1]]; done:1]]]]; if[done=0; if[((#rest0)>0)&iskv[rest0@0;`op;`at]; r2:pfoperand[1_rest0;ctx]; fs:,(`at;"";(asrc;r2@0);0); rest:r2@1; if[(#rest)>0; if[fnstart[rest;ctx]; r3:ptrainpref[rest;ctx]; fs:fs,r3@0; rest:r3@1]]; done:1]]; if[(done=0)&(zgv asrc)&((#rest0)>0); if[((rest0@0)@0)=`op; pr:pfnops[asrc;rest0;ctx]; fs:,pr@0; rest:pr@1; done:1]; if[(~done)&(((rest0@0)@0)=`name); vnm:(rest0@0)@1; kd:vkind[ctx;vnm]; opq:men vnm; if[(kd=`glob)&(lkgop[opq]|lkg[opq]); fs:,(`dyntrain;"";(asrc;(`gvar;opq;0#0;0));0); rest:1_rest0; done:1]]]; if[done=0; if[~fnstart[rest0;ctx]; '"SYNTAX ERROR"]; r2:ptrainpref[rest0;ctx]; f2:r2@0; fs:((,(`cfn;"";,asrc;0)),f2); rest:r2@1; if[~((#f2)=2); '"SYNTAX ERROR"]]; :((fs;rest))]}
ptrain0:{[ts;ctx]if[1; fs:0#0; rest:ts; if[fnstart[ts;ctx]; r:ptrainpref[ts;ctx]; fs:r@0; rest:r@1]; if[~fnstart[ts;ctx]; r:ptrainv[ts;ctx]; fs:r@0; rest:r@1]; :($[(#fs)=1; (fs@0;rest); ((`train;"";fs;0);rest)])]}
ptrain:{[ts;ctx]if[1; old:trainarr; trainarr::1; r:@[{ptrain0[x@0;x@1]};(ts;ctx);:]; trainarr::old; :($[(r@0)=1; ' (r@1); r@1])]}
pfn:{[ts;ctx]if[1; r:pfnbase[ts;ctx]; :(pfnops[r@0;r@1;ctx])]}
pfnbase:{[ts;ctx]if[1; t:ts@0; k:t@0; v:t@1; r:nul; if[k=`fn; r:((`prim;("f",$v);0#0;0);1_ts)]; if[k=`op; bv:opbare[t@1]; if[~(nul~bv); r:((`raw;bv;0#0;0);1_ts)]]; if[iskv[t;`spec;`nabla]; r:((`self;getspec[ctx;`nabla];0#0;0);1_ts)]; if[iskv[t;`spec;`alphaop]; r:((`raw;"f";0#0;0);1_ts)]; if[iskv[t;`spec;`omegaop]; r:((`raw;"g";0#0;0);1_ts)]; if[iskv[t;`spec;`nablaop]; r:((`raw;"oop";0#0;0);1_ts)]; if[iskv[t;`op;`jot]; if[((#ts)>1); if[iskv[ts@1;`op;`dot]; r:obase[ts;ctx]]]]; if[k=`name; kd:vkind[ctx;v]; if[isfname[v;ctx]; r:((`raw;men v;0#0;0);1_ts)]; if[(kd=`glob)|(kd=`dyn); r:((`gvar;men v;0#0;0);1_ts)]]; if[k=`quad; if[lkg[qlnm v]; r:((`raw;qsrc v;0#0;0);1_ts)]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[isp[t;`lp]; r:pfparen[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; :(r)]}
obase:{[ts;ctx]if[1; r2:pfoperand[2_ts;ctx]; :(((`outer;"";,(r2@0);0);r2@1))]}
pfparen:{[ts;ctx]if[1; br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; r:ptrain[inner;ctx]; :($[(#(r@1))=0; (r@0;rest); '"SYNTAX ERROR"])]}
pfnops:{[base;rest;ctx]if[1; go:1; while[(go)&((#rest)>0); t:rest@0; k:t@0; done:0; if[(~done)&(k=`op); oe:opreg[t@1]; if[~(nul~oe); om:oe[`m]; oc:oe[`c]; if[om~`post; base:(`post;oc;,base;0); rest:1_rest; done:1]; if[om~`arg; r2:pfopr[1_rest;ctx]; base:(`argop;oc;(base;r2@0);0); rest:r2@1; done:1]; if[om~`jot; if[(#rest)>1; if[fnstart[1_rest;ctx]; r2:pfoperand[1_rest;ctx]; base:(`compose;"";(base;r2@0);0); rest:r2@1; done:1]; if[~done; if[~iskv[rest@1;`op;`dot]; r2:poprim[1_rest;ctx]; base:(`bindr;"";(base;r2@0);0); rest:r2@1; done:1]]]; if[~done; '"SYNTAX ERROR"]; done:1]]]; if[(~done)&isp[t;`lc]&(isdop[rest;ctx]); opd:blk[rest;`lc;`rc]; dy:scanhas[opd@0;`omegaop]; dopsrc:dfnmake[opd@0;ctx]; ds:(`raw;dopsrc;0#0;0); if[dy; r2:pfoperand[opd@1;ctx]; base:(`dop;"";(ds;base;r2@0);0); rest:r2@1]; if[~dy; base:(`dop;"nopair";(ds;base);0); rest:opd@1]; done:1]; if[(~done)&(k=`name); opqn:men t@1; if[lkgop[opqn]; gv:lkgv[opqn]; dar:$[((4:gv)=0)&((#gv)>2); gv@2; 2]; if[dar=2; r2:pfoperand[1_rest;ctx]; base:(`dop;"";((`raw;opqn;0#0;0);base;r2@0);0); rest:r2@1]; if[dar=1; base:(`dop;"nopair";((`raw;opqn;0#0;0);base);0); rest:1_rest]; done:1]]; if[(~done)&isp[t;`lb]; br:blk[rest;`lb;`rb]; rest2:br@1; if[(#rest2)=0; base:zbap[base;br@0;ctx]; rest:rest2; done:1]; if[(#rest2)>0; ax:paxis[br@0;ctx]; base:(`axis;"";(base;ax);0); rest:rest2; done:1]]; if[~done; go:0]]; :((base;rest))]}
isdop:{[ts;ctx]if[1; r:0; if[((#ts)>0); if[isp[ts@0;`lc]; br:blk[ts;`lc;`rc]; r:scanhas[br@0;`alphaop]|scanhas[br@0;`omegaop]]]; :(r)]}
poprim:{[ts;ctx] $[((ts@0)@0)=`num; pnums[ts;ctx]; pprim[ts;ctx]]}
pnums:{[ts;ctx]if[1; srcs:0#0; rest:ts; go:1; while[(go)&((#rest)>0); t:rest@0; if[(t@0)=`num; srcs:srcs,,(`raw;ntok t;0#0;0); rest:1_rest]; if[~((t@0)=`num); go:0]]; :($[((#srcs)=1); (srcs@0;rest); ((`strand;"";srcs;0);rest)])]}
pfoperand:{[ts;ctx]if[1; $[(#ts)=0; '"SYNTAX ERROR"; 0]; :($[fnstart[ts;ctx]; pfn[ts;ctx]; isgvname[ts;ctx]; pfnbase[ts;ctx]; poprim[ts;ctx]])]}
pfopr:{[ts;ctx]if[1; $[(#ts)=0; '"SYNTAX ERROR"; 0]; :($[fnstart[ts;ctx]; pfnbase[ts;ctx]; poprim[ts;ctx]])]}
zbap:{[base;inner;ctx]if[1; parts:splitby[inner;`semi]; srcs:0#0; i:0; while[i<#parts; e:pex[parts@i;ctx;0]; srcs:srcs,,e@0; i+:1]; :((`bap;"";((,base),srcs);0))]}
paxis:{[inner;ctx]if[1; e:pex[inner;ctx;0]; :(e@0)]}
zchk:{[ts]if[1; n:#ts; stk:kv 0#0; sn:0; i:0; while[i<n; t:ts@i; k:t@0; if[k=`punct; pv:t@1; if[(pv=`lp)|(pv=`lb)|(pv=`lc); stk:stk,,pv; sn:sn+1; ]; if[(pv=`rp)|(pv=`rb)|(pv=`rc); if[sn=0; '"SYNTAX ERROR"]; opn:stk@(sn-1); ok:0; if[(pv=`rp)&(opn=`lp); ok:1]; if[(pv=`rb)&(opn=`lb); ok:1]; if[(pv=`rc)&(opn=`lc); ok:1]; if[ok=0; '"SYNTAX ERROR"]; sn:sn-1; stk:sn#stk; ]; if[pv=`assign; if[i=0; '"SYNTAX ERROR"]; if[(i+1)=n; '"SYNTAX ERROR"]; nt:ts@(i+1); if[(nt@0)=`punct; if[((nt@1)=`diamond)|((nt@1)=`rp)|((nt@1)=`rb)|((nt@1)=`rc); '"SYNTAX ERROR"]; ]; ]; ]; i+:1; ]; if[sn>0; '"SYNTAX ERROR"]; i:0; while[i<n; t:ts@i; k:t@0; isb:0; iscl:0; if[i=(n-1); isb:1]; if[k=`punct; pv:t@1; if[(pv=`diamond)|(pv=`rp)|(pv=`rb)|(pv=`rc); isb:1; iscl:1]; ]; if[isb; j:$[(iscl=1); i-1; i]; if[~((j<0)); q:ts@j; qk:q@0; if[(qk=`fn)|(qk=`op); if[j>0; p:ts@(j-1); pk:p@0; bad:0; if[(pk=`num)|(pk=`name)|(pk=`str)|(pk=`quad); bad:1]; if[pk=`spec; ps:p@1; if[(ps=`alpha)|(ps=`omega)|(ps=`zilde); bad:1]; ]; if[pk=`punct; ps:p@1; if[(ps=`rp)|(ps=`rb)|(ps=`rc); bad:1]; ]; if[bad=1; '"SYNTAX ERROR"]; ]; ]; if[qk=`assign; '"SYNTAX ERROR"]; ]; ]; i+:1; ]; :(1)]}
pdfnpair:{[ts;ctx]if[1; br:blk[ts;`lc;`rc]; inner:br@0; rest:br@1; top:$[dfl=0;1;0]; isop:(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]); src:dfnmake[inner;ctx]; zid:-1; if[(top=1)&(isop=0); zid:zlastdfn]; id:(`dfn;sx[("(";src;")")];0#0;zid); :((id;rest))]}

cltxt:{[ts]if[1; n:#ts; l:kv(((2*n)+1)#0); m:0; prev:nul; i:0; while[i<n; t:ts@i; k:t@0; v:t@1; if[~(nul~prev); pk:prev@0; pv:prev@1; w1:(pk=`num)|(pk=`str)|(pk=`name)|(pk=`quad); w2:(k=`num)|(k=`str)|(k=`name)|(k=`quad); if[w1&w2; l[m]:" "; m:m+1]; if[pk=`punct; if[pv=`diamond; l[m]:" "; m:m+1]]; if[k=`punct; if[v=`diamond; l[m]:" "; m:m+1]]; ]; s:""; if[k=`num; z:t@2; zs:$[((4:z)=3); ,z; z]; s:$[((#zs)>0)&((ic zs@0)=45); "¯",1_zs; zs]]; if[k=`str; s:"'",(ssr[$[((4:v)=3);,v;v];"'";"''"]),"'"]; if[k=`name; s:$[((4:v)=3);,v;v]]; if[k=`quad; s:"⎕",($[((4:v)=3);,v;v])]; if[(k=`fn)|(k=`op)|(k=`spec)|(k=`punct); s:dfnglyph[v]; if[nul~s; s:$v]]; l[m]:s; m:m+1; prev:t; i+:1; ]; :(sx[l@(!m)])]}
fnidscan:{[src;m]if[1; p:ss[src;m]; if[((#p)=0); :-1]; bs:ic src; i:(p@0)+#m; n:#bs; v:0; go:1; while[(i<n)&go; b:bs@i; if[(b>47)&(b<58); v:(v*10)+(b-48); i+:1]; if[~((b>47)&(b<58)); go:0]]; :(v)]}
/ tag >= 0 is the dfn id. tag <= -2 marks a nested wrapper (id = -2-tag)
/ whose body closes over outer locals and must run inside that wrapper.
isinta:{[x]if[1; t:4:x; :((t=1)|(t=8))]}
dfntag:{[x]if[1; h:0; n:-1; if[isfn x; if[(#x)>2; if[isinta x@2; h:1; n:x@2]]]; if[h=0; if[((4:x)=0)&((#x)>3); if[((x@0)~`dop); if[isinta x@3; h:1; n:x@3]]]]; :(n)]}
fnidof:{[x]if[1; n:dfntag x; :($[~(n<0); n; $[n<(-1); (-2)-n; -1]])]}
fncap:{[x] (dfntag x)<(-1)}

/ ---------- dfn compilation ----------
scanhas:{[ts;sym]if[1; d:0; i:0; n:#ts; hit:0; while[i<n; t:ts@i; kt:t@0; vv:t@1; if[kt=`punct; if[vv=`lc; d+:1]; if[vv=`rc; d-:1]]; if[(d=0)&(kt=`spec); if[vv=sym; hit:1]]; i+:1]; :(hit)]}


/ Monadic dfn bodies compile eagerly to gk source in dfnval for the current
/ statement; ct drops dfninner/dfnctx/dfnval after each top-level statement.
/ Dyadic bodies use one lazy-table record per id in lz: input source/ctx/mode
/ until first call, then compiled source (and cached lambda where safe).
dfl:0
dfninner:()
dfnctx:()
dfnval:()
lz:()
lzquiet:0
dfnwarned:0
dfnwarn:{[]if[1; if[~(nul~getenv "GKAPL_NOWARN_DFN"); :0]; if[lzquiet=1; :0]; if[dfnwarned=1; :0]; dfnwarned::1; senderr (erloc,"warning: unreachable dfn clause after committing expression; assign side effects to a temporary (e.g. z←⎕sleep 100); set GKAPL_NOWARN_DFN=1 to silence"); :(0)]}
cdid:0
dfnreg:{[inner;ctx]if[1; id:#dfninner; dfninner::dfninner,,inner; dfnctx::dfnctx,,ctx; dfnval::dfnval,,nul; :(id)]}
dfnrestore:{[n]if[1; dfninner::n#dfninner; dfnctx::n#dfnctx; dfnval::n#dfnval; :(1)]}
dfnmake:{[inner;ctx]if[1; id:dfnreg[inner;ctx]; oldta:trainarr; trainarr::0; oldrt:rootstmt; rootstmt::0; oldstx:stmtix; stmtix::0; oldcd:cdid; cdid::id; r:@[{pdfnstart[dfninner@id;dfnctx@id;0]};0;:]; cdid::oldcd; stmtix::oldstx; rootstmt::oldrt; trainarr::oldta; if[(r@0)=1; dfnrestore[id+1]; ' (r@1)]; zlastdfn::id; src:sx[("(";(r@1);")")]; dfnval::@[dfnval;id;:;src]; :src]}
/ Every dfn compilation pushes a top=0 scope frame, so a plain assignment
/ inside a dfn emits local `:`. Modified assignment emits `::` only when this
/ dfn does not plain-assign the name and no enclosing frame has it. gk cannot
/ update a captured local, so a recursive call still cannot overwrite a
/ caller's local when the right-hand side is evaluated first.
pdfnstart:{[inner;ctx;op]if[1; scopush[0]; dfl::dfl+1; r:@[{pdfncore[inner;ctx;op]};0;:]; dfl::dfl-1; scopop[]; :($[((r@0)=1); ' (r@1); r@1])]}
pdfncore:{[inner;ctx;op] $[op=1; pdfndop[inner;ctx]; $[(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]); pdfndop[inner;ctx]; pdfndplain[inner;ctx]]]}

lzdcomp:{[inner;ctx;mode]if[1; c:ctx; if[mode=1; b:setspec[c;`alphaop;"f"]; b:setspec[b;`omegaop;"g"]; b:setspec[b;`nabla;"self"]; c:setspec[b;`omega;"y"]; c:setspec[c;`alpha;"x"]]; if[mode=0; c:setspec[c;`omega;"y"]; c:setspec[c;`alpha;"x"]; c:setspec[c;`nabla;"zzself"]]; :(sx[("{[x;y]";pdfnbody[inner;c;1];"}")])]}
lzbuild:{[id]if[1; rec:lz@id; s:rec@3; if[~(nul~s); :(s)]; inner:lex rec@0; ctx:rec@1; mode:rec@2; oldta:trainarr; oldrt:rootstmt; oldstx:stmtix; oldcd:cdid; olddn:#dfninner; olddfl:dfl; oldlast:zlastdfn; oldq:lzquiet; trainarr::0; rootstmt::0; stmtix::0; lzquiet::1; dfninner::dfninner,,inner; dfnctx::dfnctx,,ctx; dfnval::dfnval,,nul; cdid::olddn; dfl::olddfl+1; scopush[0]; r:@[{lzdcomp[x@0;x@1;x@2]};(inner;ctx;mode);:]; scopop[]; dfnrestore olddn; trainarr::oldta; rootstmt::oldrt; stmtix::oldstx; cdid::oldcd; dfl::olddfl; zlastdfn::oldlast; lzquiet::oldq; if[(r@0)=1; ' (r@1)]; s:r@1; lz[id]:(();.();nul;s;nul); :(s)]}
lzrun:{[id;x;y]if[1; rec:lz@id; zzf:rec@4; if[nul~zzf; zzs:lzbuild[id]; zzf:(. zzs); lz[id]:@[lz@id;4;:;zzf]]; :(zzf[x;y])]}
pdfndplain:{[inner;ctx]if[1; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; cdm:setspec[ctx;`omega;"x"]; cdm:setspec[cdm;`nabla;"zzself"]; if[(halpha)&(~had); zchk[inner]; mbody:sx[("'";escs "VALUE ERROR")]]; if[~((halpha)&(~had)); mbody:pdfnbody[inner;cdm;0]]; msrc:sx[("{[x]";mbody;"}")]; lid:#lz; lz::lz,,(cltxt inner;ctx;0;nul;nul); cap:$[(hnabla=1)|(dfl>1);1;0]; dd:$[cap=1; sx[("{[x;y]if[1;zzls:lzbuild[";($lid);"];zzlf:(. zzls);:zzlf[x;y]]}")]; sx[("{[x;y]lzrun[";($lid);";x;y]}")]]; if[hnabla; :sx[("({zzm0:";msrc;"; zzm:{[x] zzm0[x]}; zzd:";dd;"; zzself:(zzm;zzd); zzself} 0)")]]; :sx[("(";msrc;";";dd;")")]]}

pdfndop:{[inner;ctx]if[1; ar:1+$[scanhas[inner;`omegaop];1;0]; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; base:setspec[ctx;`alphaop;"f"]; base:setspec[base;`omegaop;"g"]; base:setspec[base;`nabla;"self"]; cdm:setspec[base;`omega;"x"]; if[(halpha)&(~had); zchk[inner]; mbody:sx[("'";escs "VALUE ERROR")]]; if[~((halpha)&(~had)); mbody:pdfnbody[inner;cdm;0]]; msrc:sx[("{[x]";mbody;"}")]; lid:#lz; lz::lz,,(cltxt inner;ctx;1;nul;nul); dd:sx[("{[x;y]if[1;zzls:lzbuild[";($lid);"];zzlf:(. zzls);:zzlf[x;y]]}")]; oplam:$[hnabla; sx[("{[f;g] self:(0;0); m:";msrc;"; d:";dd;"; self[0]:m; self[1]:d; (m;d)}")]; sx[("{[f;g] m:";msrc;"; d:";dd;"; (m;d)}")]]; :(sx[("(`dop;";oplam;";";$ar;")")])]}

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
parrowt:{[tid;idx;nxt;cs;has] $[has=0; sx[("if[zzbp=";($idx);";zzbp:";($tid);"]")]; sx[("if[zzbp=";($idx);";zzbc:gcond[";cs;"];if[zzbc;zzbp:";($tid);"];if[~zzbc;zzbp:";($nxt);"]]")]]}
parrow:{[cl;idx;labs;ctx;nxt]if[1; rest:1_cl; si:arrowslash[rest]; cond:kv 0#0; tt:kv 0#0; hasc:0; if[si<0; tt:rest]; if[~(si<0); cond:si#rest; tt:(si+1)_rest; hasc:1]; tid:arrtarget[tt;labs]; cs:$[(hasc=1); (pe[cond;ctx])@0; ""]; :(parrowt[tid;idx;nxt;cs;hasc])]}
pbranchcl:{[cl;idx;labs;ctx;dy]if[1; nxt:idx+1; if[islabcl cl; :sx[("if[zzbp=";($idx);";zzbp:";($nxt);"]")]]; if[isarrow cl; :parrow[cl;idx;labs;ctx;nxt]]; isa:assignstart[cl;ctx]; if[isa; src:pstmt[cl;ctx]; :sx[("if[zzbp=";($idx);";zzbr:";src;";zzbp:";($nxt);"]")]]; parts:splitby[cl;`colon]; if[(#parts)>1; c0:pe[parts@0;ctx]; vpart:parts@1; if[isarrow[vpart]; vrest:1_vpart; s2:arrowslash[vrest]; cond:kv 0#0; tt:kv 0#0; hasc:0; if[s2<0; tt:vrest]; if[~(s2<0); cond:s2#vrest; tt:(s2+1)_vrest; hasc:1]; tid:arrtarget[tt;labs]; if[hasc=0; q0:sx[("if[zzbp=";($idx);";zzbc:gcond[";(c0@0);"];if[zzbc;zzbp:";($tid);"];if[~zzbc;zzbp:";($nxt);"]]")]; :q0]; c2:pe[cond;ctx]; q1:sx[("if[zzbp=";($idx);";if[gcond[";(c0@0);"];if[gcond[";(c2@0);"];zzbp:";($tid);"];if[~gcond[";(c2@0);"];zzbp:";($nxt);"]];if[~gcond[";(c0@0);"];zzbp:";($nxt);"]]")]; :q1]; v0:pe[parts@1;ctx]; q2:sx[("if[zzbp=";($idx);";zzbc:gcond[";(c0@0);"];if[zzbc;zzbr:";(v0@0);";zzbp:-1];if[~zzbc;zzbp:";($nxt);"]]")]; :q2]; src:pstmt[cl;ctx]; :(sx[("if[zzbp=";($idx);";zzbr:";src;";zzbp:-1]")])]}
/ Emit each multi-statement dfn body as one if[1; ...; :result] expression.
/ gk keeps a parse tree per lambda statement, so this keeps compiled dfns small.
pdfnbranch:{[inner;ctx;dy]if[1; cls:splitcls inner; n:#cls; tg:arrowtargs cls; labs:.(); strp:kv(n#0); labonly:kv(n#0); i:0; while[i<n; cl:cls@i; cl2:cl; lbl:0; go:1; while[go; nm:labprefix cl2; if[nul~nm; go:0]; if[~(nul~nm); ok:labcl[cl2;ctx;tg]; if[ok; lbl:1; labs[nm]:i; cl2:2_ cl2]; if[~ok; go:0]]]; strp[i]:cl2; labonly[i]:(lbl=1)&((#cl2)=0); i+:1]; init:""; ctx2:ctx; i:0; while[i<n; cl:cls@i; if[aldefstart[cl]; if[dy=0; r0:adbind[cl;ctx]; init:$[((#init)=0); r0; sx[(init,";";r0)]]; ctx2:setspec[ctx2;`alpha;"ad"]]]; i+:1]; stmts:kv 0#0; i:0; while[i<n; cl:strp@i; corig:cls@i; nx:i+1; if[labonly@i; src:sx[("if[zzbp=";($i);";zzbp:";($nx);"]")]]; if[~labonly@i; if[aldefstart[corig]; src:sx[("if[zzbp=";($i);";zzbp:";($nx);"]")]]]; if[~labonly@i; if[~aldefstart[corig]; src:pbranchcl[cl;i;labs;ctx2;dy]]]; stmts:stmts,,src; i+:1]; rinit:$[dy=1;"y";"x"]; head:sx[("zzbp:0;zzbr:";rinit;";")]; if[((#init)>0); head:sx[(head;init;";")]]; :(sx[("if[1;";head;"while[~(zzbp<0);";joins[";";stmts];"];:zzbr]")])]}


/ compile dfn body (clauses separated by diamond/newline)
/ dy=0 monadic body, dy=1 dyadic body. Standard dfn order: assignments and
/ guards interleave; the first unguarded expression returns immediately.
/ ⍺←expr binds the default left argument only in the monadic body.
aldefstart:{[ts] if[(#ts)>1; t0:ts@0; t1:ts@1; :$[((t0@0)=`spec); $[((t0@1)=`alpha); $[((t1@0)=`punct); (t1@1)=`assign; 0]; 0]; 0]]; :0}
splitcls:{[inner]if[1; cls0:splitby[inner;`diamond]; cls:kv 0#0; i:0; while[i<#cls0; if[((#(cls0@i))>0); cls:cls,,cls0@i]; i+:1]; :(cls)]}
hasaldef:{[cls]if[1; r:0; i:0; while[i<#cls; if[aldefstart[cls@i]; r:1]; i+:1]; :(r)]}
adbind:{[cl;ctx]if[1; r:pe[2_cl;ctx]; :($[((#(r@1))=0); sx[("(ad:";(r@0);")")]; '"SYNTAX ERROR"])]}
pgrd:{[parts;ctx]if[1; c0:pe[parts@0;ctx]; $[((#(c0@1))=0); 0; '"SYNTAX ERROR"]; v0:pe[parts@1;ctx]; $[((#(v0@1))=0); 0; '"SYNTAX ERROR"]; :(sx[("if[gcond[";(c0@0);"]; :";(v0@0);"]")])]}
prelocf:{[cls]if[1; i:0; n:#cls; while[i<n; cl:cls@i; d:0; j:0; m:#cl; while[j<m; t:cl@j; k:t@0; if[k=`punct; if[(t@1)=`lc; d+:1]; if[(t@1)=`rc; d-:1]]; if[(d=0)&(k=`name)&((j+1)<m); if[isp[cl@(j+1);`assign]; putlv[t@1;`val]]]; j+:1]; i+:1]; i:0; while[i<n; cl:cls@i; if[((#cl)>2); if[((((cl@0)@0)=`name)); if[isp[cl@1;`assign]; if[isp[cl@2;`lc]; putlv[(cl@0)@1;`fn]]]]]; i+:1]; :(1)]}
pdfnbody:{[inner;ctx;dy]if[1; cls:splitcls inner; prelocf cls; n:#cls; :($[(n=0); "0j"; $[hasbranch[cls;ctx]; pdfnbranch[inner;ctx;dy]; pdfnwalk[cls;n;ctx;dy]]])]}
/ Emit each multi-statement dfn body as one if[1; ...; :result] expression.
/ gk keeps a parse tree per lambda statement, so this keeps compiled dfns small.
pdfnwalk:{[cls;n;ctx;dy]if[1; st:kv 0#0; res:""; hasg:0; lastok:0; go:1; i:0; while[(i<n)&go; cl:cls@i; parts:splitby[cl;`colon]; ad:aldefstart[cl]; if[go&ad; if[dy=0; src:adbind[cl;ctx]; st:st,,src; lastok:1; ctx:setspec[ctx;`alpha;"ad"]]; if[dy=1; tmp:adbind[cl;ctx]]; i+:1]; if[go&(~ad); isa:assignstart[cl;ctx]; if[isa; src:pstmt[cl;ctx]; st:st,,src; lastok:1; i+:1]; if[~isa; if[(#parts)>1; src:pgrd[parts;ctx]; st:st,,src; hasg:1; lastok:0; i+:1]; if[(#parts)=1; res:pstmt[cl;ctx]; if[(i+1)<n; zzww:dfnwarn[]]; go:0; i+:1]]]]; if[go; if[hasg&(~lastok); res:sx[("'";escs "DOMAIN ERROR")]]; if[~((hasg)&(~lastok)); if[(#st)>0; res:st@((#st)-1); st:(-1)_st]; if[(#st)=0; if[res~""; res:"0j"]]]]; if[(#st)=0; :res]; :(sx[("if[1;";(joins[";";st]);";:(";res;")]")])]}
