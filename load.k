\d gkapl
/ gkapl loader: standard library (std/) loads by default; optional lib/ modules
/ are loaded explicitly with ⎕loadlib / gkapl.loadlib.  Safe to load at any
/ time (including repeatedly) from a K session: once loaded, subsequent loads
/ are no-ops and existing APL state is preserved.
glr:@[.;".k.gkapl.gkloaded";:]
gkskip:0
if[(glr@0)=0; if[(glr@1)=1; gkskip:1]]
if[gkskip=0;
  gklp:.z.filepath
  gi:0; i:0; while[i<#gklp; if[(gklp@i)="/"; gi:i]; i+:1]
  gd:$[gi>0; gi#gklp; $[((#gklp)>0)&((gklp@0)="/"); "/"; "."]]
  gd:$[(gd~"/"); ""; gd]
  gkroot:gd
  stddir:gkroot,"/std"
  libdir:gkroot,"/lib"
  . "\\l ",(stddir,"/tab.k")
  . "\\l ",(stddir,"/lex.k")
  . "\\l ",(stddir,"/prim.k")
  . "\\l ",(stddir,"/ops.k")
  . "\\l ",(stddir,"/comp.k")
  . "\\l ",(stddir,"/run.k")
  . "\\l ",(stddir,"/ws.k")
  cvec:{[x] $[((4:x)=3); ,x; x]}
  ljoin:{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
  gkcur:""
  gkisabs:{[p] ((#p)>0)&((((ic p)@0)=47))}
  gkdir:{[p] bs:ic p; n:#bs; l:-1; i:0; while[i<n; if[(bs@i)=47; l:i]; i+:1]; if[l<0; :"."]; if[l=0; :"/"]; ci bs@(!l)}
  gkjoin:{[d;p] $[(d~"."); p; $[(d~"/"); "/",p; d,"/",p]]}
  gksuffix:{[s;x] n:#s; m:#x; if[n<m; :0]; ((s@((n-m)+!m))~x)}
  gkexists:{[p] r:@[{[q] 0:q; 1};p;:]; $[((r@0)=0); 1; 0]}
  gkfindread:{[p] if[gkisabs p; if[gkexists p; :p]; :""]; if[~((gkcur~"")); if[gkexists[gkjoin[gkcur;p]]; :gkjoin[gkcur;p]]]; if[gkexists p; :p]; ""}
  gkwritepath:{[p] if[gkisabs p; :p]; if[~((gkcur~"")); :gkjoin[gkcur;p]]; p}
  gkenvdirs:{[] g:getenv "GKAPLPATH"; if[nul~g; :()]; bs:ic g; n:#bs; o:(); cur:""; i:0; while[i<n; b:bs@i; if[b=58; if[(#cur)>0; o:o,,cur; cur:""]]; if[~(b=58); cur:cur,ci b]; i+:1]; if[(#cur)>0; o:o,,cur]; o}
  gktrydir:{[d;nm] sufs:("";".k";".gkapl"); j:0; while[j<#sufs; fn:nm,sufs@j; p:gkjoin[d;fn]; if[gkexists p; :p]; j+:1]; ""}
  gkfindlib:{[nm] if[gkisabs nm; if[gkexists nm; :nm]; :""]; if[~((gkcur~"")); q:gktrydir[gkcur;nm]; if[~(q~""); :q]]; q:gktrydir[".";nm]; if[~(q~""); :q]; q:gktrydir[libdir;nm]; if[~(q~""); :q]; ed:gkenvdirs[]; i:0; while[i<#ed; q:gktrydir[ed@i;nm]; if[~(q~""); :q]; i+:1]; ""}
  gkreadtext:{[p] ljoin[0:cvec p]}
  gkloadk:{[p] . "\\l ",p; . "\\d .k.gkapl"; 1}
  gkaload:{[p] r:runstr[gkreadtext p]; if[runbad=1; '"load error"]; 1}
  . "\\l ",(stddir,"/script.k")
  / standard APL utility library (assert)
  gkaload (stddir,"/utils.gkapl")
  dstrip:{[x] x}
  libloaded:.()
  libloaded[`std]:1
  libloaded[`utils]:1
  kload:{[fn] gkloadk[(libdir,"/",fn)]}
  aload:{[fn] gkaload[(libdir,"/",fn)]}
  loadone:{[x] nm:$x; simple:1; bs:ic nm; ii:0; while[ii<#bs; b:bs@ii; al:(((b>64)&(b<91))|((b>96)&(b<123))|((b>47)&(b<58))|(b=95)); if[~al; simple:0]; ii+:1]; key:`$nm; if[simple=1; if[~(nul~libloaded[key]); :1]; libloaded::.[libloaded;(),key;:;1]]; if[nm~"std"; :1]; if[nm~"utils"; :1]; if[nm~"builtins"; kload "builtins.k"; :1]; if[nm~"crypto"; .k.crypto.libk[libdir,"/crypto.k"]; :1]; if[nm~"sys"; loadone "builtins"; loadone "crypto"; kload "sys.k"; :1]; if[nm~"display"; loadone "dfns"; :1]; if[nm~"re"; kload "re.k"; :1]; if[nm~"gkapldb"; loadone "sys"; .k.gkapldb.libk[libdir,"/gkapldb.k"]; aload "gkapldb.gkapl"; kload "gkapldb_glue.k"; dstrip::.k.gkapldb.stripmeta; :1]; if[nm~"sql"; loadone "sys"; kload "sql.k"; :1]; if[nm~"dfns"; loadone "sys"; aload "display.gkapl"; aload "dfns.gkapl"; :1]; if[(nm~"lib")|(nm~"all"); loadone "builtins"; loadone "crypto"; loadone "sys"; loadone "re"; loadone "gkapldb"; loadone "sql"; loadone "dfns"; :1]; p:gkfindlib nm; if[p~""; if[simple=1; libloaded::.[libloaded;(),key;:;nul]]; '"UNKNOWN LIB"]; if[gksuffix[p;".gkapl"]; gkaload p; :1]; if[gksuffix[p;".k"]; gkloadk p; :1]; gkloadk p}
  loadlib:{[x] tx:4:x; if[((tx=(-3))|(tx=3)|(tx=(-4))|(tx=4)); :loadone x]; i:0; while[i<#x; loadone[x@i]; i+:1]; 1}
  Qloadlib:({[x] loadlib x};monoerr)
  gkloaded:1
]
\d .k.crypto
libk:{[p] . "\\l ",p; 1}
\d .k.gkapldb
libk:{[p] . "\\l ",p; 1}
\d .k.gkapl
