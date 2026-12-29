/ feed. nsl tick: clients send records here; feed forwards (`tick;rec) to ticker.
/ gk cannot send on an accepted .z.w, so feed opens a client handle to tick.
/   sleep 120 | gk -q examples/k/f.k
/ Ports: GKAPL_FEED_PORT 5618, GKAPL_TICK_PORT 5615.
env:{[k;d] v:getenv k; $[nul~v; d; $[v~""; d; v]]}
pt:env["GKAPL_FEED_PORT";"5618"]
tp:env["GKAPL_TICK_PORT";"5615"]
dial:{[p] r:@[{3:x};("127.0.0.1";p);:]; while[(r@0)=1; z:"" 4:"sleep 0.05"; r:@[{3:x};("127.0.0.1";p);:]]; r@1}
isrec:{[x] (0=4:x)&((#x)>1)}
.m.g:{[x] if[x~"ping"; :"pong"]; if[~isrec x; '"feed wants a record"]; th 4:(`tick;x)}
.m.s:.m.g
. "\\m i ",pt
"" 0: "feed ",pt,"\n"
th::dial[. tp]
"" 0: "feed tick ",($th),"\n"
