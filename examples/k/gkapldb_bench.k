/ gkapldb core benchmark: functional query/sort/join/fby on a synthetic table.
/ Run from repository root:
/   ./bin/gk -q examples/k/gkapldb_bench.k
/   ./examples/k/bench_compare.sh   (same workload vs DuckDB)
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
md:{[x;y] x-y*x div y}
n:100000
i:!n
syms:`a`b`c`d`e`f`g`h`i`j
t:gdb.mk[`sym`grp`qty`px`tm;((syms@(md[i;10]));(md[i;100]);(md[i*17;1000]);(10.0+(md[i*37;10000])*0.01);(md[i*13;100000]))]

pr:{[s] "" 0: s,"\n"}
pr["rows: ",$n]

pr["build table"]
\t t:gdb.mk[`sym`grp`qty`px`tm;((syms@(md[i;10]));(md[i;100]);(md[i*17;1000]);(10.0+(md[i*37;10000])*0.01);(md[i*13;100000]))]

pr["filter + project (sel)"]
\t r:gdb.sel[t;{[d] d[`qty]>500};nul;(`sym`qty)]
pr["  rows: ",$#r[`sym]]

pr["group by sym (sum, avg, count)"]
\t g:gdb.sel[t;nul;`sym;((`total;{[d] +/d[`qty]});(`avgpx;{[d] (+/d[`px])%#d[`px]});(`n;{[d] #d[`qty]}))]
pr["  groups: ",$#g[`sym]]

pr["sort desc by qty (xdesc)"]
\t s:gdb.xdesc[t;`qty]

pr["left join with 10-row dimension table"]
dim:gdb.mk[`sym`sector;((syms);(10#`tech))]
\t j:gdb.lj[t;dim;`sym]
pr["  rows: ",$#j[`sector]]

pr["fby aggregate broadcast (sum qty by sym)"]
\t v:gdb.fby[t;`sym;{[d] +/d[`qty]}]
pr["  first values: ",5: v@(!5)]

pr["asof join 100k x 1k (aj on sym/tm)"]
j:!1000
q1000:gdb.mk[`sym`tm`bid;((syms@(md[j;10]));(md[j*37;100000]);(md[j;1000]))]
\t a:gdb.aj[t;q1000;`tm;`sym]
pr["  rows: ",$#a[`bid]]

pr["multi-key lj 100k x 1k unique (sym/grp)"]
m2:1000; k:!m2
t2b:gdb.mk[`sym`grp`tag;((syms@(md[k;10]));(md[k;100]);(md[k;1000]))]
\t mlj:gdb.lj[t;t2b;`sym`grp]
pr["  rows: ",$#mlj[`tag]]

pr["window join wj 100k x 10k (lookback 1000)"]
wq:gdb.mk[`sym`tm`px;((syms@(md[j;10]));(md[j*37;100000]);(10.0+(md[j*7;1000])*0.01))]
\t wr:gdb.wj[(-1000j;0j);t;wq;`tm;`sym;((`maxpx;`max;`px);(`minpx;`min;`px);(`cnt;`count;`px);(`avgpx;`avg;`px))]
pr["  rows: ",$#wr[`maxpx]]

pr["csv-like row slice (xcols)"]
\t x:gdb.xcols[g;`sym`total]
pr["  cols: ",$#!x]
