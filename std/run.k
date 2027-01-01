/ gkapl top-level runner: lex -> parse -> compile -> eval -> print
send:{[s]if[1; s:$[(4:s)=3; ,s; s]; :("" 0: s)]}
senderr:{[s]if[1; s:$[(4:s)=3; ,s; s]; if[((#s)>0)&((ic s@((#s)-1))=10); s:(-1)_s]; r:@[{[s] "/dev/stderr" 0: s};s;:]; :($[((r@0)=1); send[s]; 1])]}
does:{[s] . s}
ct:{[a]if[1; ts:a@0; rootstmt::0; if[((#ts)>0); t:ts@0; if[(t@0)=`fn; if[((t@1)=`display)|((t@1)=`left)|((t@1)=`execute); rootstmt::1]]]; if[gdbg=0; dn:#dfninner; r:@[{pstmt[x@0;x@1]};(ts;a@1);:]; rootstmt::0; dfnrestore dn; if[(r@0)=1; ' (r@1)]; :(r@1)]; r:pstmt[ts;a@1]; rootstmt::0; :(r)]}
lr:{[s] lex s}
emsg:{[e] $[(e~"type");"DOMAIN ERROR"; $[(e~"length");"LENGTH ERROR"; $[(e~"rank");"RANK ERROR"; $[(e~"domain");"DOMAIN ERROR"; $[(e~"range");"DOMAIN ERROR"; $[(e~"value");"VALUE ERROR"; $[(e~"parse");"SYNTAX ERROR"; $[(e~"index");"INDEX ERROR"; $[(e~"valence");"VALENCE ERROR"; $[(e~"reserved");"SYNTAX ERROR"; $[(e~"int");"DOMAIN ERROR"; $[(e~"stack");"LIMIT ERROR"; $[(e~"wsfull");"WS FULL"; e]]]]]]]]]]]]]}
fmtsc0:{[x]if[1; r:nul; if[((4:x)=3); r:,x]; if[~((4:x)=3); if[x=0; r:"0"]; if[~(x=0); s:$x; r:s; if[(#s)>0; if[(ic s@0)=45; r:"¯",1_s]]]]; :(r)]}
fmti64:{[x] $[(x=jmax); "9223372036854775807"; $[(x=jmin); "¯9223372036854775808"; $[(x=jmin1); "¯9223372036854775807"; fmtsc0 x]]]}
fmtsc:{[x] $[((4:x)=8); fmti64 x; fmtsc0 x]}
fmtatom:{[x] fmtsc x}
fmtvec:{[x]if[1; r:""; if[((#x)>0); t4:4:x; fst:0; if[((t4=(-8))|(t4=8)|(t4=(-1))|(t4=1)); fst:1]; if[(t4=(-8))|(t4=8); if[(jmax in x)|(jmin in x)|(jmin1 in x); fst:0]]; if[fst=1; t:5:x; if[((#x)=1)&((ic t@0)=44); t:1_t]; if[(t4=(-8))|(t4=8); bs:ic t; if[((#bs)>0)&((bs@((#bs)-1))=106); t:(-1)_t]]; t:ssr[t;" -";" ¯"]; if[((#t)>0)&((ic t@0)=45); t:"¯",1_t]; u:" ",t," "; u:ssr[u;"¯0 ";"0 "]; r:1_(-1)_u]; if[fst=0; ess:$[(t4=(-8))|(t4=8); (fmtsc')'x; $'x]; t:,/({[s] s," "})'ess; t:(-1)_t; t:ssr[t;" -";" ¯"]; if[((#t)>0)&((ic t@0)=45); t:"¯",1_t]; u:" ",t," "; u:ssr[u;"¯0 ";"0 "]; r:1_(-1)_u]]; :(r)]}
dfnfmtsrc:{[x]if[1; t:4:x; fn:0; if[isfn x; fn:1]; if[(t=0)&((#x)>2); if[((x@0)~`dop); fn:1]]; if[fn=0; :nul]; id:fnidof x; if[id<0; :nul]; if[~(id<#dfninner); :nul]; :(dfntxt[id])]}
fmtrow:{[r]if[1; s:dfnfmtsrc r; :($[~(nul~s); s; $[((4:r)=-3); r; $[((#^r)=0); fmtsc r; fmtvec r]]])]}
fmtr:{[x] joins["\n"; fmtrow' x]}
fmtall:{[x]if[1; sh:^x; r:#sh; w:sh@(r-1); f:fl x; n:#f; if[n=0; :""]; nr:n div w; l:kv(nr#0); i:0; while[i<nr; l[i]:fmtvec[f@((i*w)+!w)]; i+:1]; :(joins["\n"; l])]}
fmtitems:{[x] joins["\n"; fmtval' x]}
fmtinlineok:{[x]if[1;
  n:#x; ok:1; i:0;
  while[(i<n)&ok;
    v:x@i; t:4:v;
    if[~((t>0)|(t=3)|(t=(-3))); if[~((#v)=0); ok:0]];
    i+:1];
  :(ok)]}
fmtinline:{[x]if[1; n:#x; out:""; i:0; while[i<n; if[i>0; out:out," "]; out:out,fmtval x@i; i+:1]; :(out)]}
fmtval0:{[x]if[1; t:4:x; :($[(t=6); ""; (t=7); 5:x; (t=5); jk jdenorm dstrip x; (t=3); ,x; (t=4); $x; (t=-3); x; (t=-4); $[((#x)=0); ""; 5:x]; (((4:x)<0)|(t=1)|(t=2)|(t=8)|(t=9)); $[((#^x)=0); fmtatom x; fmtvec x]; ((t=0)&((#^x)=1)&(fmtinlineok x)); fmtinline x; ((t=0)&(~((#fl x)=(*/^x)))); fmtitems x; (((4:x)=0)&((#^x)=2)); fmtr x; fmtall x])]}
fmtval:{[x]if[1; s:dfnfmtsrc x; :($[nul~s; fmtval0 x; s])]}
isnulv:{[x]if[1; if[(4:x)=6; :1]; if[(4:x)=0; if[(#x)=0; :0]; i:0; while[i<#x; if[~(isnulv x@i); :0]; i+:1]; :1]; :(0)]}
dwidth:{[s]if[1; r:@[{[x] +/cwidths x};s;:]; :($[(r@0)=1; #s; r@1])]}
frmtxt:{[marker]if[1;
  if[marker=0; :""];
  did:(marker div 10000)-1; cix:(marker!10000)-1;
  if[(did<0)|(~(did<#dfninner)); :""];
  cls:splitcls dfninner@did;
  if[(cix<0)|(~(cix<#cls)); :""];
  out:"  in dfn {"; pos:dwidth[out]; caret:0; n:#cls; k:0;
  while[k<n;
    if[k=cix; caret:pos];
    stxt:cltxt[cls@k];
    out:out,stxt; pos:pos+dwidth[stxt];
    if[k<(n-1); out:out," ⋄ "; pos:pos+dwidth[" ⋄ "]];
    k+:1];
  out:out,"}";
  :((out,"\n"),(caret#" "),"^\n")]}
edetail:{[st]if[1;
  pre:"";
  if[((#erloc)>0)&((#st)>0); pre:"  in: ",(cltxt st),"\n"];
  frs:();
  i:0; while[i<#dfnstack; if[(dfnstack@i)>0; frs:frs,,dfnstack@i]; i+:1];
  if[elcur>0; frs:frs,,elcur];
  out:pre; i:0;
  while[i<#frs; out:out,frmtxt[frs@i]; i+:1];
  :(out)]}
emitrun:{[s]if[1; full:runstr[s]; if[(runbad=1)&((#runerrtext)>0); if[runemitted=1; :0]; nrt:#runerrtext; if[nrt<#full; send[(-nrt)_full]]; senderr[runerrtext]; :0]; if[(#full)>0; send[full]]; :(0)]}
run:{[s] emitrun s}
dsproot:0
rootstmt:0
dspshow:{[x]if[1; dsproot::1; :(x)]}
runbad:0
erloc:""
runerrtext:""
gexitcode:nul
runstr:{[s]if[1; runbad::0; runerrtext::""; runemitted::0; lr0:@[lr;s;:]; if[(lr0@0)=1; runbad::1]; :($[((lr0@0)=1); runerrtext::$[gdbg; erloc,(emsg lr0@1),"\n"; (emsg lr0@1),"\n"]; runs[lr0@1]])]}
runs:{[ts]if[1; stmts:splitby[ts;`diamond]; ctx:mctx[1;.()]; i:0; n:#stmts; bad:0; out:""; while[(i<n)&(~bad); elcur::0; dfnstack::(); dsproot::0; st:stmts@i; if[((#st))>0; asg:0; if[assignstart[st;ctx]; asg:1]; cr:@[ct;(st;ctx);:]; if[(cr@0)=1; if[~((cr@1)~"GKAPL_EXIT"); e:$[gdbg; erloc,(emsg cr@1),"\n",edetail[st]; (emsg cr@1),"\n"]; if[runemitted=0; out:out,e]; runerrtext::e]; bad:1]; if[(cr@0)=0; src:cr@1; ev:@[does;src;:]; if[(ev@0)=1; if[~((ev@1)~"GKAPL_EXIT"); e:$[gdbg; erloc,(emsg ev@1),"\n",edetail[st]; (emsg ev@1),"\n"]; if[runemitted=0; out:out,e]; runerrtext::e]; bad:1]; if[(ev@0)=0; vres:ev@1; if[(asg=0)&(dsproot=0)&(~(nul~vres))&(~(isnulv vres)); out:out,(fmtval vres),"\n"]]]]; i+:1]; runbad::bad; :(out)]}
