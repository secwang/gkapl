\d gkapl
\l gkapl/tab.k
\l gkapl/lex.k
\l gkapl/prim.k
\l gkapl/ops.k
\l gkapl/comp.k
\l gkapl/run.k
\l gkapl/builtins.k
\l gkapl/crypto.k
\d .k.gkapl
\l gkapl/sys.k
\l gkapl/display.k
\l gkapl/gkapldb.k
\d .k.gkapl
\l gkapl/sql.k
\d .k.gkapl
/ autoload APL-facing gkapldb entry (gkapldb.gkapl) if present
shfirst:{[cmd] r:"" 8:cmd; ls:r@1; $[((4:ls)=(-3)); ls; $[((#ls)>0); ls@0; ""]]}
dbghas:{[p] r:"" 8:("test -f ",shq[cvec p]); $[(r@0)=0; 1; 0]}
dbgstrip:{[s] n:#s; r:s; if[n>1; if[((0j+ic cvec s)@0)=34; r:1_(-1)_s]]; r}
dbgdirs:{[] g:getenv "GKPATH"; if[nul~g; g:""]; g:dbgstrip[cvec g]; o:kv 0#0; cur:""; i:0; n:#g; bs:0j+ic cvec g; while[i<n; b:bs@i; if[b=58; o:o,,cur; cur:""]; if[~(b=58); cur:cur,bmap[b]]; i+:1]; o:o,,cur; o}
dbgloc:{[fn] fp:.z.filepath; d1:shfirst["dirname ",shq[cvec fp]]; d2:shfirst["dirname ",shq[d1]]; ps:kv 0#0; ps:ps,,"gkapl/",fn; ps:ps,,fn; ps:ps,,(d1,"/",fn); ps:ps,,(d2,"/",fn); gd:dbgdirs[]; i:0; while[i<#gd; if[(#(gd@i))>0; ps:ps,,((gd@i),"/gkapl/",fn)]; i+:1]; i:0; found:""; while[i<#ps; if[(#found)=0; if[dbghas[ps@i]; found:ps@i]]; i+:1]; found}
dbgp:dbgloc["gkapldb.gkapl"]
if[(#dbgp)>0; runstr[jl[0:cvec dbgp]]]
up:dbgloc["utils.gkapl"]
if[(#up)>0; runstr[jl[0:cvec up]]]
dfp:dbgloc["dfns.gkapl"]
if[(#dfp)>0; runstr[jl[0:cvec dfp]]]

/ direct gk bindings for hot gkapldb APL wrappers
\d .k.gkapl
Vgdbq5fget:({[x] .k.gkapldb.get[x]}; {[x;y] .k.gkapldb.opdo["get";(x;y)]})
Vgdbq5fset:({[x] .k.gkapldb.opdo["set";x]}; {[x;y] .k.gkapldb.set[x;y]})
Vgdbq5fins:({[x] .k.gkapldb.opdo["ins";x]}; {[t;r] .k.gkapldb.ins[t;r]})
Vgdbq5fsel:({[x] .k.gkapldb.opdo["sel";x]}; {[t;s] .k.gkapldb.sel[t;s@0;s@1;s@2]})
Vgdbq5fxasc:({[x] .k.gkapldb.opdo["xasc";x]}; {[t;c] .k.gkapldb.xasc[t;c]})
Vgdbq5fxdesc:({[x] .k.gkapldb.opdo["xdesc";x]}; {[t;c] .k.gkapldb.xdesc[t;c]})
Vgdbq5fupd:({[x] .k.gkapldb.opdo["upd";x]}; {[t;s] .k.gkapldb.upd[t;s@0;s@1]})
Vgdbq5fdlt:({[x] .k.gkapldb.opdo["dlt";x]}; {[t;m] .k.gkapldb.dlt[t;m]})
Vgdbq5frow0:({[t] .k.gkapldb.firstrow[t]}; {[x;y] '"VALENCE ERROR"})
\d .k.gkapl
