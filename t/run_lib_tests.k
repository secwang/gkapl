fp:.z.filepath
pli:0; i:0; while[i<#fp; if[(fp@i)="/"; pli:i]; i+:1]
d1:$[pli>0; pli#fp; $[((#fp)>0)&((fp@0)="/"); "/"; "."]]
pli:0; i:0; while[i<#d1; if[(d1@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#d1; $[((#d1)>0)&((d1@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
. "\\l ",(root,"/load.k")
. "\\l ",(root,"/t/harness.k")
zz: .k.gkapl.loadlib["all"]
\l t/cases_lib.k
cs:cs6
j:tst["package tests "]
exit j
