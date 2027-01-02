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
. "\\l ",(root,"/t/harness.k")
zz: .k.gkapl.loadlib["all"]
\l examples/k/sql_cases.k
\l examples/k/gkapldb_cases.k
cs:cs3,cs4
j:tst["examples cases "]
exit j
