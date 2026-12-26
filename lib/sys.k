/ gkapl system exposure: light APL-callable wrappers around gk facilities
/ Loaded into the gkapl namespace by load.k.
/ System functions are stored as s<lowercase-name> gk function pairs, so the
/ compiler resolves ⎕name case-insensitively and lowercase APL style works.

cvec::{[x] $[((4:x)=3); ,x; x]}

/ raw gk colon verbs as ⎕0 ⎕1 ⎕2 ⎕3 ⎕4 ⎕5 ⎕6 ⎕8
Q1::({[x] 1:cvec x};{[x;y] (cvec x) 1:y})
Q2::({[x] 2:x};{[x;y] x 2:y})
Q3::({[x] 3:x};{[x;y] x 3:y})
Q4::({[x] 4:x};{[x;y] x 4:y})
Q5::({[x] 5:x};monoerr)
Q6::({[x] 6:cvec x};{[x;y] (cvec x) 6:cvec y})
Q8::({[x] 8:cvec x};{[x;y] x 8:y})
Qgk::({[x] . cvec x};monoerr)

/ shell / curl helpers
shq::{[s] "'",ssr[s;"'";"'\\''"],"'"}
jl::{[r] n:#r; o:""; i:0; while[i<n; if[i>0; o:o,"\n"]; o:o,r@i; i+:1]; o}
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
Qws::(monoerr;{[x;y] wsdo[("printf '%s' ",shq[cvec y]," | ",curlbin," -sS -N --no-progress-meter --max-time 5 -T . ",shq[cvec x])]})

/ ---- time / dates ----
scanints::{[s] bs:ic s; n:#bs; out:kv 0#0; v:0j; dg:0; i:0; while[i<n; b:bs@i; if[(b>47)&(b<58); v:(v*10)+b-48; dg:1]; if[~((b>47)&(b<58)); if[dg=1; out:out,,v; v:0j; dg:0]; dg:0]; i+:1]; if[dg=1; out:out,,v]; out}
Qts::{[u]
  cmd:"perl -MPOSIX -MTime::HiRes=time -e 'my $t=time; my @l=localtime($t); print(($l[5]+1900),chr(32),($l[4]+1),chr(32),$l[3],chr(32),$l[2],chr(32),$l[1],chr(32),$l[0],chr(32),int(($t-int($t))*1000))'";
  r:"" 8:cmd;
  ns:scanints[jl r@1];
  if[(#ns)=7; :ns];
  (0j;0j;0j;0j;0j;0j;0j)}
Qai::{[u]
  cmd:"perl -MTime::HiRes=time -e 'print int(time()*1000)'";
  r:"" 8:cmd;
  ns:scanints[jl r@1];
  ms:$[((#ns)>0); ns@0; 0j];
  0j,ms,ms,0j}
Qwm::{[u] if[((4:u)>0); if[(u=0); :0j 0j]]; pl:"my $p=$ARGV[0]; my ($used,$heap,$peak,$mmap,$mphy)=(0,0,0,0,0); if(-r q{/proc/}.$p.q{/statm}){ open(F,q{/proc/}.$p.q{/statm}); my @a=split / /,(<F>); close F; $heap=$a[0]*4096; $used=$a[1]*4096; $peak=$used; if(open(S,q{/proc/}.$p.q{/status})){ while(<S>){ if(/^VmHWM: +([0-9]+)/){$peak=$1*1024} } close S } if(open(M,q{/proc/meminfo})){ while(<M>){ if(/^MemTotal: +([0-9]+)/){$mphy=$1*1024} } close M } } else { my $o=qx{ps -o rss=,vsz= -p $p}; my @v=split /[^0-9]+/,$o; $used=$v[1]*1024; $heap=$v[2]*1024; $peak=$used; my $mm=qx{sysctl -n hw.memsize 2>/dev/null}; chomp $mm; $mphy=$mm+0 } print $used,chr(32),$heap,chr(32),$peak,chr(32),0,chr(32),0,chr(32),$mphy;"; r:"" 8:("perl -e ",(shq[pl])," -- ",($.z.P)); ns:scanints[jl r@1]; $[((#ns)>5); 6#ns; 0j 0j 0j 0j 0j 0j]}
Qw::({[x] Qwm[x]};monoerr)
statget::{[fn] q:shq[cvec fn]; r:"" 8:("stat -c '%s %Y' ",q," 2>/dev/null"); o:jl r@1; $[((#o)>0); o; jl (("" 8:("perl -e 'print +(stat $ARGV[0])[7],chr(32),(stat $ARGV[0])[9]' -- ",q," 2>/dev/null"))@1)]}
Qfrdci::({[x] fn:x; if[((4:x)=0)&((#x)=2); fn:x@0]; ns:scanints statget fn; sz:$[((#ns)>0); ns@0; 0j]; mt:$[((#ns)>1); ns@1; 0j]; (sz;0j;mt*60j)};monoerr)

/ ---- JSON / CSV ----
jsonfmt::{[i;x] . "\\j ",($i); jk x}
Qjson::({[x] kj cvec x};{[i;x] jsonfmt[i;x]})

csvp::{[s;d] bs:ic cvec s; n:#bs; dc:(ic cvec d)@0; rows:kv 0#0; row:kv 0#0; fld:""; inq:0; pend:0; i:0; while[i<n; b:bs@i; wq:inq; if[wq=1; qq:0; if[b=34; if[((i+1)<n)&((bs@(i+1))=34); qq:1];]; if[qq=1; fld:fld,ci 34; i+:1]; if[qq=0; if[b=34; inq:0]; if[~(b=34); fld:fld,ci b];];]; if[wq=0; if[b=34; inq:1; pend:1]; if[~(b=34); if[b=dc; row:row,,fld; fld:""; pend:1]; if[~(b=dc); if[(b=10)|(b=13); if[(b=13)&(((i+1)<n)&((bs@(i+1))=10)); i+:1]; if[(pend=1)|((#row)>0); row:row,,fld; rows:rows,,row; row:kv 0#0; fld:""; pend:0];]; if[~((b=10)|(b=13)); fld:fld,ci b; pend:1];];];]; i+:1]; if[pend=1; row:row,,fld; rows:rows,,row]; rows}
csvf::{[d;rows] ds:cvec d; if[(#ds)=0; ds:","]; dc:(ic ds)@0; n:#rows; out:""; i:0; while[i<n; row:rows@i; nr:#row; line:""; j:0; while[j<nr; f:cvec row@j; fs:ic f; fn:#fs; need:0; k:0; while[k<fn; b:fs@k; if[(b=dc)|(b=34)|(b=10)|(b=13); need:1]; k+:1]; if[need=1; f:ssr[f;"\"";"\"\""]; f:"\"",f,"\""]; if[j>0; line:line,ds]; line:line,f; j+:1]; if[i>0; out:out,"\n"]; out:out,line; i+:1]; out}
Qcsv::({[x] sep:optprinc[optget["Separator";","]]; $[((4:x)=0); csvp[jl x;sep]; csvp[cvec x;sep]]};{[d;x] sep:$[((#cvec d)=0); optprinc[optget["Separator";","]]; cvec d]; csvf[sep;x]})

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
