gf:.z.filepath
gi:0; i:0; while[i<#gf; if[(gf@i)="/"; gi:i]; i+:1]
gd:$[gi>0; gi#gf; $[((#gf)>0)&((gf@0)="/"); "/"; "."]]
gd:$[(gd~"/"); ""; gd]
. "\\l ",(gd,"/load.k")
keval:{[] . .k.gkapl.kevsrc}
wsline:{[tr] .k.gkapl.wscmd[tr]}
/ gkapl.k -- pure-K loader / REPL.
/ Run: bin/gkapl  or  GKPATH=.. gk -q gkapl.k  or  gk -q gkapl.k -- script.apl
/ Default mode is APL.  A line containing just the backslash character toggles to K (gk) mode and back.
dep:0
qst:0
acc:""
err:0
infile:0
rfp:""
rfln:0
kmode:0
emptyc:0
quiet:0
qv:getenv "GKAPL_QUIET"
if[~(nul~qv); quiet:1]
tov:{[s] $[(4:s)=3; ,s; s]}
seq:{[a;b] (tov a)~tov b}
sendraw:{[s] gkapl.send[tov s]}
trim:{[s] bs:ic s; n:#bs; $[(n=0); ""; trimc[bs;n]]}
trimc:{[bs;n] a:0; while[(a<n)&(((bs@a)=32)|((bs@a)=9)|((bs@a)=13)); a+:1]; b:n; while[(b>a)&(((bs@(b-1))=32)|((bs@(b-1))=9)|((bs@(b-1))=13)); b-:1]; $[(a<b); ci bs@(a+!((b-a))); ""]}
bdel:{[line;st] bs:ic line; n:#bs; i:0; d:0; while[i<n; b:bs@i; s0:st; if[s0=1; nxt:$[((i+1)<n); bs@(i+1); 0]; if[b=39; if[nxt=39; i+:1]; if[~(nxt=39); st:0]]; i+:1]; if[s0=0; if[b=39; st:1]; if[b=123; d+:1]; if[b=125; d-:1]; if[b=226; if[((i+2)<n); if[((bs@(i+1))=141)&((bs@(i+2))=157); i:n]]]; i+:1]]; (d;st)}
proc:{[line] brc:bdel[line;qst]; dep::dep+(brc@0); qst::brc@1; acc::acc,line,"\n"; if[(~(dep>0))&(qst=0); chunk:acc; acc::""; dep::0; qst::0; if[infile=1; gkapl.eraset[(rfp,":",($rfln),": ")]]; gkapl.run[chunk]; if[gkapl.runbad=1; err::1]]; 0}
isquit:{[tr] seq[tr;")OFF"]|seq[tr;")off"]|seq[tr;"\\\\"]}
kfix:{[line] bs:ic line; n:#bs; i:0; while[(i<n)&((bs@i)=32); i+:1]; j:i; go:1; while[(j<n)&go; b:bs@j; al:(((b>64)&(b<91))|((b>96)&(b<123))|((b>47)&(b<58))|(b=95)); if[al; j+:1]; if[~al; go:0]]; r:0; if[(j>i)&(j<n); if[(bs@j)=58; if[~(((j+1)<n)&((bs@(j+1))=58)); line:ci ((bs@(!j)),58,58,(bs@(j+1+!((n-j)-1)))); r:1]]]; (line;r)}
krun:{[line] fr:kfix line; fx:fr@0; was:fr@1; gkapl.kevset[fx]; r:@[keval;0;:]; if[(r@0)=1; gkapl.send[tov r@1]; gkapl.send["\n"]]; if[(r@0)=0; if[was=0; s:5: r@1; s:tov s; if[((#s)>0); gkapl.send[s]; gkapl.send["\n"]]]]; 0}
gkset:{[tr] bs:ic tr; n:#bs; r:0; if[n>1; if[(bs@0)=92; b:bs@1; if[(b=112)|(b=122)|(b=106); r:1]]]; r}
rl:{[] go:1; while[go; if[quiet=0; sendraw[$[kmode=1; "k) "; $[(dep>0)|((#acc)>0); "      .."; "      "]]]]; line:0:""; if[(#line)=0; emptyc::emptyc+1; if[(~(emptyc<3)); go:0]]; if[(#line)>0; emptyc::0]; if[(go)&(((#line)>0)|(dep>0)|(qst>0)); tr:trim line; iff:0; if[((#tr)>0)&(((ic tr)@0)=41); wr:wsline tr; if[(wr>0); iff:1; if[(wr=2); err::1]]]; if[gkset[tr]; gkapl.kevset[tr]; gx:@[keval;0;:]; if[(gx@0)=1; gkapl.send[(gx@1),"\n"]]; iff:1]; if[seq[tr;"\\"]; kmode::1-kmode; iff:1]; if[~iff; if[kmode=1; if[isquit[tr]; go:0]; if[~isquit[tr]; krun line]]; if[kmode=0; if[isquit[tr]; go:0]; if[~(isquit[tr]); if[((#tr)>0)|(dep>0)|(qst>0); proc line]]]]]]; 0}
rf:{[] p:.z.i@0; gkapl.gksetcur[gkapl.gkdir p]; ls:0:p; n:#ls; i:0; infile::1; rfp::p; while[(i<n)&(err=0); line:ls@i; if[((#line)>0)|(dep>0)|(qst>0); hd:0; if[(dep=0)&(qst=0); trl:trim line; if[(#trl)>0; if[(((ic trl)@0)=41); wr:wsline trl; if[wr>0; hd:1; if[wr=2; err::1]]]]]; if[hd=0; if[(dep=0)&(qst=0); rfln::i+1]; proc line]]; i+:1]; if[((#acc)>0)&(err=0); gkapl.eraset[(rfp,":",($rfln),": ")]; gkapl.run[acc]; if[gkapl.runbad=1; err::1]]; 0}
service:0
if[(#.z.i)>0; rf[]]
if[(#.z.i)=0; j:rl[]]
if[service=0; exit err]
