/ gkapl core loader: language core only.  Optional modules live in lib/ and
/ are loaded explicitly with ⎕loadlib 'name' (or gkapl.loadlib["name"]).
\d gkapl
ldp:.z.filepath
li:0; i:0; while[i<#ldp; if[(ldp@i)="/"; li:i]; i+:1]
ldir:$[li>0; li#ldp; $[((#ldp)>0)&((ldp@0)="/"); "/"; "."]]
ldi:$[(ldir~"/"); ""; ldir]
. "\\l ",(ldi,"/tab.k")
. "\\l ",(ldi,"/lex.k")
. "\\l ",(ldi,"/prim.k")
. "\\l ",(ldi,"/ops.k")
. "\\l ",(ldi,"/comp.k")
. "\\l ",(ldi,"/run.k")
. "\\l ",(ldi,"/ws.k")
\d .k.gkapl
cvec:{[x] $[((4:x)=3); ,x; x]}
dstrip:{[x] x}
libdir:ldi,"/lib"
libloaded:.()
kload:{[fn] . "\\l ",(libdir,"/",fn); . "\\d .k.gkapl"; 1}
ljoin:{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
aload:{[fn] runstr[ljoin[0:cvec (libdir,"/",fn)]]; 1}
loadone:{[x] nm:$x; key:`$nm; if[~(nul~libloaded[key]); :1]; libloaded::.[libloaded;(),key;:;1]; if[nm~"builtins"; kload "builtins.k"; :1]; if[nm~"crypto"; .k.crypto.libk[libdir,"/crypto.k"]; :1]; if[nm~"sys"; loadone "builtins"; loadone "crypto"; kload "sys.k"; :1]; if[nm~"display"; loadone "dfns"; :1]; if[nm~"re"; kload "re.k"; :1]; if[nm~"utils"; aload "utils.gkapl"; :1]; if[nm~"gkapldb"; loadone "sys"; .k.gkapldb.libk[libdir,"/gkapldb.k"]; aload "gkapldb.gkapl"; kload "gkapldb_glue.k"; dstrip::.k.gkapldb.stripmeta; :1]; if[nm~"sql"; loadone "sys"; kload "sql.k"; :1]; if[nm~"dfns"; loadone "sys"; aload "display.gkapl"; aload "dfns.gkapl"; :1]; if[nm~"all"; loadone "builtins"; loadone "crypto"; loadone "sys"; loadone "display"; loadone "re"; loadone "gkapldb"; loadone "sql"; loadone "utils"; loadone "dfns"; :1]; libloaded::.[libloaded;(),key;:;nul]; '"UNKNOWN LIB"}
loadlib:{[x] tx:4:x; if[((tx=(-3))|(tx=3)|(tx=(-4))|(tx=4)); :loadone x]; i:0; while[i<#x; loadone[x@i]; i+:1]; 1}
Qloadlib:({[x] loadlib x};monoerr)
\d .k.crypto
libk:{[p] . "\\l ",p; 1}
\d .k.gkapldb
libk:{[p] . "\\l ",p; 1}
\d .k.gkapl
