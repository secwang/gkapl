/ Classic KDB/q-style query patterns with the gkapldb core namespace.
/ Run from repository root:
/   ../gk/gk -q examples/k/gkapldb_queries.k
fp:.z.filepath
pli:0; i:0; while[i<#fp; if[(fp@i)="/"; pli:i]; i+:1]
d1:$[pli>0; pli#fp; $[((#fp)>0)&((fp@0)="/"); "/"; "."]]
pli:0; i:0; while[i<#d1; if[(d1@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#d1; $[((#d1)>0)&((d1@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
pli:0; i:0; while[i<#root; if[(root@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#root; $[((#root)>0)&((root@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
. "\\l ",(root,"/load.k")
.k.gkapl.loadlib["gkapldb"]

gdb:.k.gkapldb
t:gdb.mk[`sym`time`price`size;((`aapl`aapl`msft`goog`msft`aapl);(10j 20j 25j 15j 30j 30j);(10.5 10.7 20.0 30.0 20.2 10.6);(100j 200j 50j 80j 150j 120j))]
ref:gdb.mk[`sym`sector;((`aapl`msft`goog);(`tech`tech`tech))]
q:gdb.mk[`sym`time`bid`ask;((`aapl`aapl`msft`goog);(10j 20j 10j 15j);(10.4 10.6 19.9 29.8);(10.6 10.8 20.1 30.2))]

/ projection with a predicate function and aggregate expressions
5: "1. plain select / where"
5: gdb.sel[t;{[d] d[`size]>80};nul;(`sym`size)]

5: "2. group by sym with sum, avg, count"
r:gdb.sel[t;nul;`sym;((`total;{[d] +/d[`size]});(`avgpx;{[d] (+/d[`price])%#d[`price]});(`n;{[d] #d[`size]}))]
5: r

5: "3. having total > 200 (post-filter)"
5: gdb.sel[r;{[d] d[`total]>200};nul;(`sym`total)]

5: "4. exec aggregate"
5: gdb.exec[t;nul;nul;{[d] +/d[`size]}]

5: "5. left join with reference table"
j:gdb.lj[t;ref;`sym]
5: j

5: "6. asof join on sym/time"
aj:gdb.aj[t;q;`time;`sym]
5: gdb.xcols[aj;`sym`time`price`bid`ask]

5: "7. update / delete / insert"
u:gdb.upd[t;{[d] d[`sym]=`aapl};((`size;{[d] d[`size]+10j});(`sector;{[d] `tech}))]
5: gdb.xcols[u;`sym`size`sector]
5: gdb.xcols[gdb.dlt[u;{[d] d[`price]>20.0}];`sym`price]

5: "8. aggregate broadcast (fby)"
5: gdb.fby[t;`sym;{[d] +/d[`size]}]

5: "9. sort, metadata, serialization"
5: gdb.xdesc[t;`price]
5: gdb.meta[t]
gdb.set[`trade;t]
5: gdb.saveall["/tmp/gkapl_gdbq"]
5: gdb.dtab[`trade]
5: gdb.loadall["/tmp/gkapl_gdbq"]
5: gdb.get[`trade]
