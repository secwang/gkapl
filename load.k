\d .k.gkapl
\d .k.crypto
libk:{[p] src:.k.gkapl.gkreadtext[p]; r:@[.;src;:]; if[(r@0)=1; ' ("load error: ",p,": ",r@1)]; 1}
\d .k.gkapldb
libk:{[p] src:.k.gkapl.gkreadtext[p]; r:@[.;src;:]; if[(r@0)=1; ' ("load error: ",p,": ",r@1)]; 1}
\d .k.gkapl
/ gkapl loader: standard library (std/) loads by default; optional packages in
/ lib/<name>/<name>.gkapl are loaded explicitly with ⎕loadlib / gkapl.loadlib.
/ A sibling <name>.k backend, when present, loads automatically after the APL
/ entry.  Safe to load at any time (including repeatedly, and from any
/ namespace) from a K session: once loaded, subsequent loads are no-ops and
/ existing APL state is preserved.
glr:@[.;".k.gkapl.gkloaded";:]
gkskip:0
if[(glr@0)=0; if[(glr@1)=1; gkskip:1]]
gdbg:0
gdbgv:getenv "GKAPL_DEBUG"
if[(~(nul~gdbgv))&((#gdbgv)>0)&(~(gdbgv~,"0")); gdbg:1]
if[gkskip=0;
  gklp:.z.filepath
  gkgi:0; i:0; while[i<#gklp; if[(gklp@i)="/"; gkgi:i]; i+:1]
  gkgd:$[gkgi>0; gkgi#gklp; $[((#gklp)>0)&((gklp@0)="/"); "/"; "."]]
  gkgd:$[(gkgd~"/"); ""; gkgd]
  gkroot:gkgd
  stddir:gkroot,"/std"
  libdir:gkroot,"/lib"
  . "\\l ",(stddir,"/prim.k")
  . "\\l ",(stddir,"/ops.k")
  . "\\l ",(stddir,"/ix.k")
  . "\\l ",(stddir,"/lex.k")
  . "\\l ",(stddir,"/registry.k")
  . "\\l ",(stddir,"/gk.k")
  . "\\l ",(stddir,"/assert.k")
  . "\\l ",(stddir,"/comp.k")
  . "\\l ",(stddir,"/run.k")
  ljoin:{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
  gkcur:""
  gkcurf:""
  gkfiles:()
  runemitted:0
  gkisabs:{[p] ((#p)>0)&((((ic p)@0)=47))}
  gkdir:{[p] bs:ic p; n:#bs; l:-1; i:0; while[i<n; if[(bs@i)=47; l:i]; i+:1]; if[l<0; :"."]; if[l=0; :"/"]; ci bs@(!l)}
  gkbase:{[p] bs:ic p; n:#bs; l:-1; i:0; while[i<n; if[(bs@i)=47; l:i]; i+:1]; ci bs@((l+1)+!((n-1)-l))}
  gkjoin:{[d;p] $[(d~"."); p; $[(d~"/"); "/",p; d,"/",p]]}
  gksuffix:{[s;x] n:#s; m:#x; if[n<m; :0]; ((s@((n-m)+!m))~x)}
  gkexists:{[p] r:@[{[q] 0:q; 1};p;:]; $[((r@0)=0); 1; 0]}
  gkfindread:{[p] if[gkisabs p; if[gkexists p; :p]; :""]; if[~((gkcur~"")); if[gkexists[gkjoin[gkcur;p]]; :gkjoin[gkcur;p]]]; if[gkexists p; :p]; ""}
  gkwritepath:{[p] if[gkisabs p; :p]; if[~((gkcur~"")); :gkjoin[gkcur;p]]; p}
  gkenvdirs:{[] g:getenv "GKAPLPATH"; if[nul~g; :()]; bs:ic g; n:#bs; o:(); cur:""; i:0; while[i<n; b:bs@i; if[b=58; if[(#cur)>0; o:o,,cur; cur:""]]; if[~(b=58); cur:cur,ci b]; i+:1]; if[(#cur)>0; o:o,,cur]; o}
  gktrypkg:{[d;nm] p:gkjoin[d;(nm,"/",nm,".gkapl")]; if[gkexists p; if[~(p~gkcurf); :p]]; p:gkjoin[d;(nm,".gkapl")]; if[gkexists p; if[~(p~gkcurf); :p]]; ""}
  gkfindpkg:{[nm] if[gkisabs nm; if[gksuffix[nm;".gkapl"]; if[gkexists nm; if[~(nm~gkcurf); :nm]]; :""]; b:gkbase nm; p:gkjoin[nm;(b,".gkapl")]; if[gkexists p; if[~(p~gkcurf); :p]]; p:nm,".gkapl"; if[gkexists p; if[~(p~gkcurf); :p]]; :""]; if[gksuffix[nm;".gkapl"]; p:gkfindread nm; if[~(p~""); if[gkexists p; if[~(p~gkcurf); :p]]]; :""]; q:gktrypkg[libdir;nm]; if[~(q~""); :q]; if[~((gkcur~"")); q:gktrypkg[gkcur;nm]; if[~(q~""); :q]]; q:gktrypkg[".";nm]; if[~(q~""); :q]; ed:gkenvdirs[]; i:0; while[i<#ed; q:gktrypkg[ed@i;nm]; if[~(q~""); :q]; i+:1]; ""}
  gkkpath:{[p] r:""; if[gksuffix[p;".gkapl"]; kp:((#p)-6)#p; kp:kp,".k"; if[gkexists kp; :kp]]; r}
  gkreadtext:{[p] ljoin[0:cvec p]}
  gkloadk:{[p] src:gkreadtext p; r:@[.;src;:]; if[(r@0)=1; ' ("load error: ",p,": ",r@1)]; 1}
  gkloadkns:{[nm;p] if[nm~"gkapldb"; :.k.gkapldb.libk[p]]; gkloadk[p]}
  gkaload:{[p] old:erloc; erloc::p,": "; r:runstr[gkreadtext p]; erloc::old; if[runbad=1; if[(#runerrtext)>0; if[(#runerrtext)<#r; send[(-1*#runerrtext)_r]]; senderr[runerrtext]]; if[(#runerrtext)=0; send[r]]; ' ("load error: ",p)]; 1}
  . "\\l ",(stddir,"/script.k")
  . "\\l ",(stddir,"/builtins.k")
  .k.crypto.libk[stddir,"/crypto.k"]
  . "\\l ",(stddir,"/re.k")
  . "\\l ",(stddir,"/sys.k")
  dstrip:{[x] x}
  libloaded:.()
  libloaded[`std]:1
  libloaded[`utils]:1
  libloaded[`builtins]:1
  libloaded[`crypto]:1
  libloaded[`re]:1
  libloaded[`sys]:1
  gkmk:{[k] libloaded::@[libloaded;k;:;1]; 1}
  gkmods:("dfns";"gkapldb";"sql")
  loadone:{[x] nm:$x; simple:1; bs:ic nm; ii:0; while[ii<#bs; b:bs@ii; al:(((b>64)&(b<91))|((b>96)&(b<123))|((b>47)&(b<58))|(b=95)); if[~al; simple:0]; ii+:1]; key:`$nm; if[simple=1; if[~(nul~libloaded[key]); :1]]; if[nm~"std"; :1]; if[nm~"utils"; :1]; if[(nm~"lib")|(nm~"all"); i:0; while[i<#gkmods; loadone[gkmods@i]; i+:1]; if[simple=1; gkmk key]; :1]; p:gkfindpkg nm; if[p~""; '"UNKNOWN LIB"]; gkaload p; kp:gkkpath p; if[~(kp~""); kb:gkbase kp; gkloadkns[((#kb)-2)#kb;kp]]; if[simple=1; gkmk key]; 1}
  loadlib:{[x] tx:4:x; if[((tx=3)|(tx=(-3))|(tx=4)); loadone x; :nul]; i:0; while[i<#x; loadone[x@i]; i+:1]; nul}
  Qloadlib:({[x] loadlib x};monoerr)
  gkloaded:1
]
