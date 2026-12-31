/ script.k — script engine: chunking, runfile, and gk directive pass-through.
/ gkstrim and gksbdel are the one multiline scanner. gkapl.k's REPL uses them too.

gkstrimc:{[bs;n]if[1; a:0; while[(a<n)&(((bs@a)=32)|((bs@a)=9)|((bs@a)=13)); a+:1]; b:n; while[(b>a)&(((bs@(b-1))=32)|((bs@(b-1))=9)|((bs@(b-1))=13)); b-:1]; :($[(a<b); ci bs@(a+!((b-a))); ""])]}

gkstrim:{[s]if[1; bs:ic s; n:#bs; :($[(n=0); ""; gkstrimc[bs;n]])]}

gksbdel:{[line;st]if[1; bs:ic line; n:#bs; i:0; d:0; while[i<n; b:bs@i; s0:st; if[s0=1; nxt:$[((i+1)<n); bs@(i+1); 0]; if[b=39; if[nxt=39; i+:1]; if[~(nxt=39); st:0]]; i+:1]; if[s0=0; if[b=39; st:1]; if[b=123; d+:1]; if[b=125; d-:1]; if[b=226; if[((i+2)<n); if[((bs@(i+1))=141)&((bs@(i+2))=157); i:n]]]; i+:1]]; :((d;st))]}

gkisquit:{[tr] $[(tr~")OFF")|(tr~")off")|(tr~ci 92 92); 1; 0]}

gkset:{[tr]if[1; bs:ic tr; n:#bs; r:0; if[n>1; if[(bs@0)=92; b:bs@1; if[(b=112)|(b=122)|(b=106); r:1]]]; :(r)]}

gkeval:{[] . .k.gkapl.kevsrc}

/ A \p line and ⎕pp share sPP. gk has already applied the command when this runs.
ppsync:{[tr]if[1; bs:ic tr; n:#bs; if[n<2; :0]; if[~((bs@0)=92); :0]; if[~((bs@1)=112); :0]; rest:gkstrim 2_tr; if[(#rest)=0; :0]; rb:ic rest; m:#rb; i:0; c:0; while[i<m; b:rb@i; if[(b>47)&(b<58); c+:1; i+:1]; if[~((b>47)&(b<58)); i:m]]; if[c=0; :0]; num:c#rest; ev:@[.;num;:]; if[(ev@0)=1; :0]; ppapply ev@1; :(0)]}

gkdirect:{[tr]if[1; .k.gkapl.kevset[tr]; gx:@[.k.gkapl.gkeval;0;:]; if[(gx@0)=1; senderr[(gx@1),"\n"]; :gx@0]; ppsync tr; :(0)]}


runfile:{[p]if[1; rp:gkfindread p; if[rp~""; senderr[(")runfile error: file not found: "),p,"\n"]; :1]; hit:0; hi:0; while[hi<#gkfiles; if[(gkfiles@hi)~rp; hit:1]; hi+:1]; if[hit=1; if[runemitted=0; senderr[erloc,"runfile recursion: ",rp,"\n"]]; runemitted::1; :1]; ls:0:cvec rp; n:#ls; oldcur:gkcur; oldcurf:gkcurf; oldloc:erloc; oldfiles:gkfiles; gkfiles::gkfiles,,rp; gkcur::gkdir rp; gkcurf::gkjoin[gkdir rp;gkbase rp]; dep:0; qst:0; acc:""; fln:1; bad:0; stop:0; i:0; while[(i<n)&(bad=0)&(stop=0); line:ls@i; if[((#line)>0)|(dep>0)|(qst>0); hd:0; if[(dep=0)&(qst=0); tr:gkstrim line; if[(#tr)>0; if[gkisquit tr; stop:1; hd:1]; if[hd=0; if[(((ic tr)@0)=41); wr:wscmd tr; if[wr>0; hd:1; if[wr=2; bad:1]]]]; if[(hd=0)&(bad=0)&(stop=0); if[gkset tr; gx:gkdirect tr; if[gx=1; bad:1]; hd:1]]]]; if[(hd=0)&(bad=0)&(stop=0); if[(dep=0)&(qst=0); fln:i+1]; brc:gksbdel[line;qst]; dep:dep+(brc@0); qst:brc@1; acc:acc,line,"\n"; if[(~(dep>0))&(qst=0); erloc::(rp,":",($fln),": "); emitrun[acc]; if[runbad=1; bad:1]; acc:""; dep:0; qst:0]]]; i+:1]; if[((#acc)>0)&(bad=0)&(stop=0); erloc::(rp,":",($fln),": "); emitrun[acc]; if[runbad=1; bad:1]]; gkcur::oldcur; gkcurf::oldcurf; erloc::oldloc; gkfiles::oldfiles; :(bad)]}

Qrunfile:({[x]if[1; r:runfile x; if[r=1; ' ("runfile error: ",x)]; :(nul)]};monoerr)
