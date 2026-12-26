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
nrm:{[s] s:tov s; bs:ic ssr[s;"¯";"-"]; out:kv 0#0; hp:0; bol:1; i:0; n:#bs; while[i<n; b:bs@i; if[b=10; if[((#out)>0); if[(out@((#out)-1))=32; out:(-1)_out]]; out:out,,10; hp:0; bol:1]; if[((b=32)|(b=9)|(b=13)); if[(bol=0)&(hp=0); out:out,,32; hp:1]]; if[~((b=10)|(b=32)|(b=9)|(b=13)); out:out,,b; hp:0; bol:0]; i+:1]; go:1; while[(go)&((#out)>0); bl:out@((#out)-1); if[(bl=32)|(bl=10); out:(-1)_out]; if[~((bl=32)|(bl=10)); go:0]]; go:1; while[(go)&((#out)>0); bl:out@0; if[bl=10; out:1_out]; if[~(bl=10); go:0]]; ci out}
tst:{[] n:#cs; ok:0; badn:0; i:0; while[i<n; nm:(cs@i)@0; src:(cs@i)@1; exps:(cs@i)@2; got:gkapl.runstr[src,"\n"]; okv:(nrm got)~nrm exps; if[okv; ok+:1]; if[~okv; badn+:1; gkapl.send[("FAIL ",nm,": ",src,"\n  exp: ",exps,"\n  got: ",got,"\n")]]; i+:1]; gkapl.send[("examples cases passed ",($ok),"/",($n),"\n")]; badn}
j:tst[]
exit j
