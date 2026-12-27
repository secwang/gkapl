/ gkapl system exposure: light APL-callable wrappers around gk facilities
/ Loaded into the gkapl namespace by load.k.
/ System functions are stored as s<lowercase-name> gk function pairs, so the
/ compiler resolves ⎕name case-insensitively and lowercase APL style works.


/ shell / curl helpers
cb::"" 4:"if [ -x /opt/homebrew/opt/curl/bin/curl ]; then printf %s /opt/homebrew/opt/curl/bin/curl; else command -v curl; fi"
curlbin::cb@0
httpdo::{[cmd] r:"" 8:cmd; $[(r@0)=0; jl r@1; '("HTTP ERROR: ",jl r@2)]}
wsdo::{[cmd] r:"" 8:cmd; st:r@0; out:jl r@1; $[((st=0)|((st=28)&((#out)>0))); out; '("WS ERROR: ",jl r@2)]}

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

/ ---- shell ----
Qsleep::({[x] sleep x; nul};monoerr)
Qsh::({[x] jl("" 4:cvec x)};monoerr)
Qcurl::({[x] httpdo[(curlbin," ",cvec x)]};monoerr)
Qhttp::({[x] httpdo[(curlbin," -sS -L --fail --max-time 30 ",shq[cvec x])]}; {[x;y] httpdo[(curlbin," -sS -L --fail --max-time 30 -H ",shq["Content-Type: application/json"]," --data-binary ",shq[cvec y]," ",shq[cvec x])]})

/ ---- WebSocket via curl (8.11+ for ws://) ----
Qws::(monoerr;{[x;y] cmd:("printf '%s' ",(shq[cvec y])," | ",curlbin," -sS -N --no-progress-meter --max-time 5 -T . ",(shq[cvec x])); wsdo[cmd]})

/ ---- time / dates ----
scanints::{[s] bs:ic s; n:#bs; out:kv 0#0; v:0j; dg:0; i:0; while[i<n; b:bs@i; if[(b>47)&(b<58); v:(v*10)+b-48; dg:1]; if[~((b>47)&(b<58)); if[dg=1; out:out,,v; v:0j; dg:0]; dg:0]; i+:1]; if[dg=1; out:out,,v]; out}
Qts::{[u]
  tm:ltime .z.t
  d:tm@0; t:tm@1
  y:d div 10000; md:d-10000*y
  mo:md div 100; dd:md-100*mo
  hh:t div 10000; mi:(t-10000*hh) div 100; se:t-((10000*hh)+100*mi)
  (y;mo;dd;hh;mi;se;0j)}
Qai::{[u] ms:(.z.t-((jd 19700101)*86400j))*1000j; 0j,ms,ms,0j}
Qwm::{[u]
  if[((4:u)>0); if[(u=0); :0j 0j]];
  r:@[{[p] 6:cvec p};"/proc/self/statm";:];
  if[(r@0)=1; :6#0j];
  ns:scanints[jl r@1];
  if[((#ns)<2); :6#0j];
  pf:4096j; virt:ns@0*pf; used:ns@1*pf;
  (used;virt;used;0j;0j;0j)}
Qw::({[x] Qwm[x]};monoerr)
/ ---- JSON / CSV ----
jsonfmt::{[i;x] . "\\j ",($i); jk x}
Qjson::({[x] kj cvec x};{[i;x] jsonfmt[i;x]})

csvp::{[s;d] bs:ic cvec s; n:#bs; dc:(ic cvec d)@0; rows:kv 0#0; row:kv 0#0; fld:""; inq:0; pend:0; i:0; while[i<n; b:bs@i; wq:inq; if[wq=1; qq:0; if[b=34; if[((i+1)<n)&((bs@(i+1))=34); qq:1];]; if[qq=1; fld:fld,ci 34; i+:1]; if[qq=0; if[b=34; inq:0]; if[~(b=34); fld:fld,ci b];];]; if[wq=0; if[b=34; inq:1; pend:1]; if[~(b=34); if[b=dc; row:row,,fld; fld:""; pend:1]; if[~(b=dc); if[(b=10)|(b=13); if[(b=13)&(((i+1)<n)&((bs@(i+1))=10)); i+:1]; if[(pend=1)|((#row)>0); row:row,,fld; rows:rows,,row; row:kv 0#0; fld:""; pend:0];]; if[~((b=10)|(b=13)); fld:fld,ci b; pend:1];];];]; i+:1]; if[pend=1; row:row,,fld; rows:rows,,row]; rows}
csvf::{[d;rows] ds:cvec d; if[(#ds)=0; ds:","]; dc:(ic ds)@0; n:#rows; out:""; i:0; while[i<n; row:rows@i; nr:#row; line:""; j:0; while[j<nr; f:cvec row@j; fs:ic f; fn:#fs; need:0; k:0; while[k<fn; b:fs@k; if[(b=dc)|(b=34)|(b=10)|(b=13); need:1]; k+:1]; if[need=1; f:ssr[f;"\"";"\"\""]; f:"\"",f,"\""]; if[j>0; line:line,ds]; line:line,f; j+:1]; if[i>0; out:out,"\n"]; out:out,line; i+:1]; out}
csvseq::0
csvgo:{[a] (a@0;a@1) 0: a@2}
csvrd:{[sch;dlm;p] @[csvgo;(sch;dlm;p);:]}
isSch:{[c] b:(ic cvec c)@0; (b=73)|(b=74)|(b=69)|(b=70)|(b=67)|(b=83)|(b=32)}
csvtmpd:{[] d:getenv "TMPDIR"; if[nul~d; d:"/tmp/"]; d:cvec d; if[((#d)=0); d:"/tmp/"]; if[~((ic d)@((#d)-1)=47); d:d,"/"]; d}
csvschema:{[sch;dlm;x]
  if[((4:x)=3)|((4:x)=(-3));
    ex:@[{[p] #6:cvec p};x;:];
    if[(ex@0)=0;
      r:csvrd[sch;dlm;x];
      if[(r@0)=1; ' (r@1)];
      :r@1]];
  csvseq::csvseq+1;
  p:(csvtmpd[]),"gkapl_csv_",($.z.P),"_",($csvseq),".csv";
  wr:@[{[a] x:a@0; p:a@1; $[((4:x)=0); p 0: x; p 6: cvec x]}; (x;p); :];
  if[(wr@0)=1; @[{[q] del cvec q};p;:]; ' (wr@1)];
  r:csvrd[sch;dlm;p];
  @[{[q] del cvec q};p;:];
  if[(r@0)=1; ' (r@1)];
  r@1}
Qcsv::({[x] sep:optprinc[optget["Separator";","]]; $[((4:x)=0); csvp[jl x;sep]; csvp[cvec x;sep]]};{[d;x] if[((4:d)=0)&((#d)=2); :csvschema[cvec d@0;d@1;x]]; if[((4:d)<0)&((#d)=2); if[isSch[d@0]; :csvschema[,d@0;d@1;x]]]; sep:$[((#cvec d)=0); optprinc[optget["Separator";","]]; cvec d]; if[~((#(cvec sep))=1); '"DOMAIN ERROR"]; csvf[sep;x]})

/ ---- timer ----
vtimercb::nul
timerwrap::{[u] ap1[vtimercb;u]; nul}
Qtimer::({[u] (timer[])@0};{[t;f] vtimercb::f; timer(t;timerwrap)})
/ timer-off is ⎕timer with ⍵ = 0? keep separate valence: ⎕timeroff
Qtimeroff::({[u] vtimercb::nul; timer(0;{x})};monoerr)

/ ---- IPC (gk 3:/4: + .m handlers) ----
ipcport::{[p] 0$$p}
ipccb::nul
ipcg::{[x] ap1[ipccb;x]}
/ ⎕ipc: left op code: 'c' connect, 's' send, 'a' ask, 'x' close,
/       'q' stop listener; numeric left port + right handler = serve.
Qipc::(monoerr;{[op;arg] r:nul; t:4:op; if[(t=8)|(t=1)|(t=2)|(t=9); ipccb::arg; .m.g:{[x] .k.gkapl.ipcg x}; .m.s:{[x] .k.gkapl.ipcg x}; r:. "\\m i ",$op]; if[(t=3)|(t<0); oc:((ic cvec op)@0); if[oc=99; r:3:((arg@0);ipcport[arg@1])]; if[oc=115; r:(arg@0) 3:arg@1]; if[oc=97; r:(arg@0) 4:arg@1]; if[oc=120; r:3:arg]; if[oc=113; r:. "\\m i 0"]]; r})
/ alias name for clarity: ⎕ipcl port handler is the dyadic listen form
/ (same as numeric-left ⎕ipc)
Qipcl::(monoerr;{[p;f] ipccb::f; .m.g:{[x] .k.gkapl.ipcg x}; .m.s:{[x] .k.gkapl.ipcg x}; . "\\m i ",$p})

/ ---- crypto ----
Qkeccak::({[x] .k.crypto.kkhash x};monoerr)
Qmd5::({[x] md5 cvec x};monoerr)
Qsha1::({[x] sha1 cvec x};monoerr)
Qsha2::({[x] sha2 cvec x};monoerr)
Qenc::(monoerr;{[k;x] k encrypt x})
Qdec::(monoerr;{[k;x] k decrypt x})
Qsign::({[x] .k.crypto.kkhlsignraw[cvec x]};monoerr)

/ ---- service mode: let gk's own REPL poll loop run timer/IPC handlers ----
Qservice::({[u] .k.service::1; nul};monoerr)

/ ── gkapldb API bridge ──
Qgdbdo::(monoerr;{[op;args] .k.gkapldb.opdo[op;args]})
Qgdbwhere::(monoerr;{[m;t] .k.gkapldb.filtmask[t;m]})
