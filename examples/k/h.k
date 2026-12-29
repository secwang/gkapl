/ hdb. query process over GKAPL_TICK_DIR/h. Reloads partitions on each request.
/   sleep 120 | gk -q examples/k/h.k
/ Port: GKAPL_HDB_PORT 5617.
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
pt:env["GKAPL_HDB_PORT";"5617"]
dir:env["GKAPL_TICK_DIR";"/tmp/gkapl_tick"]
lod::{[] p:dir,"/h"; gdb.mkdir[p]; gdb.loadall[p]}
.m.g:{[x] if[x~"load"; :lod[]]; z:lod[]; . x}
.m.s:.m.g
z:lod[]
. "\\m i ",pt
"" 0: "hdb ",pt,"\n"
