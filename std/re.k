/ re.k -- regex NFA matcher in K, exposed as ⎕re / ⎕regex.
/ Pattern syntax: literals, ., ^, $, [abc], [^a-z], escapes \d \D \w \W \s \S
/ and \n \t \r \x, groups (...), alternation |, quantifiers * + ? {m} {m,} {m,n}.
/ Matching is full-string (anchored at start and end), as in nsl re.k Match.

rxat::{[p;j] $[(j<#p); p@j; -1]}
rxliteral::{[c]if[1; m:256#0; m[c]:1; :(m)]}
rxdigits::{[rxinv]if[1; m:256#0; i:48; while[i<58; m[i]:1; i+:1]; :($[rxinv=1; 1-m; m])]}
rxletters::{[rxinv]if[1; m:256#0; i:65; while[i<91; m[i]:1; i+:1]; i:97; while[i<123; m[i]:1; i+:1]; :($[rxinv=1; 1-m; m])]}
rxword::{[rxinv]if[1; m:rxletters[0]|rxdigits[0]; m[95]:1; :($[rxinv=1; 1-m; m])]}
rxspace::{[rxinv]if[1; m:256#0; m[32]:1; m[9]:1; m[10]:1; m[13]:1; :($[rxinv=1; 1-m; m])]}

rxescmask::{[c]if[1;
  if[(c=100)|(c=68); :$[c=100; rxdigits[0]; rxdigits[1]]];
  if[(c=119)|(c=87); :$[c=119; rxword[0]; rxword[1]]];
  if[(c=115)|(c=83); :$[c=115; rxspace[0]; rxspace[1]]];
  if[c=110; :rxliteral[10]];
  if[c=116; :rxliteral[9]];
  if[c=114; :rxliteral[13]];
  :rxliteral[c]]}

rxparseclass::{[p;i]if[1;
  n:#p; j:i; neg:0;
  if[(j<n)&((rxat[p;j])=94); neg:1; j+:1];
  m:256#0;
  while[(j<n)&(~((rxat[p;j])=93));
    did:0;
    if[(rxat[p;j])=92;
      if[~((j+1)<n); '"REGEX ERROR"];
      em:rxescmask[rxat[p;j+1]];
      m:m|em;
      j:j+2;
      did:1];
    if[did=0;
      c:rxat[p;j];
      inrange:0;
      if[((j+2)<n)&((rxat[p;j+1])=45)&(~((rxat[p;j+2])=93)); inrange:1];
      if[inrange=1;
        d:rxat[p;j+2];
        if[d<c; '"REGEX ERROR"];
        k:c; while[k<(d+1); m[k]:1; k+:1];
        j:j+3;
        did:1];
      if[did=0; m[c]:1; j+:1]];
  ];
  if[~(j<n); '"REGEX ERROR"];
  if[~((rxat[p;j])=93); '"REGEX ERROR"];
  if[neg=1; m:1-m];
  :((m;j+1))]}

rxparsequant::{[p;i;node]if[1;
  n:#p; j:i; nd:node;
  if[j<n;
    c:rxat[p;j];
    if[c=42; nd:(`rstar;nd); j+:1];
    if[c=43; nd:(`rplus;nd); j+:1];
    if[c=63; nd:(`rmaybe;nd); j+:1];
    if[c=123;
      j+:1;
      mn:0; got:0;
      while[(j<n)&((rxat[p;j])>47)&((rxat[p;j])<58); mn:(mn*10)+(rxat[p;j])-48; j+:1; got:1];
      if[got=0; '"REGEX ERROR"];
      mx:mn;
      if[(j<n)&((rxat[p;j])=44);
        j+:1;
        if[(j<n)&((rxat[p;j])=125); mx:-1];
        if[~((j<n)&((rxat[p;j])=125));
          mx:0; got2:0;
          while[(j<n)&((rxat[p;j])>47)&((rxat[p;j])<58); mx:(mx*10)+(rxat[p;j])-48; j+:1; got2:1];
          if[got2=0; '"REGEX ERROR"];
          if[mx<mn; '"REGEX ERROR"]]];
      if[~(j<n); '"REGEX ERROR"];
      if[~((rxat[p;j])=125); '"REGEX ERROR"];
      j+:1;
      nd:(`rrep;nd;mn;mx)];
    if[(j<n)&((rxat[p;j])=63); j+:1];
  ];
  :((nd;j))]}

rxparseatom::{[p;i]if[1;
  n:#p; j:i;
  if[~(j<n); '"REGEX ERROR"];
  c:rxat[p;j];
  if[c=40;
    r:rxparsealt[p;j+1];
    nd:r@0; j:r@1;
    if[~(j<n); '"REGEX ERROR"];
    if[~((rxat[p;j])=41); '"REGEX ERROR"];
    :(nd;j+1)];
  if[c=91;
    r:rxparseclass[p;j+1];
    :((`rcls;r@0);r@1)];
  if[c=46; :((`rcls;256#1);j+1)];
  if[c=94; :((`rbol;0);j+1)];
  if[c=36; :((`reol;0);j+1)];
  if[c=92;
    if[~((j+1)<n); '"REGEX ERROR"];
    :((`rcls;rxescmask[rxat[p;j+1]]);j+2)];
  if[(c=42)|(c=43)|(c=63)|(c=123); '"REGEX ERROR"];
  :((`rcls;rxliteral[c]);j+1)]}

rxparseseq::{[p;i]if[1;
  n:#p; o:kv 0#0; j:i; go:1;
  while[(j<n)&go;
    c:rxat[p;j];
    if[(c=41)|(c=124); go:0];
    if[go;
      r:rxparseatom[p;j];
      nd:r@0; j:r@1;
      r2:rxparsequant[p;j;nd];
      o:o,,(r2@0);
      j:r2@1]];
  nd:$[(#o)=0; (`rseq;()); $[(#o)=1; o@0; (`rseq;o)]];
  :((nd;j))]}

rxparsealt::{[p;i]if[1;
  n:#p;
  r:rxparseseq[p;i];
  parts:kv 0#0; parts:parts,,(r@0); j:r@1;
  while[(j<n)&((rxat[p;j])=124);
    j+:1;
    r:rxparseseq[p;j];
    parts:parts,,(r@0);
    j:r@1];
  nd:$[(#parts)=1; parts@0; (`ralt;parts)];
  :((nd;j))]}

rxstep::{[m;pos;txt]if[1;
  n:#txt; out:(n+1)#0; i:0;
  while[i<n;
    if[pos@i;
      if[(m@(txt@i))=1; out[i+1]:1]];
    i+:1];
  :(out)]}

rxstarfrom::{[atom;pos;txt]if[1;
  seen:pos; front:pos; go:1;
  while[go;
    nxt:rxmnode[atom;front;txt];
    new:nxt&(~seen);
    if[(1=+/new); seen:seen|new; front:new];
    if[~(1=+/new); go:0]];
  :(seen)]}

rxmnode::{[node;pos;txt]if[1;
  tag:node@0;
  if[tag~`rcls; :rxstep[node@1;pos;txt]];
  if[tag~`rbol;
    out:(#pos)#0;
    if[pos@0; out[0]:1];
    :out];
  if[tag~`reol;
    n:#txt; out:(#pos)#0;
    if[pos@n; out[n]:1];
    :out];
  if[tag~`rseq;
    nodes:node@1; cur:pos; k:0;
    while[k<#nodes;
      cur:rxmnode[nodes@k;cur;txt];
      k+:1];
    :cur];
  if[tag~`ralt;
    branches:node@1; out:(#pos)#0; k:0;
    while[k<#branches;
      out:out|rxmnode[branches@k;pos;txt];
      k+:1];
    :out];
  if[tag~`rmaybe;
    :pos|rxmnode[node@1;pos;txt]];
  if[tag~`rstar;
    :rxstarfrom[node@1;pos;txt]];
  if[tag~`rplus;
    first:rxmnode[node@1;pos;txt];
    :rxstarfrom[node@1;first;txt]];
  if[tag~`rrep;
    atom:node@1; mn:node@2; mx:node@3;
    cur:pos; k:0;
    while[k<mn;
      cur:rxmnode[atom;cur;txt];
      k+:1];
    if[mx<0; :rxstarfrom[atom;cur;txt]];
    seen:cur; front:cur; k:mn;
    while[k<mx;
      nxt:rxmnode[atom;front;txt];
      seen:seen|nxt;
      front:nxt;
      k+:1];
    :seen];
  :('"REGEX ERROR")]}

rxmatch::{[p;t]if[1;
  pat:0j+ic cvec p;
  txt:0j+ic cvec t;
  n:#pat;
  r:rxparsealt[pat;0];
  nd:r@0; j:r@1;
  if[~(j=n); '"REGEX ERROR"];
  pos:(1+#txt)#0;
  pos[0]:1;
  res:rxmnode[nd;pos;txt];
  :(res@(#txt))]}

Qre::(monoerr;{[p;t] rxmatch[p;t]})
Qregex::Qre
