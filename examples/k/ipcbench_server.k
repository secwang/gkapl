/ gkapldb process with no APL runtime. gk binary IPC.
/   gk -q examples/k/ipcbench_server.k
/ The Python bench uses examples/gkapl/ipcbench_server.gkapl, which
/ evaluates APL and also accepts a leading "k ".
/ stdin stays open so gk's repl can serve the listener.
/ .m.g is gk's default `{. x}`: a sync message is K source, like a kdb+ query.
/ Port: GKAPL_IPCBENCH_PORT (default 5613). Names in scope: gdb, t.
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
md:{[x;y] x-y*x div y}
n:100000
i:!n
syms:`a`b`c`d`e`f`g`h`i`j
t::gdb.mk[`sym`grp`qty`px`tm;((syms@(md[i;10]));(md[i;100]);(md[i*17;1000]);(10.0+(md[i*37;10000])*0.01);(md[i*13;100000]))]
pt:getenv "GKAPL_IPCBENCH_PORT"
if[nul~pt; pt:"5613"]
if[pt~""; pt:"5613"]
. "\\m i ",pt
"" 0: "ipcbench ",($#t[`sym])," rows on ",pt,"\n"
