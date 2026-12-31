/ ws.k — classic APL workspace )save / )load support.
/ Workspaces are gk binary 1: files with default extension .gkws.

wsid:"gkws"
wsseq:0
wssrc:.()

wsrec:{[nm;src]if[1; wsseq::wsseq+1; k:`$nm; wssrc::@[wssrc;k;:;(wsseq;src)]; :(0)]}

wshasfn:{[v]if[1; t:4:v; if[t=7; :1]; if[t=0; i:0; n:#v; while[i<n; if[wshasfn v@i; :1]; i+:1]; :0]; if[t=5; ks:!v; i:0; while[i<#ks; if[wshasfn v[ks@i]; :1]; i+:1]; :0]; :(0)]}

wssetvar:{[k;v]if[1; @[`.k.gkapl;k;:;v]; :(1)]}

wsisws:{[bs;i]if[1; if[(i<0)|~((i<(#bs))); :0]; b:bs@i; :((b=32)|(b=9)|(b=13))]}

wstrim:{[s]if[1; bs:ic s; n:#bs; a:0; while[(a<n)&wsisws[bs;a]; a+:1]; b:n; while[(b>a)&wsisws[bs;b-1]; b-:1]; :($[(a<b); ci bs@(a+!((b-a))); ""])]}

wswordend:{[bs;i]if[1; n:#bs; j:i; while[(j<n)&~wsisws[bs;j]; j+:1]; :(j)]}

wslc:{[s]if[1; bs:ic s; o:""; i:0; n:#bs; while[i<n; b:bs@i; if[(b>64)&(b<91); b+:32]; o:o,ci b; i+:1]; :(o)]}

wssuffix:{[s;x]if[1; n:#s; m:#x; if[n<m; :0]; :(((s@((n-m)+!m))~x))]}

wspath:{[s]if[1; s:wstrim s; if[wssuffix[s;".gkws"]; :s]; :(s,".gkws")]}

wserr:{[e]if[1; t:4:e; :($[(t=3); ,e; $[(t=(-3)); e; $e]])]}

wsdowrite:{[p]if[1; (p@0) 1:p@1; :(1)]}

wsdoread:{[p] 1:p}

wsvars:{[ns]if[1; ks:!ns; vars:.(); i:0; while[i<#ks; k:ks@i; sb:$k; isv:0; if[(#sb)>0; if[(((ic sb)@0)=86); isv:1]]; if[isv=1; vars[k]:ns[k]]; i+:1]; :(vars)]}

wseval:{[s] . s}

wshome:{[v]if[1; t:4:v; if[t=7; s:@[{5:x};v;:]; if[(s@0)=0; src:s@1; if[((4:src)=(-3))&((#src)>0); r:@[wseval;src;:]; if[(r@0)=0; :r@1]]]; :v]; if[t=0; n:#v; out:kv(n#0); i:0; while[i<n; out[i]:wshome[v@i]; i+:1]; :out]; if[t=5; ks:!v; out:.(); i:0; while[i<#ks; k:ks@i; out[k]:wshome[v[k]]; i+:1]; :out]; :(v)]}

wssave:{[p;arg]if[1; snd:send; ns:.k.gkapl; vars:wsvars ns; ws:.(); ws[`format]:`gkaplws; ws[`version]:1j; ws[`wsid]:arg; ws[`vars]:vars; ws[`dfninner]:ns[`dfninner]; ws[`dfnctx]:ns[`dfnctx]; ws[`dfnisop]:ns[`dfnisop]; ws[`dfnar]:ns[`dfnar]; ws[`dfnouter]:ns[`dfnouter]; ws[`wssrc]:ns[`wssrc]; ws[`wsseq]:ns[`wsseq]; r:@[wsdowrite;(p;ws);:]; if[(r@0)=1; snd[(")save error: "),(wserr r@1),"\n"]; :2]; wsid::arg; snd[("Saved "),p,"\n"]; :(1)]}

wsload:{[p;arg]if[1; snd:send; r:@[wsdoread;p;:]; if[(r@0)=1; snd[(")load error: "),(wserr r@1),"\n"]; :2]; ws:r@1; if[~((4:ws)=5); snd[")load error: not a gkapl workspace\n"]; :2]; fmt:ws[`format]; if[~(fmt~`gkaplws); snd[")load error: not a gkapl workspace\n"]; :2]; vars:ws[`vars]; vks0:!vars; vk0:0; while[vk0<#vks0; kk0:vks0@vk0; vars[kk0]:wshome[vars[kk0]]; vk0+:1]; ns:ws[`dfninner]; nc:ws[`dfnctx]; no:ws[`dfnisop]; na:ws[`dfnar]; nu:ws[`dfnouter]; nwi:ws[`wsid]; old:.k.gkapl; new:.(); ks:!old; i:0; while[i<#ks; k:ks@i; sb:$k; isv:0; if[(#sb)>0; if[(((ic sb)@0)=86); isv:1]]; if[isv=0; new[k]:old[k]]; i+:1]; vks:!vars; i:0; while[i<#vks; k:vks@i; new[k]:vars[k]; i+:1]; cnt:#ns; new[`dfninner]:ns; new[`dfnctx]:nc; new[`dfnisop]:no; new[`dfnar]:na; new[`dfnouter]:nu; new[`dfnval]:cnt#,nul; new[`dfnsrc]:cnt#,nul; new[`dfnep]:cnt#-1j; new[`libloaded]:.(); new[`wsid]:nwi; wsrc:.(); if[~(nul~ws[`wssrc]); wsrc:ws[`wssrc]]; wq:0; if[~(nul~ws[`wsseq]); wq:ws[`wsseq]]; new[`wssrc]:wsrc; new[`wsseq]:wq; .k.gkapl:new; sks:!wsrc; if[(#sks)>0; ords:<{wsrc[x][0]}'sks; ri:0; while[ri<#sks; rk:sks@(ords@ri); re:wsrc[rk]; rv:vars[rk]; if[~(nul~rv); if[wshasfn[rv]; if[(#(re@1))>0; rr:@[wseval;re@1;:]; if[(rr@0)=0; wssetvar[rk;rr@1]]]]]; ri+:1]]; snd[("Loaded "),p,"\n"]; :(1)]}

wscmd:{[tr]if[1; bs:ic tr; n:#bs; i:0; while[(i<n)&wsisws[bs;i]; i+:1]; if[i=n; :0]; if[~((bs@i)=41); :0]; i+:1; while[(i<n)&wsisws[bs;i]; i+:1]; if[i=n; :0]; j:wswordend[bs;i]; if[j=i; :0]; cmd:wslc[ci bs@(i+!((j-i)))]; if[~((cmd~"save")|(cmd~"load")); :0]; arg:""; if[j<n; arg:wstrim[ci bs@(j+!((n-j)))]]; if[(#arg)=0; arg:wsid]; p:wspath[arg]; if[cmd~"save"; :wssave[gkwritepath p;arg]]; rp:gkfindread p; if[rp~""; rp:p]; :(wsload[rp;arg])]}
