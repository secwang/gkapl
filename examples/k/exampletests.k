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
zz: .k.gkapl.loadlib["all"]
\l examples/k/sql_cases.k
\l examples/k/gkapldb_cases.k
cs:cs3,cs4
tov:{[s] $[(4:s)=3; ,s; s]}
nrm:{[s] s:tov s; bs:ic ssr[s;"¯";"-"]; out:kv 0#0; sp:1; i:0; n:#bs; while[i<n; b:bs@i; issp:((b=32)|(b=10)|(b=9)|(b=13)); if[issp=1; if[sp=0; out:out,,32]; sp:1]; if[issp=0; out:out,,b; sp:0]; i+:1]; if[((#out)>0); if[(out@((#out)-1))=32; out:(-1)_out]]; ci out}
tst:{[] n:#cs; ok:0; badn:0; i:0; while[i<n; nm:(cs@i)@0; src:(cs@i)@1; exps:(cs@i)@2; got:gkapl.runstr[src,"\n"]; okv:(nrm got)~nrm exps; if[okv; ok+:1]; if[~okv; badn+:1; gkapl.send[("FAIL ",nm,": ",src,"\n  exp: ",exps,"\n  got: ",got,"\n")]]; i+:1]; gkapl.send[("examples cases passed ",($ok),"/",($n),"\n")]; badn}
j:tst[]
exit j
