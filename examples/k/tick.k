/ ticker. nsl tick: apply records, log them, publish to rdb.
/ gk cannot send on an accepted .z.w, so tick opens a client handle to rdb.
/ Date roll is checked on write and on a timer, so an idle process still closes.
/   sleep 120 | gk -q examples/k/tick.k
/ Ports: GKAPL_TICK_PORT 5615, GKAPL_RDB_PORT 5616.
/ Backup: GKAPL_TICK_DIR/tick.log  HDB: GKAPL_TICK_DIR/h/YYYYMMDD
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
pt:env["GKAPL_TICK_PORT";"5615"]
rp:env["GKAPL_RDB_PORT";"5616"]
dir:env["GKAPL_TICK_DIR";"/tmp/gkapl_tick"]
lg::dir,"/tick.log"
df::dir,"/date"
gdb.mkdir[dir]
ex:{[p] r:@[{6:x};p;:]; (r@0)=0}
dial:{[p] r:@[{3:x};("127.0.0.1";p);:]; while[(r@0)=1; z:"" 4:"sleep 0.05"; r:@[{3:x};("127.0.0.1";p);:]]; r@1}
nm:{[x] $[((4:x)=4); $x; $[((4:x)=3); ,x; x]]}
today::{[] if[ex df; ls:0:df; if[(#ls)>0; :ls@0]]; env["GKAPL_TICK_DATE";$*_gtime .z.t]}
clr::{[] ns:gdb.tabs[]; i:0; while[i<#ns; gdb.dtab[ns@i]; i+:1]}
snap::{[] ns:gdb.tabs[]; (ns;{gdb.get x}'ns)}
app::{[x] o:nm[x@0]; if[o~"set"; :gdb.set[x@1;x@2]]; if[o~"ins"; :gdb.set[x@1;gdb.ins[gdb.get[x@1];x@2]]]; '"tick bad rec"}
isrec:{[x] if[~((4:x)=0); :0]; if[(#x)<2; :0]; o:nm[x@0]; (o~"set")|(o~"ins")|(o~"tick")}
L::()
boot::{[] if[~ex lg; lg 1:L; :()]
 r:@[{1:x};lg;:]; if[(r@0)=1; lg 1:(); :()]
 L::r@1; if[(4:L)=0; {app x}'L]; L}
G::today[]
rh::0
pub::{[x] r:app x; L::L,,x; lg 1:L; if[rh>0; rh 3:(`app;x)]; r}
end::{[] if[rh>0; rh 4:(`end;)]; clr[]; L::(); lg 1:L; G::today[]; G}
roll::{[] g:today[]; if[g~G; :0]; end[]}
tk::{[u] roll[]; nul}
.m.g:{[x] if[x~"sub"; :snap[]]; if[x~"end"; :end[]]; if[isrec x; roll[]; if[(nm[x@0])~"tick"; :pub x@1]; :pub x]; . x}
.m.s:.m.g
z:boot[]
. "\\m i ",pt
"" 0: "tick ",pt,"\n"
rh::dial[. rp]
"" 0: "tick pub ",($rh),"\n"
timer (0.0$ env["GKAPL_TICK_TIMER";"1"]; tk)
