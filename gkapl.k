\l gkapl
/ gkapl.k -- pure-K loader / REPL.  Run: gk -q gkapl.k  or  gk -q gkapl.k -- script.apl
dep:0
qst:0
acc:""
sendp:{[s] gkapl.send[s]}
trim:{[s] bs:ic s; n:#bs; a:0; while[(a<n)&((bs@a)=32); a+:1]; b:n; while[(b>a)&((bs@(b-1))=32); b-:1]; ci bs@(a+!((b-a)))}
bdel:{[line;st] bs:ic line; n:#bs; i:0; d:0; while[i<n; b:bs@i; s0:st; if[s0=1; nxt:$[((i+1)<n); bs@(i+1); 0]; if[b=39; if[nxt=39; i+:1]; if[~(nxt=39); st:0]]; i+:1]; if[s0=0; if[b=39; st:1]; if[b=123; d+:1]; if[b=125; d-:1]; if[b=226; if[((i+2)<n); if[((bs@(i+1))=141)&((bs@(i+2))=157); i:n]]]; i+:1]]; (d;st)}
proc:{[line] brc:bdel[line;qst]; dep::dep+(brc@0); qst::brc@1; acc::acc,line,"\n"; if[(~(dep>0))&(qst=0); chunk:acc; acc::""; dep::0; qst::0; gkapl.run[chunk]]; 0}
isquit:{[tr] (tr~")OFF")|(tr~")off")|(tr~"\\\\")|(tr~"\\")}
rf:{[] p:.z.i@0; ls:0:p; n:#ls; i:0; while[i<n; proc ls@i; i+:1]; if[((#acc)>0); gkapl.run[acc]]; 0}
rl:{[] go:1; while[go; sendp[$[dep=0; "      "; "      .."]]; line:0:""; if[(#line)=0; go:0]; if[go; tr:trim line; if[(dep=0)&(qst=0)&isquit[tr]; go:0]; if[go&(~isquit[tr]); proc line]]]; 0}
if[(#.z.i)>0; rf[]]
if[(#.z.i)=0; rl[]]
exit 0
