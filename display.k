/ display.k -- Unicode boxed display renderer for display/displays/displayr
/ Loaded into .k.gkapl by load.k; APL wrappers live in dfns.gkapl.

dnl:ci 10

/ visual width: count UTF-8 lead/ASCII bytes (not continuation bytes)
dw:{[s] bs:0j+ic cvec s; n:#bs; c:0; i:0; while[i<n; b:bs@i; if[(b<128)|(b>191); c+:1]; i+:1]; c}

dsp:{[n] $[n>0; n#" "; ""]}
drep:{[s;n] n:0|n; o:""; i:0; while[i<n; o:o,s; i+:1]; o}
dpadr:{[s;w] n:w-dw s; $[n>0; s,drep[" ";n]; s]}
dpadl:{[s;w] n:w-dw s; $[n>0; drep[" ";n],s; s]}

dstr:{[v] o:""; i:0; n:#v; while[i<n; if[i>0; o:o," "]; o:o,$(v@i); i+:1]; o}

dpadlines:{[ls;w] n:#ls; o:kv 0#0; i:0; while[i<n; o:o,,dpadr[ls@i;w]; i+:1]; o}
dpprefix:{[ls;p] n:#ls; o:kv 0#0; i:0; while[i<n; o:o,,p,(ls@i); i+:1]; o}

dprod:{[v] p:1; i:0; n:#v; while[i<n; p:p*v@i; i+:1]; p}
dsum:{[v] s:0; i:0; n:#v; while[i<n; s:s+v@i; i+:1]; s}
dcoord:{[sh;i] r:#sh; idx:kv(r#0); k:r-1; while[~(k<0); d:sh@k; idx[k]:i!d; i:i div d; k-:1]; idx}
dcellr:{[x;idx] y:x; i:0; n:#idx; while[i<n; y:y@(idx@i); i+:1]; y}

dkind:{[x]
  sh:^x; rk:#sh; t:4:x;
  if[rk=0; :0];
  if[~((t=0)); :1];
  if[rk=1;
    all:1; i:0; n:sh@0;
    while[i<n; if[~((4:(x@i))>0); all:0]; i+:1];
    :$[all=1; 1; 2]];
  all:1; i:0; n:sh@0;
  while[i<n; if[~((dkind[x@i])=1); all:0]; i+:1];
  :$[all=1; 1; 2]}

dchar:{[x;rk;sh]
  t:4:x;
  if[(t=3)|(t=-3); :1];
  if[~((t=0)); :0];
  if[(dprod sh)=0; :0];
  rows:1; cols:sh@0;
  if[rk=2; rows:sh@0; cols:sh@1];
  if[rk>2; cols:sh@(rk-1); rows:dprod[(-1)_sh]];
  lsh:(-1)_sh;
  ok:1; r:0;
  while[(r<rows)&(ok=1);
    c:0;
    while[(c<cols)&(ok=1);
      if[rk=1; v:dcellr[x;,c]];
      if[1<rk; v:dcellr[x;((dcoord[lsh;r]),c)]];
      if[~((4:v)=3); ok:0];
      c+:1];
    r+:1];
  ok}

dfmt1:{[v]
  t:4:v;
  if[t=3; :cvec v];
  if[t=4; :$v];
  if[t=5; :"[dict]"];
  if[t=6; :" "];
  if[t=7; :"[fn]"];
  :cvec fmtsc v}

dscontent:{[x;rk;sh;ch]
  cols:1; rows:1;
  if[rk=1; cols:sh@0; rows:1];
  if[rk=2; rows:sh@0; cols:sh@1];
  if[rk>2; cols:sh@(rk-1); rows:dprod[(-1)_sh]];
  if[ch=1;
    lines:kv 0#0; r:0;
    while[r<rows;
      line:"";
      c:0;
      while[c<cols;
        if[rk=1; v:dcellr[x;,c]; line:line,cvec v];
        if[1<rk; v:dcellr[x;((dcoord[(-1)_sh;r]),c)]; line:line,cvec v];
        c+:1];
      if[(#line)=0; line:" "];
      lines:lines,,line;
      r+:1];
    w:0; i:0; while[i<#lines; if[(dw lines@i)>w; w:dw lines@i]; i+:1]; w:w|1;
    :(dpadlines[lines;w];w)];
  cells:kv 0#0; cw:kv(cols#0);
  r:0;
  while[r<rows;
    c:0;
    while[c<cols;
      if[rk=1; v:dcellr[x;,c]];
      if[1<rk; v:dcellr[x;((dcoord[(-1)_sh;r]),c)]];
      s:dfmt1 v;
      cells:cells,,s;
      if[(dw s)>(cw@c); cw[c]:dw s];
      c+:1];
    r+:1];
  lines:kv 0#0;
  r:0;
  while[r<rows;
    line:"";
    c:0;
    while[c<cols;
      s:cells@((r*cols)+c);
      if[c>0; line:line," "];
      line:line,dpadl[s;cw@c];
      c+:1];
    if[(#line)=0; line:" "];
    lines:lines,,line;
    r+:1];
  w:0; i:0; while[i<#lines; if[(dw lines@i)>w; w:dw lines@i]; i+:1]; w:w|1;
  (dpadlines[lines;w];w)}

dscalar:{[x]
  s:dfmt1 x; t:4:x; w:1|dw s;
  top:w#" ";
  mid:dpadr[s;w];
  und:$[(t=3); dpadr["-";w]; w#" "];
  ((top;mid;und);w;3;"";^x;0)}

dbox:{[lines;w;typ;sh;mode;kind;depth]
  rk:#sh;
  st:""; mk:"→";
  if[mode=1;
    st:dstr sh;
    if[w<(2+dw st); w:2+dw st];
    lines:dpadlines[lines;w];
    ti:"→─",st;
    ti:ti,drep["─";(w-dw ti)|0]];
  if[~((mode=1));
    if[mode=2; mk:$(sh@(rk-1))];
    if[w<dw mk; w:dw mk];
    lines:dpadlines[lines;w];
    ti:mk,drep["─";(w-dw mk)|0]];
  bm:typ;
  if[(mode=2)&(kind=2); bm:"¯",$depth];
  if[w<dw bm; w:dw bm];
  lines:dpadlines[lines;w];
  if[mode=1;
    ti:"→─",st;
    ti:ti,drep["─";(w-dw ti)|0]];
  if[~((mode=1));
    ti:mk,drep["─";(w-dw mk)|0]];
  bi:bm,drep["─";(w-dw bm)|0];
  lfw:1;
  if[(mode=2)&(1<rk); lfw:dw[$(sh@0)]; if[lfw<1; lfw:1]];
  top:$[lfw=1; "┌",ti,"┐"; ((lfw-1)#" "),"┌",ti,"┐"];
  bot:$[lfw=1; "└",bi,"┘"; ((lfw-1)#" "),"└",bi,"┘"];
  o:kv 0#0; o:o,,top;
  h:#lines; i:0;
  while[i<h;
    lf:"│";
    if[~((mode=2)); if[(1<rk)&(i=0); lf:"↓"]];
    if[mode=2;
      if[(1<rk)&(i=0); lf:$(sh@0)];
      if[lfw>1; lf:dpadr[lf;lfw]];
    ];
    o:o,,((dpadr[lf;lfw]),(lines@i),"│");
    i+:1];
  o:o,,bot;
  o}

dnested:{[x;mode;sh;rk]
  rows:1; cols:sh@0;
  if[rk>1; cols:sh@(rk-1); rows:dprod[(-1)_sh]];
  lsh:(-1)_sh;
  n:rows*cols;
  if[n=0;
    lines:(," ");
    w:1;
    dep:1;
    b:dbox[lines;w;"∊";sh;mode;2;dep];
    :(b;(dw b@0);#b;"∊";sh;dep)];
  blocks:kv 0#0;
  cw:kv(cols#0); rh:kv(rows#0);
  maxd:0;
  r:0;
  while[r<rows;
    c:0;
    while[c<cols;
      path:$[rk=1; ,c; ((dcoord[lsh;r]),c)];
      v:dcellr[x;path];
      bl:drender[v;mode];
      blocks:blocks,,bl;
      bw:bl@1; dbh:bl@2; dbd:bl@5;
      if[bw>(cw@c); cw[c]:bw];
      if[dbh>(rh@r); rh[r]:dbh];
      if[dbd>maxd; maxd:dbd];
      c+:1];
    r+:1];
  lines:kv 0#0;
  r:0;
  while[r<rows;
    h:rh@r; k:0;
    while[k<h;
      line:" ";
      c:0;
      while[c<cols;
        bl:blocks@((r*cols)+c);
        s:(cw@c)#" ";
        if[k<(bl@2); s:dpadr[(bl@0)@k;cw@c]];
        line:line,s;
        if[c<(cols-1); line:line," "];
        c+:1];
      line:line," ";
      lines:lines,,line;
      k+:1];
    r+:1];
  w:dsum[cw]+cols+1;
  lines:dpadlines[lines;w];
  dep:1+maxd;
  b:dbox[lines;w;"∊";sh;mode;2;dep];
  (b;(dw b@0);#b;"∊";sh;dep)}

drender:{[x;mode]
  kd:dkind x;
  if[kd=0; :dscalar x];
  sh:^x; rk:#sh;
  if[kd=1;
    ch:dchar[x;rk;sh];
    rr:dscontent[x;rk;sh;ch];
    lines:rr@0; w:rr@1;
    typ:$[ch=1; "─"; "~"];
    if[mode=2; lines:dpprefix[lines;" "]; w:w+1];
    b:dbox[lines;w;typ;sh;mode;1;1];
    :(b;(dw b@0);#b;typ;sh;1)];
  :dnested[x;mode;sh;rk]}

dshow:{[x;mode]
  b:drender[x;mode];
  ls:b@0;
  n:#ls; o:""; i:0;
  while[i<n; if[i>0; o:o,dnl]; o:o,(ls@i); i+:1];
  o}

Qdisplay:({[x] dshow[x;0]};monoerr)
Qdisplays:({[x] dshow[x;1]};monoerr)
Qdisplayr:({[x] dshow[x;2]};monoerr)
