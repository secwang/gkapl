/ rdb. nsl tick: subscribe to tick, apply published records.
/ On end, write tables to GKAPL_TICK_DIR/h/YYYYMMDD and clear the day.
/   sleep 120 | gk -q examples/k/r.k
/ Ports: GKAPL_RDB_PORT 5616, GKAPL_TICK_PORT 5615.
fp:.z.filepath
pli:0; i:0; while[i<#fp; if[(fp@i)="/"; pli:i]; i+:1]
d1:$[pli>0; pli#fp; $[((#fp)>0)&((fp@0)="/"); "/"; "."]]
pli:0; i:0; while[i<#d1; if[(d1@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#d1; $[((#d1)>0)&((d1@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
pli:0; i:0; while[i<#root; if[(root@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#root; $[((#root)>0)&((root@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
ld:root,"/lib/gkapldb/gkapldb.k"
. "\\d .k.gkapldb"
. "\\l ",.k.ld
. "\\d .k"
gdb::.k.gkapldb
env:{[k;d] v:getenv k; $[nul~v; d; $[v~""; d; v]]}
pt:env["GKAPL_RDB_PORT";"5616"]
tp:env["GKAPL_TICK_PORT";"5615"]
dir:env["GKAPL_TICK_DIR";"/tmp/gkapl_tick"]
df::dir,"/date"
ex:{[p] r:@[{6:x};p;:]; (r@0)=0}
dial:{[p] r:@[{3:x};("127.0.0.1";p);:]; while[(r@0)=1; z:"" 4:"sleep 0.05"; r:@[{3:x};("127.0.0.1";p);:]]; r@1}
nm:{[x] $[((4:x)=4); $x; $[((4:x)=3); ,x; x]]}
today::{[] if[ex df; ls:0:df; if[(#ls)>0; :ls@0]]; env["GKAPL_TICK_DATE";$*_gtime .z.t]}
clr::{[] ns:gdb.tabs[]; i:0; while[i<#ns; gdb.dtab[ns@i]; i+:1]}
lod::{[s] ns:s@0; ts:s@1; i:0; while[i<#ns; gdb.set[ns@i;ts@i]; i+:1]; ns}
isapp::{[x] (0=4:x)&((#x)=2)&((nm[x@0])~"app")}
isend::{[x] (x~"end")|((0=4:x)&((#x)>0)&((nm[x@0])~"end"))}
app::{[x] o:nm[x@0]; if[o~"set"; :gdb.set[x@1;x@2]]; if[o~"ins"; :gdb.set[x@1;gdb.ins[gdb.get[x@1];x@2]]]; '"rdb bad rec"}
G::today[]
end::{[] gdb.saveall[dir,"/h/",G]; clr[]; G::today[]; G}
.m.g:{[x] if[isend x; :end[]]; if[isapp x; :app x@1]; . x}
.m.s:{[x] if[isend x; :end[]]; if[isapp x; :app x@1]; app x}
. "\\m i ",pt
"" 0: "rdb ",pt,"\n"
wh:dial[. tp]
lod wh 4:"sub"
"" 0: "rdb sub ",($wh),"\n"
