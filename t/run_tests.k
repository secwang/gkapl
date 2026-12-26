\l gkapl
\l t/cases.k
\l t/cases_tacit.k
\l examples/sql_cases.k
\l t/cases_gkapldb.k
\l t/cases_new.k
cs:cs,cs2,cs3,cs4,cs5
tov:{[s] $[(4:s)=3; ,s; s]}
stripws:{[s] s:tov s; bs:ic s; m:bs=32; m:m|(bs=10); m:m|(bs=9); m:m|(bs=13); ci bs@(&(~m))}
nrm:{[s] s:tov s; stripws ssr[s;"¯";"-"]}
tst:{[] n:#cs; ok:0; badn:0; i:0; while[i<n; nm:(cs@i)@0; src:(cs@i)@1; exps:(cs@i)@2; got:gkapl.runstr[src,"\n"]; okv:(nrm got)~nrm exps; if[okv; ok+:1]; if[~okv; badn+:1; gkapl.send[("FAIL ",nm,": ",src,"\n  exp: ",exps,"\n  got: ",got,"\n")]]; i+:1]; gkapl.send[("passed ",($ok),"/",($n),"\n")]; badn}
j:tst[]
exit j
