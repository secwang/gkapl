/ gkapl system exposure: light APL-callable wrappers around gk facilities
/ Loaded into the gkapl namespace by load.k.
/ System functions are stored as s<lowercase-name> gk function pairs, so the
/ compiler resolves ⎕name case-insensitively and lowercase APL style works.


/ shell / curl helpers.  curl is resolved on first use, not at startup.
curlbin::nul
curlpath:{[]if[1; if[nul~curlbin; r:"" 4:"if [ -x /opt/homebrew/opt/curl/bin/curl ]; then printf %s /opt/homebrew/opt/curl/bin/curl; else command -v curl; fi"; curlbin::$[((#r)=0); ""; r@0]]; :($[nul~curlbin; ""; curlbin])]}
httpdo::{[cmd]if[1; r:"" 8:cmd; :($[(r@0)=0; jl r@1; '("HTTP ERROR: ",jl r@2)])]}
wsdo::{[cmd]if[1; r:"" 8:cmd; st:r@0; out:jl r@1; :($[((st=0)|((st=28)&((#out)>0))); out; '("WS ERROR: ",jl r@2)])]}

/ ---- file I/O ----
/ ⎕0: raw gk 0: (lines, schema/CSV, dict CSV write)
Q0::({[x] 0:cvec x};{[x;y] (cvec x) 0:cvec y})
/ ⎕fr read bytes, ⎕fw write bytes, ⎕fa append bytes
Qfr::({[x] 6:cvec x};monoerr)
Qfw::(monoerr;{[x;y] (cvec x) 6:cvec y})
Qfa::(monoerr;{[x;y] (,cvec x) 6:cvec y})
/ ⎕fl read lines, ⎕fwl write lines
Qfl::({[x] 0:cvec x};monoerr)
Qfwl::(monoerr;{[x;y] (cvec x) 0:y})
/ ⎕fdel delete, ⎕fren rename
Qfdel::({[x] del cvec x};monoerr)
Qfren::(monoerr;{[x;y] (cvec x) rename cvec y})
/ ⎕ls directory entry names, ⎕isdir directory predicate (gk ! enumeration)
Qls::({[x]if[1; r:@[{[p] !cvec p};x;:]; if[(r@0)=1; '"DOMAIN ERROR"]; :(r@1)]};monoerr)
Qisdir::({[x]if[1; r:@[{[p] !cvec p};x;:]; :($[((r@0)=1); 0; 1])]};monoerr)
/ ⎕fexists path exists (file or directory), ⎕frm path remove file or tree
psplit::{[p]if[1; p:cvec p; n:#p; l:-1; i:0; while[i<n; if[(p@i)="/"; l:i]; i+:1]; if[l<0; :(".";p)]; d:$[(l=0); "/"; l#p]; b:$[(l+1)<n; (l+1)_p; ""]; :((d;b))]}
Qfexists::({[x]if[1; p:cvec x; r:@[{[q] !q};p;:]; if[(r@0)=0; :1]; q:psplit p; d:q@0; b:q@1; rr:@[{[q] !q};d;:]; if[(rr@0)=1; :0]; ns:rr@1; h:0; i:0; while[i<#ns; if[(ns@i)~b; h:1]; i+:1]; :(h)]};monoerr)
rmrf::{[p]if[1; p:cvec p; r:@[{[q] !q};p;:]; if[(r@0)=1; @[{[q] del q};p;:]]; if[(r@0)=1; :0]; ns:r@1; i:0; while[i<#ns; rmrf[(p,"/"),ns@i]; i+:1]; @[{[q] del q};p;:]; :(0)]}
Qfrm::({[x]if[1; rmrf x; :(nul)]};monoerr)
/ Unicode display width: combining/control 0, East Asian wide/emoji 2, else 1
cwcp::{[cp]if[1;
  if[(cp<32)|((cp>126)&(cp<160)); :0];
  if[((cp>767)&(cp<880))|((cp>6831)&(cp<6912))|((cp>7615)&(cp<7680))|((cp>8202)&(cp<8208))|((cp>8399)&(cp<8448))|((cp>65023)&(cp<65040))|((cp>65055)&(cp<65072))|(cp=65279); :0];
  if[((cp>4351)&(cp<4448))|(cp=9001)|(cp=9002)|((cp>11903)&(cp<12351))|((cp>12351)&(cp<42192))|((cp>44031)&(cp<55204))|((cp>63743)&(cp<64256))|((cp>65039)&(cp<65050))|((cp>65071)&(cp<65136))|((cp>65279)&(cp<65377))|((cp>65503)&(cp<65511))|((cp>127743)&(cp<129792))|((cp>131071)&(cp<262142)); :2];
  :(1)]}
cwidths::{[x]if[1; t:4:x; cps:$[(t=3)|(t=(-3)); u8dec x; $[t>0; ,x; x]]; n:#cps; out:0#0j; i:0; while[i<n; out:out,0j+cwcp[cps@i]; i:i+1]; :(out)]}
Qwcwidth::({[x] cwidths x};monoerr)
Qwidth::({[x] +/cwidths x};monoerr)

/ ---- shell ----
Qsleep::({[x]if[1; sleep x; :(nul)]};monoerr)
Qsh::({[x] jl("" 4:cvec x)};monoerr)
Qcurl::({[x] httpdo[(curlpath[]," ",cvec x)]};monoerr)
Qhttp::({[x] httpdo[(curlpath[]," -sS -L --max-time 30 ",shq[cvec x])]}; {[x;y] httpdo[(curlpath[]," -sS -L --max-time 30 -H ",shq["Content-Type: application/json"]," --data-binary ",shq[cvec y]," ",shq[cvec x])]})
/ ---- small utilities: args, shell quote, base64url, URL encode ----
Qarg::{[u] .z.i}
Qshq::({[x] shq cvec x};monoerr)
b64c::ic "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
b64u::{[s]if[1;
  bs:ic cvec s; n:#bs; i:0; out:"";
  while[i<n;
    b0:bs@i; rem:n-i;
    b1:$[((i+1)<n); bs@(i+1); 0];
    b2:$[((i+2)<n); bs@(i+2); 0];
    v:(b0*65536)+(b1*256)+b2;
    out:out,ci b64c@(v div 262144);
    out:out,ci b64c@((v div 4096)!64);
    if[rem>1; out:out,ci b64c@((v div 64)!64)];
    if[rem>2; out:out,ci b64c@(v!64)];
    i:i+3];
  :(out)]}
Qbase64url::({[x] b64u x};monoerr)
uhex::ic "0123456789ABCDEF"
urlenc::{[s]if[1;
  bs:ic cvec s; n:#bs; i:0; out:"";
  while[i<n;
    b:bs@i;
    ok:(((b>47)&(b<58))|((b>64)&(b<91))|((b>96)&(b<123))|(b=45)|(b=95)|(b=46)|(b=126));
    if[ok; out:out,ci b];
    if[~ok; out:out,"%",(ci uhex@(b div 16)),(ci uhex@(b!16))];
    i:i+1];
  :(out)]}
Qurlencode::({[x] urlenc x};monoerr)

/ ---- WebSocket via curl (8.11+ for ws://) ----
Qws::(monoerr;{[x;y]if[1; cmd:("printf '%s' ",(shq[cvec y])," | ",curlpath[]," -sS -N --no-progress-meter --max-time 5 -T . ",(shq[cvec x])); :(wsdo[cmd])]})

/ ---- time / dates ----
Qts::{[u]if[1;
  tm:ltime .z.t;
  d:tm@0; t:tm@1;
  y:d div 10000; md:d-10000*y;
  mo:md div 100; dd:md-100*mo;
  hh:t div 10000; mi:(t-10000*hh) div 100; se:t-((10000*hh)+100*mi);
  :((y;mo;dd;hh;mi;se;0j))]}
Qai::{[u]if[1; ms:(.z.t-((jd 19700101)*86400j))*1000j; :(0j,ms,ms,0j)]}
/ Bytes of one gk value from the facts \V prints: type and count.
/ Header is the ko (24). Lists and dicts include the values they hold.
/ Boxed atoms are the ko alone. Functions are not sized. Depth stops a cycle.
wbyte:{[x;d]if[1;
  if[d<0;:0j];
  t:4:x;
  if[(t=2)|(t=8);:24j];
  if[t=-1;:(24j)+(4j*#x)];
  if[t=-2;:(24j)+(8j*#x)];
  if[t=-3;:(24j)+(1j*#x)];
  if[t=-4;:(24j)+(8j*#x)];
  if[t=-8;:(24j)+(8j*#x)];
  if[t=-9;:(24j)+(4j*#x)];
  if[t=0; s:(24j)+(8j*#x); i:0; n:#x; while[i<n; s+:wbyte[x@i;d-1]; i+:1]; :s];
  if[t=5; ks:!x; s:24j; i:0; n:#ks; while[i<n; s+:wbyte[x[ks@i];d-1]; i+:1]; :s];
  :(0j)]}
Qw::{[u]if[1;
  ks:!.k.gkapl; s:0j; i:0; n:#ks;
  while[i<n; s+:wbyte[.k.gkapl[ks@i];16]; i+:1];
  :(s)]}

/ ---- APL keyboard chart (⎕kb) ----
kbcw:{[s]if[1; if[(#s)=0; :0]; bs:tovec ic s; n:#bs; c:0; i:0; while[i<n; if[~((bs@i)>127)&((bs@i)<192); c+:1]; i+:1]; :(c)]}
kbfit:{[s;w]if[1; n:w-kbcw s; if[n<0; n:0]; :(s,(n#" "))]}
kbdash:{[w]if[1; out:""; i:0; while[i<w; out:out,"─"; i+:1]; :(out)]}
kbline:{[row;l;m;r;pick]if[1; out:l; n:#row; i:0; while[i<n; kk:row@i; c:$[(pick=0);kk@0;kk@1]; out:out,(kbfit[c;kk@2]); if[i<(n-1); out:out,m]; i+:1]; :(out,r)]}
kbled:{[row;l;m;r]if[1; out:l; n:#row; i:0; while[i<n; out:out,(kbdash[(row@i)@2]); if[i<(n-1); out:out,m]; i+:1]; :(out,r)]}
kbedges:{[row]if[1; out:(); p:0; n:#row; i:0; while[i<n; out:out,,p; p:p+((row@i)@2)+1; i+:1]; out:out,,p; :(out)]}
kbsep:{[above;below]if[1; ea:kbedges above; eb:kbedges below; n:ea@((#ea)-1); p:0; out:""; while[~(p>n); ca:0; cb:0; j:0; while[j<#ea; if[(ea@j)=p; ca:1]; j+:1]; j:0; while[j<#eb; if[(eb@j)=p; cb:1]; j+:1]; ch:$[(p=0); "├"; $[(p=n); "┤"; $[(ca=1)&(cb=1); "┼"; $[(ca=1); "┴"; $[(cb=1); "┬"; "─"]]]]]; out:out,ch; p+:1]; :(out)]}
kbrows:();
kbrows:kbrows,,(("~ ⌺";"` ⋄";5);("!";"1 ¨";5);("@";"2 ¯";5);("# ⍒";"3 <";5);("$ ⍋";"4 ≤";5);("% ⌽";"5 =";5);("^ ⍉";"6 ≥";5);("& ⊖";"7 >";5);("* ⍟";"8 ≠";5);("( ⍱";"9 ∨";5);(") ⍲";"0 ∧";5);("_ !";"- ×";5);("+ ⌹";"= ÷";5);("Backspace";"";11));
kbrows:kbrows,,((("Tab";"";8);("Q";"q ?";5);("W";"w ⍵";5);("E ⍷";"e ∊";5);("R";"r ⍴";5);("T ⍨";"t ∼";5);("Y";"y ↑";5);("U";"u ↓";5);("I ⍸";"i ⍳";5);("O ⍥";"o ○";5);("P ⍣";"p ⋆";5);("{";"[ ←";6);("} ⍬";"] →";6);("| ⊣";"\\ ⊢";6)));
kbrows:kbrows,,((("Caps";"Lock";8);("A";"a ⍺";5);("S";"s ⌈";5);("D";"d ⌊";5);("F";"f _";5);("G";"g ∇";5);("H";"h ∆";5);("J ⍤";"j ∘";5);("K ⌸";"k '";5);("L ⌷";"l ⎕";5);(": ≡";"; ⍎";5);("\" ≢";"' ⍕";5);("Enter";"";14)));
kbrows:kbrows,,((("Shift";"";14);("Z";"z ⊂";5);("X";"x ⊃";5);("C";"c ∩";5);("V";"v ∪";5);("B";"b ⊥";5);("N";"n ⊤";5);("M";"m |";5);("< ⍪";", ⍝";5);(">";". ⍀";5);("? ⍠";"/ ⌿";5);("Shift";"";14)));
Qkb::{[u]if[1;
  ls:();
  ls:ls,,"gkapl APL keyboard (Alt/AltGr + key, Shift for upper)";
  n:#kbrows;
  i:0;
  while[i<n;
    row:kbrows@i;
    ls:ls,,$[(i=0); kbled[row;"┌";"┬";"┐"]; kbsep[kbrows@(i-1);row]];
    ls:ls,,kbline[row;"│";"│";"│";0];
    ls:ls,,kbline[row;"│";"│";"│";1];
    i+:1];
  ls:ls,,kbled[kbrows@(n-1);"└";"┴";"┘"];
  ls:ls,,"aliases: ⍴ ρ  ⍳ ι  ∊ ϵ  ∼ ~  ∣ |  ⋄ ◊  ⋆ *";
  :(ljoin ls)]}

/ ---- JSON / CSV ----
qdmk:{[ky;vl]if[1;
  k:dkey ky;
  if[((4:k)=4); :@[nul;k;:;vl]];
  n:#k;
  if[n=0; :.()];
  if[isat vl; :@[nul;k;:;vl]];
  if[~((#vl)=n); '"LENGTH ERROR"];
  :(.+(k;vl))]}
Qdict::({[u] .()};{[ky;vl] qdmk[ky;vl]})
qkeysA:{[d]if[1; if[~((4:d)=5); '"DOMAIN ERROR"]; ks:!d; n:#ks; out:(); i:0; while[i<n; out:out,,keydec[cvec ($ (ks@i))]; i+:1]; :(out)]}
Qkeys::({[d] qkeysA[d]};monoerr)
Qvalues::({[d]if[1; if[~((4:d)=5); '"DOMAIN ERROR"]; :(d . ())]};monoerr)
/ JSON null is represented in APL as a "sharp" empty array: an empty symbol
/ vector (type -4), which matches ⍬ and has shape 0/tally 0 like ⍬, but stays
/ distinguishable from a plain empty array at the JSON boundary.
jisnull:{[x]if[1; t:4:x; if[t=6; :1]; if[t=1; :(x=0N)]; if[t=8; :(x=0Nj)]; if[t=2; :(x=0n)]; :(0)]}
jnulmask:{[x;t] $[t=(-1); x=0N; $[t=(-8); x=0Nj; x=0n]]}
jnorm:{[x]if[1;
  t:4:x;
  if[t=6; :0#`a];
  if[(t=1)|(t=8)|(t=2); if[jisnull x; :0#`a]; :x];
  if[(t=(-1))|(t=(-2))|(t=(-8));
    m:jnulmask[x;t];
    if[~((|/m)=1); :x];
    n:#x; out:(); i:0;
    while[i<n;
      if[(m@i)=1; out:out,,(0#`a)];
      if[(m@i)=0; out:out,,x@i];
      i+:1];
    :out];
  if[t=0;
    n:#x; out:(); i:0;
    while[i<n; out:out,,jnorm[x@i]; i+:1];
    :out];
  if[t=5;
    ks:!x; n:#ks; out:.(); i:0;
    while[i<n; k:ks@i; out[k]:jnorm[x[k]]; i+:1];
    :out];
  :x]}
jdenorm:{[x]if[1;
  t:4:x;
  if[(t=(-4))&((#x)=0); :nul];
  if[t=0;
    n:#x; out:(); i:0;
    while[i<n; out:out,,jdenorm[x@i]; i+:1];
    :out];
  if[t=5;
    ks:!x; n:#ks; out:.(); i:0;
    while[i<n; k:ks@i; out[k]:jdenorm[x[k]]; i+:1];
    :out];
  :x]}
jkeypairs:{[x]if[1;
  t:4:x; out:();
  if[t=5;
    ks:!x; n:#ks; i:0;
    while[i<n;
      k:ks@i; rs:cvec ($ k); ds:keydec rs;
      if[~(ds~rs);
        qs:jk ds; out:out,,(rs;qs)];
      sub:jkeypairs[x[k]];
      jj:0; while[jj<#sub; out:out,,sub@jj; jj+:1];
      i+:1];
    :out];
  if[t=0;
    n:#x; i:0;
    while[i<n;
      sub:jkeypairs[x@i];
      jj:0; while[jj<#sub; out:out,,sub@jj; jj+:1];
      i+:1];
    :out];
  :(())]}
jkeyout:{[s;pairs]if[1;
  n:#pairs; if[n=0; :s];
  bs:ic cvec s; m:#bs; out:""; last:0; i:0;
  while[i<m;
    b:bs@i;
    if[b=34;
      j:i+1; esc:0; end:-1;
      while[(j<m)&(end<0);
        bj:bs@j; was:esc;
        if[was=1; esc:0];
        if[was=0;
          if[bj=92; esc:1];
          if[bj=34; end:j]];
        j:j+1];
      if[end<0; i:m];
      if[~(end<0);
        q:end+1; go:1;
        while[(q<m)&go;
          bq:bs@q;
          if[(bq=32)|(bq=10)|(bq=13)|(bq=9); q:q+1];
          if[~((bq=32)|(bq=10)|(bq=13)|(bq=9)); go:0]];
        iskey:(q<m)&((bs@q)=58);
        if[iskey;
          raw:ci bs@((i+1)+!((end-i)-1));
          rep:nul; p:0;
          while[p<n;
            pr:pairs@p;
            if[(pr@0)~raw; rep:pr@1];
            p:p+1];
          if[~(nul~rep);
            if[i>last; out:out,ci bs@(last+!(i-last))];
            out:out,rep; last:end+1]];
        i:end+1]];
    if[~(b=34); i:i+1]];
  if[last<m; out:out,ci bs@(last+!(m-last))];
  :(out)]}
jkeyin:{[s]if[1;
  bs:ic cvec s; m:#bs; out:""; last:0; i:0;
  while[i<m;
    b:bs@i;
    if[b=34;
      j:i+1; esc:0; end:-1;
      while[(j<m)&(end<0);
        bj:bs@j; was:esc;
        if[was=1; esc:0];
        if[was=0;
          if[bj=92; esc:1];
          if[bj=34; end:j]];
        j:j+1];
      if[end<0; i:m];
      if[~(end<0);
        q:end+1; go:1;
        while[(q<m)&go;
          bq:bs@q;
          if[(bq=32)|(bq=10)|(bq=13)|(bq=9); q:q+1];
          if[~((bq=32)|(bq=10)|(bq=13)|(bq=9)); go:0]];
        iskey:(q<m)&((bs@q)=58);
        if[iskey;
          tok:ci bs@(i+!((end+1)-i));
          nm:cvec kj[tok]; en:keyenc cvec nm; qt:jk en;
          if[i>last; out:out,ci bs@(last+!(i-last))];
          out:out,qt; last:end+1];
        i:end+1]];
    if[~(b=34); i:i+1]];
  if[last<m; out:out,ci bs@(last+!(m-last))];
  :(out)]}
jsonfmt::{[i;x]if[1; . "\\j ",($i); v:jdenorm x; s:jk v; :(jkeyout[s;jkeypairs v])]}
Qjson::({[x] jnorm[kj[cvec jkeyin[cvec x]]]};{[i;x] jsonfmt[i;x]})

csvp::{[s;d]if[1; bs:ic cvec s; n:#bs; dc:(ic cvec d)@0; rows:kv 0#0; row:kv 0#0; fld:""; inq:0; pend:0; i:0; while[i<n; b:bs@i; wq:inq; if[wq=1; qq:0; if[b=34; if[((i+1)<n)&((bs@(i+1))=34); qq:1];]; if[qq=1; fld:fld,ci 34; i+:1]; if[qq=0; if[b=34; inq:0]; if[~(b=34); fld:fld,ci b];];]; if[wq=0; if[b=34; inq:1; pend:1]; if[~(b=34); if[b=dc; row:row,,fld; fld:""; pend:1]; if[~(b=dc); if[(b=10)|(b=13); if[(b=13)&(((i+1)<n)&((bs@(i+1))=10)); i+:1]; if[(pend=1)|((#row)>0); row:row,,fld; rows:rows,,row; row:kv 0#0; fld:""; pend:0];]; if[~((b=10)|(b=13)); fld:fld,ci b; pend:1];];];]; i+:1]; if[pend=1; row:row,,fld; rows:rows,,row]; :(rows)]}
csvf::{[d;rows]if[1; ds:cvec d; if[(#ds)=0; ds:","]; dc:(ic ds)@0; n:#rows; out:""; i:0; while[i<n; row:rows@i; nr:#row; line:""; j:0; while[j<nr; f:cvec row@j; fs:ic f; fn:#fs; need:0; k:0; while[k<fn; b:fs@k; if[(b=dc)|(b=34)|(b=10)|(b=13); need:1]; k+:1]; if[need=1; f:ssr[f;"\"";"\"\""]; f:"\"",f,"\""]; if[j>0; line:line,ds]; line:line,f; j+:1]; if[i>0; out:out,"\n"]; out:out,line; i+:1]; :(out)]}
csvseq::0
csvgo:{[a] (a@0;a@1) 0: a@2}
csvrd:{[sch;dlm;p] @[csvgo;(sch;dlm;p);:]}
isSch:{[c]if[1; b:(ic cvec c)@0; :((b=73)|(b=74)|(b=69)|(b=70)|(b=67)|(b=83)|(b=32))]}
csvtmpd:{[]if[1; d:getenv "TMPDIR"; if[nul~d; d:"/tmp/"]; d:cvec d; if[((#d)=0); d:"/tmp/"]; if[~((ic d)@((#d)-1)=47); d:d,"/"]; :(d)]}
csvsplit1:{[s]if[1;
  bs:ic cvec s; n:#bs; inq:0; i:0; cut:-1; sep:1; go:1;
  while[(i<n)&go;
    b:bs@i; was:inq;
    if[was=1;
      if[b=34;
        dq:0; if[((i+1)<n)&((bs@(i+1))=34); dq:1];
        if[dq=1; i:i+1];
        if[dq=0; inq:0]]];
    if[was=0;
      if[b=34; inq:1];
      if[inq=0;
        if[(b=10)|(b=13);
          cut:i; go:0;
          if[(b=13)&(((i+1)<n)&((bs@(i+1))=10)); sep:2]]]];
    i:i+1];
  if[cut<0; :(cvec s; ""; 0)];
  hl:ci bs@(!cut);
  ds:cut+sep;
  dt:$[(ds<n); ci bs@(ds+!((n-ds))); ""];
  :((hl;dt))]}
csvhdr:{[sch;dlm;x]if[1;
  if[~((#cvec dlm)=1); '"DOMAIN ERROR"];
  hline:""; dtxt:""; dlines:(); islines:0;
  if[((4:x)=0); islines:1; hline:cvec x@0; dlines:1_x];
  if[islines=0;
    ex:@[{[p] #6:cvec p};x;:];
    txt:$[(ex@0)=0; 6:cvec x; cvec x];
    sp:csvsplit1[txt];
    hline:sp@0; dtxt:sp@1];
  hrows:csvp[hline;cvec dlm];
  hnames:$[((#hrows)>0); hrows@0; ()];
  csvseq::csvseq+1;
  p:(csvtmpd[]),"gkapl_csv_",($.z.P),"_",($csvseq),".csv";
  wr:nul;
  if[islines=1; wr:@[{[a]if[1; p:a@0; d:a@1; :(p 0: d)]}; (p;dlines); :]];
  if[islines=0; wr:@[{[a]if[1; p:a@0; t:a@1; :(p 6: cvec t)]}; (p;dtxt); :]];
  if[(wr@0)=1; @[{[q] del cvec q};p;:]; ' (wr@1)];
  r:csvrd[sch;(dlm@0);p];
  @[{[q] del cvec q};p;:];
  if[(r@0)=1; ' (r@1)];
  cols:r@1;
  if[~((#hnames)=(#cols)); '"LENGTH ERROR"];
  d:.(); j:0;
  while[j<#hnames;
    d[dkey[hnames@j]]:cols@j;
    j+:1];
  :(d)]}
csvschema:{[sch;dlm;x]if[1;
  if[((4:dlm)=(-3)); :csvhdr[sch;dlm;x]];
  if[((4:x)=3)|((4:x)=(-3));
    ex:@[{[p] #6:cvec p};x;:];
    if[(ex@0)=0;
      r:csvrd[sch;dlm;x];
      if[(r@0)=1; ' (r@1)];
      :r@1]];
  csvseq::csvseq+1;
  p:(csvtmpd[]),"gkapl_csv_",($.z.P),"_",($csvseq),".csv";
  wr:@[{[a]if[1; x:a@0; p:a@1; :($[((4:x)=0); p 0: x; p 6: cvec x])]}; (x;p); :];
  if[(wr@0)=1; @[{[q] del cvec q};p;:]; ' (wr@1)];
  r:csvrd[sch;dlm;p];
  @[{[q] del cvec q};p;:];
  if[(r@0)=1; ' (r@1)];
  :(r@1)]}
Qcsv::({[x]if[1; sep:optprinc[optget["Separator";","]]; :($[((4:x)=0); csvp[jl x;sep]; csvp[cvec x;sep]])]};{[d;x]if[1; if[((4:d)=0)&((#d)=2); :csvschema[cvec d@0;d@1;x]]; if[((4:d)<0)&((#d)=2); if[isSch[d@0]; :csvschema[,d@0;d@1;x]]]; sep:$[((#cvec d)=0); optprinc[optget["Separator";","]]; cvec d]; if[~((#(cvec sep))=1); '"DOMAIN ERROR"]; :(csvf[sep;x])]})

/ ---- APL-facing wrapper overrides (normalize gk quirks) ----
Qic::({[x] 0j+ic cvec x};monoerr)
Qgetenv::({[x]if[1; r:getenv cvec x; if[(4:r)=6; r:""]; :(r)]};monoerr)
Qexit::({[x]if[1; gexitcode::toi32 x; :('"GKAPL_EXIT")]};monoerr)

/ ---- timer ----
vtimercb::nul
timerwrap::{[u]if[1; ap1[vtimercb;u]; :(nul)]}
Qtimer::({[u] (timer[])@0};{[t;f]if[1; vtimercb::f; :(timer(t;timerwrap))]})
/ timer-off is ⎕timer with ⍵ = 0? keep separate valence: ⎕timeroff
Qtimeroff::({[u]if[1; vtimercb::nul; :(timer(0;{x}))]};monoerr)

/ ---- IPC (gk 3:/4: + .m handlers) ----
ipcport::{[p] 0$$p}
ipccb::nul
ipcg::{[x] ap1[ipccb;x]}
/ ⎕ipc: left op code: 'c' connect, 's' send, 'a' ask, 'x' close,
/       'q' stop listener; numeric left port + right handler = serve.
Qipc::(monoerr;{[op;arg]if[1; r:nul; t:4:op; if[(t=8)|(t=1)|(t=2)|(t=9); ipccb::arg; .m.g:{[x] .k.gkapl.ipcg x}; .m.s:{[x] .k.gkapl.ipcg x}; r:. "\\m i ",$op]; if[(t=3)|(t<0); oc:((ic cvec op)@0); if[oc=99; r:3:((arg@0);ipcport[arg@1])]; if[oc=115; r:(arg@0) 3:arg@1]; if[oc=97; r:(arg@0) 4:arg@1]; if[oc=120; r:3:arg]; if[oc=113; r:. "\\m i 0"]]; :(r)]})
/ alias name for clarity: ⎕ipcl port handler is the dyadic listen form
/ (same as numeric-left ⎕ipc)
Qipcl::(monoerr;{[p;f]if[1; ipccb::f; .m.g:{[x] .k.gkapl.ipcg x}; .m.s:{[x] .k.gkapl.ipcg x}; :(. "\\m i ",$p)]})

/ ---- crypto ----
Qkeccak::({[x] .k.crypto.kkhash x};monoerr)
Qmd5::({[x] md5 cvec x};monoerr)
Qsha1::({[x] sha1 cvec x};monoerr)
Qsha2::({[x] sha2 cvec x};monoerr)
Qenc::(monoerr;{[k;x] k encrypt x})
Qdec::(monoerr;{[k;x] k decrypt x})
Qsign::({[x] .k.crypto.kkhlsignraw[cvec x]};monoerr)

/ ---- service mode: let gk's own REPL poll loop run timer/IPC handlers ----
Qservice::({[u]if[1; .k.service::1; :(nul)]};monoerr)

/ ── gkapldb API bridge ──
Qgdbdo::(monoerr;{[op;args] .k.gkapldb.opdo[op;args]})
Qgdbwhere::(monoerr;{[m;t] .k.gkapldb.filtmask[t;m]})

/ ---- curl get/post/put/delete ----
/ Same API for all four. Result is (status; body).
/ HTTP error status still returns the body.
/ ⎕curlget url          options ⎕curlget url
/ ⎕curlpost url         options ⎕curlpost url
/ ⎕curlput url          options ⎕curlput url
/ ⎕curldelete url       options ⎕curldelete url
/ options: dict with headers, body, insecure, timeout.
/ A header list is also accepted. A string is the request body.
curlunbox:{[h]if[1;
  t:4:h;
  if[(t=0)&((#h)=1); :h@0];
  :(h)]}
curlhdrs:{[hs]if[1;
  out:"";
  t:4:hs;
  if[(t=6)|(t=(-4)); :out];
  if[(t=3)|(t=(-3)); :(" -H ",shq[cvec hs])];
  n:#hs; i:0;
  while[i<n; out:out," -H ",shq[cvec curlunbox hs@i]; i+:1];
  :(out)]}
curlopts:{[x]if[1;
  hdrs:();
  ins:0;
  tm:30;
  body:"";
  t:4:x;
  if[t=5;
    ks:!x; i:0; n:#ks;
    while[i<n;
      k:keydec[cvec ($ (ks@i))];
      if[k~"headers"; hdrs:x[ks@i]];
      if[k~"insecure"; ins:x[ks@i]];
      if[k~"timeout"; tm:x[ks@i]];
      if[k~"body"; body:cvec x[ks@i]];
      i+:1];
    :(hdrs;ins;tm;body)];
  if[(t=3)|(t=(-3)); :(hdrs;ins;tm;cvec x)];
  if[(t=0)|(t=6)|(t=(-4)); :(x;ins;tm;body)];
  :((hdrs;ins;tm;body))]}
curlcode:{[cs]if[1;
  cs:cvec cs;
  n:#cs;
  if[n=0; :0];
  bs:ic cs; i:0; ok:1;
  while[i<n; b:bs@i; if[~((b>47)&(b<58)); ok:0]; i+:1];
  if[ok=0; :0];
  :(. cs)]}
curldo:{[cmd]if[1;
  r:"" 8:cmd;
  :((curlcode[jl r@2]; jl r@1))]}
curlcmd:{[method;url;hdrs;ins;tm;body;post]if[1;
  k:$[(ins=1); "-k "; ""];
  cmd:curlpath[]," -sS ",k,"--max-time ",($ tm)," -X ",method,curlhdrs[hdrs];
  if[post; cmd:cmd," -H ",shq["Content-Type: application/json"]," --data-binary ",shq[cvec body]];
  :(cmd,(" -w ",shq["%{stderr}%{http_code}"]," ",shq[cvec url]))]}
curlgo:{[method;url;o;withbody]if[1;
  send:withbody|((#cvec o@3)>0);
  :(curldo curlcmd[method;url;o@0;o@1;o@2;o@3;send])]}
Qcurlget::({[x] curlgo["GET";x;curlopts ();0]}; {[x;y] curlgo["GET";y;curlopts x;0]})
Qcurlpost::({[x] curlgo["POST";x;curlopts ();1]}; {[x;y] curlgo["POST";y;curlopts x;1]})
Qcurlput::({[x] curlgo["PUT";x;curlopts ();1]}; {[x;y] curlgo["PUT";y;curlopts x;1]})
Qcurldelete::({[x] curlgo["DELETE";x;curlopts ();0]}; {[x;y] curlgo["DELETE";y;curlopts x;0]})

/ ---- strings ----
iswsb:{[b] (b=32)|(b=9)|(b=10)|(b=11)|(b=12)|(b=13)}
trim1:{[x]if[1;
  s:cvec x; bs:ic s; n:#bs;
  if[n=0; :""];
  a:0; while[(a<n)&(iswsb bs@a); a+:1];
  if[a=n; :""];
  b:n-1; while[(b>a)&(iswsb bs@b); b-:1];
  :(((b-a)+1)#(a _ s))]}
lower1:{[x]if[1;
  s:cvec x; bs:ic s; n:#bs; i:0; out:"";
  while[i<n; b:bs@i; if[(b>64)&(b<91); b+:32]; out:out,ci b; i+:1];
  :(out)]}
Qtrim::({[x] trim1 x}; monoerr)
Qlower::({[x] lower1 x}; monoerr)
Qsplitws::({[x]if[1;
  s:cvec x; bs:ic s; n:#bs; out:(); tok:""; i:0;
  while[i<n;
    if[iswsb bs@i; if[(#tok)>0; out:out,,tok; tok:""]];
    if[~(iswsb bs@i); tok:tok,ci bs@i];
    i+:1];
  if[(#tok)>0; out:out,,tok];
  :(out)]}; monoerr)
Qjoin::(monoerr; {[x;y]if[1;
  sep:cvec x;
  t:4:y;
  if[(t=3)|(t=(-3)); :cvec y];
  n:#y;
  if[n=0; :""];
  out:cvec curlunbox y@0;
  i:1;
  while[i<n; out:out,sep,cvec curlunbox y@i; i+:1];
  :(out)]})
Qlstripat::({[x]if[1;
  s:cvec x;
  while[((#s)>0)&((s@0)="@"); s:1_s];
  :(s)]}; monoerr)
Qfindci::(monoerr; {[x;y]if[1;
  q:trim1 lower1 cvec y;
  n:#x; i:0;
  while[i<n;
    if[(trim1 lower1 cvec curlunbox x@i)~q; :i];
    i+:1];
  :(-1)]})
Qfindexact::(monoerr; {[x;y]if[1;
  q:cvec y;
  n:#x; i:0;
  while[i<n;
    if[(cvec curlunbox x@i)~q; :i];
    i+:1];
  :(-1)]})

/ ---- safe dictionary read: missing key returns ⍬ ----
Qdget::(monoerr; {[x;y]if[1;
  if[~((4:y)=5); '"DOMAIN ERROR"];
  k:dkey x;
  ks:!y; i:0; n:#ks;
  while[i<n; if[(ks@i)~k; :y[k]]; i+:1];
  :(0#`a)]})
Qhas::(monoerr; {[x;y]if[1;
  if[~((4:y)=5); '"DOMAIN ERROR"];
  k:dkey x;
  ks:!y; i:0; n:#ks;
  while[i<n; if[(ks@i)~k; :1]; i+:1];
  :(0)]})

/ ---- local epoch seconds and local formatted time, from gk time ----
epoch0:(jd 19700101)*86400
epoch1:{[] .z.t-epoch0}
pad2:{[n]if[1; s:$ n; :($[((#s)<2); "0",s; s])]}
pad4:{[n]if[1; s:$ n; while[(#s)<4; s:"0",s]; :(s)]}
Qepoch::({[u] 0j+epoch1[]}; monoerr)
Qfmttime::({[x]if[1;
  tm:ltime[(0$$x)+epoch0];
  d:tm@0; t:tm@1;
  y:d div 10000; md:d-10000*y;
  mo:md div 100; dd:md-100*mo;
  hh:t div 10000; mi:(t-10000*hh) div 100; se:t-((10000*hh)+100*mi);
  :((pad4 y),"-",(pad2 mo),"-",(pad2 dd)," ",(pad2 hh),":",(pad2 mi),":",(pad2 se))]}; monoerr)
