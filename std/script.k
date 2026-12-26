/ script.k — script chunking and runfile support (standard library).

gkstrimc:{[bs;n] a:0; while[(a<n)&(((bs@a)=32)|((bs@a)=9)|((bs@a)=13)); a+:1]; b:n; while[(b>a)&(((bs@(b-1))=32)|((bs@(b-1))=9)|((bs@(b-1))=13)); b-:1]; $[(a<b); ci bs@(a+!((b-a))); ""]}

gkstrim:{[s] bs:ic s; n:#bs; $[(n=0); ""; gkstrimc[bs;n]]}

gksbdel:{[line;st] bs:ic line; n:#bs; i:0; d:0; while[i<n; b:bs@i; s0:st; if[s0=1; nxt:$[((i+1)<n); bs@(i+1); 0]; if[b=39; if[nxt=39; i+:1]; if[~(nxt=39); st:0]]; i+:1]; if[s0=0; if[b=39; st:1]; if[b=123; d+:1]; if[b=125; d-:1]; if[b=226; if[((i+2)<n); if[((bs@(i+1))=141)&((bs@(i+2))=157); i:n]]]; i+:1]]; (d;st)}

gksetcur:{[d] gkcur::d}

runfile:{[p] rp:gkfindread p; if[rp~""; send[(")runfile error: file not found: "),p,"\n"]; :1]; ls:0:cvec rp; n:#ls; oldcur:gkcur; oldloc:erloc; gkcur::gkdir rp; dep:0; qst:0; acc:""; fln:1; bad:0; i:0; while[(i<n)&(bad=0); line:ls@i; if[((#line)>0)|(dep>0)|(qst>0); hd:0; if[(dep=0)&(qst=0); tr:gkstrim line; if[(#tr)>0; if[(((ic tr)@0)=41); wr:wscmd tr; if[wr>0; hd:1; if[wr=2; bad:1]]]]]; if[(hd=0)&(bad=0); if[(dep=0)&(qst=0); fln:i+1]; brc:gksbdel[line;qst]; dep:dep+(brc@0); qst:brc@1; acc:acc,line,"\n"; if[(~(dep>0))&(qst=0); erloc::(rp,":",($fln),": "); send[runstr[acc]]; if[runbad=1; bad:1]; acc:""; dep:0; qst:0]]]; i+:1]; if[((#acc)>0)&(bad=0); erloc::(rp,":",($fln),": "); send[runstr[acc]]; if[runbad=1; bad:1]]; gkcur::oldcur; erloc::oldloc; bad}

Qrunfile:({[x] runfile x};monoerr)
