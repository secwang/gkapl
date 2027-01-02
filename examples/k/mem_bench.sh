#!/bin/sh
# Memory benchmark: peak VmHWM (KB) from /proc/self/status, one fresh process
# per run, minimum-peak of N runs. Run from repository root:
#   ./examples/k/mem_bench.sh
# Each case reads VmHWM before (B) and after (P) its workload; the status read
# is warmed once so the baseline read does not grow VmHWM itself.
set -eu
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
GK=$ROOT/bin/gk
N=${N:-3}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

pre='pr:{[s] "" 0: s,"\n"}
hwm:{[] i:0;s:0:"/proc/self/status";n:"";while[i<#s;l:s@i;if[(6#l)~"VmHWM:";n:l];i+:1];n}
w:hwm[]'

begin() { # file setup
  if [ -n "$2" ]; then printf '%s\n' "$2" > "$1"; else : > "$1"; fi
  printf '%s\n' "$pre" >> "$1"
  printf 'pr["B ",hwm[]]\n' >> "$1"
}
end() { printf 'pr["P ",hwm[]]\n' >> "$1"; }
mkcase() { begin "$1" "$2"; printf '%s\n' "$3" >> "$1"; end "$1"; }

measure() { # label file -> min-peak run of N fresh gk processes
  i=0
  while [ "$i" -lt "$N" ]; do
    "$GK" -q "$2" | awk '/^B VmHWM:/{b=$3} /^P VmHWM:/{p=$3} END{if(b!=""&&p!="")print b, p}'
    i=$((i+1))
  done | awk -v l="$1" 'NR==1||$2<mp{mb=$1;mp=$2} END{printf "%-34s %8d %8d %8d\n", l, mb, mp, mp-mb}'
}

peak() { # file -> min baseline/peak of N fresh gk processes
  i=0
  while [ "$i" -lt "$N" ]; do
    "$GK" -q "$1" | awk '/^B VmHWM:/{print $3}'
    i=$((i+1))
  done | awk 'NR==1||$1<m{m=$1} END{print m}'
}

gapl_peak() { # empty gkapl startup: K toggle reads its own VmHWM
  f=$TMP/gapl.in
  printf '%s\n%s\n' '\' 'pr:{[s] "" 0: s,"\n"};hwm:{[] i:0;s:0:"/proc/self/status";n:"";while[i<#s;l:s@i;if[(6#l)~"VmHWM:";n:l];i+:1];n};w:hwm[];z:pr["B ",hwm[]]' > "$f"
  i=0
  while [ "$i" -lt "$N" ]; do
    "$ROOT/bin/gkapl" - < "$f" | awk '/^B VmHWM:/{print $3}'
    i=$((i+1))
  done | awk 'NR==1||$1<m{m=$1} END{print m}'
}

f=$TMP/c.k

# ---- baselines: peak VmHWM and in-process load delta (KB, min of N) ----
mkcase "$f" '' ''
g0=$(peak "$f")
gg=$(gapl_peak)
mkload() { # file setup load
  { printf '%s\n' "$2"; printf '%s\n' "$pre"; printf 'pr["B ",hwm[]]\n'
    printf '%s\n' "$3"; printf 'pr["P ",hwm[]]\n'; } > "$1"
}
printf 'baseline (KB, min-peak of %s)\n' "$N"
printf '%-34s %8s %8s %8s\n' case base peak delta
printf '%-34s %8s %8d %8s\n' 'empty gk (status prelude)' - "$g0" -
printf '%-34s %8s %8d %8s\n' 'empty gkapl' - "$gg" -
mkload "$f" '' '\l load.k'
measure '\l load.k' "$f"
mkload "$f" '\l load.k' '.k.gkapl.loadlib["gkapldb"]'
measure 'loadlib["gkapldb"]' "$f"
mkload "$f" '\l load.k' '.k.gkapl.loadlib["dfns"]'
measure 'loadlib["dfns"]' "$f"
mkload "$f" '\l load.k' '.k.gkapl.loadlib["sql"]'
measure 'loadlib["sql"]' "$f"

# ---- data structures (KB, base/peak/delta) ----
printf '\ndata structures (KB, min-peak of %s)\n' "$N"
printf '%-34s %8s %8s %8s\n' case base peak delta
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["z←⍳10000000"]'
measure 'i64 vector 10M (⍳)' "$f"
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["z←10000000⍴1.5"]'
measure 'f64 vector 10M' "$f"
mkcase "$f" '\l load.k' "q:.k.gkapl.runstr[\"z←10000000⍴'a'\"]"
measure 'char vector 10M' "$f"
mkcase "$f" '\l load.k' "q:.k.gkapl.runstr[\"z←⎕gk '10000000#\`sym'\"]"
measure 'symbol vector 10M' "$f"
mkcase "$f" 'v:!1000000' "z:(,)'v"
measure 'nested list 1M boxes (gk)' "$f"
mkcase "$f" 'v:0j+!1000000' 'z:1000 1000#v'
measure 'i64 matrix 1000x1000 (gk)' "$f"
ks=$(awk 'BEGIN{for(i=0;i<100000;i++)printf "`k%d",i}')
mkcase "$f" '' "d:.+($ks;!100000)"
measure 'dict 100k entries (gk)' "$f"
gdbsetup='\l load.k
.k.gkapl.loadlib["gkapldb"]'
gdbdefs='gdb:.k.gkapldb
md:{[x;y] x-y*x div y}
n:100000
i:!n
syms:`a`b`c`d`e`f`g`h`i`j'
gdbtab='t:gdb.mk[`sym`grp`qty`px`tm;((syms@(md[i;10]));(md[i;100]);(md[i*17;1000]);(10.0+(md[i*37;10000])*0.01);(md[i*13;100000]))]'
mkcase "$f" "$gdbsetup" "$gdbdefs
$gdbtab"
measure 'gkapldb table 100k rows' "$f"

# ---- compile/parse (KB, min-peak of N) ----
printf '\ncompile/parse (KB, min-peak of %s)\n' "$N"
printf '%-34s %8s %8s %8s\n' case base peak delta
for n in 1000 5000; do
  { printf '%s\n' "$pre"; printf 'pr["B ",hwm[]]\n'
    awk -v n="$n" 'BEGIN{for(i=0;i<n;i++)printf "f%d:{x+%d}\n",i,i}'
    printf 'pr["P ",hwm[]]\n'; } > "$f"
  measure "$n gk lambdas" "$f"
done

# ---- repeat check: identical compile/run in one process ----
printf '\nrepeat check (peak KB, one process)\n'
{ printf '%s\n' "$pre"; printf 'pr["B ",hwm[]]\n'
  for tag in 1 2 3; do
    awk 'BEGIN{for(i=0;i<1000;i++)printf "f%d:{x+%d}\n",i,i}'
    printf 'pr["P%s ",hwm[]]\n' "$tag"
  done; } > "$f"
"$GK" -q "$f" | awk '/^B VmHWM:/{b=$3} /^P1 VmHWM:/{p1=$3} /^P2 VmHWM:/{p2=$3} /^P3 VmHWM:/{p3=$3} END{printf "1000 lambdas: base %d peaks %d %d %d\n", b,p1,p2,p3}'
{ printf '%s\n' '\l load.k' "$pre" 'pr["B ",hwm[]]'
  for tag in 1 2 3; do
    printf 'q:.k.gkapl.runstr["z←+/⍳10000000"]\npr["P%s ",hwm[]]\n' "$tag"
  done; } > "$f"
"$GK" -q "$f" | awk '/^B VmHWM:/{b=$3} /^P1 VmHWM:/{p1=$3} /^P2 VmHWM:/{p2=$3} /^P3 VmHWM:/{p3=$3} END{printf "z←+/⍳10000000: base %d peaks %d %d %d\n", b,p1,p2,p3}'

# ---- workload peaks (KB, min-peak of N) ----
printf '\nworkload peaks (KB, min-peak of %s)\n' "$N"
printf '%-34s %8s %8s %8s\n' case base peak delta
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["z←+/⍳10000000"]'
measure 'z←+/⍳10000000' "$f"
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["z←⍉1000 1000⍴⍳1000000"]'
measure 'z←⍉1000 1000⍴⍳1000000' "$f"
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["z←⍴⍸10000000⍴1 0"]'
measure 'z←⍴⍸10000000⍴1 0' "$f"
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["z←⍴(-¨⍳10000000)"]'
measure 'z←⍴(-¨⍳10000000)' "$f"
mkcase "$f" '\l load.k' 'q:.k.gkapl.runstr["A←⌽⍳10000000 ⋄ B←⍳10000000 ⋄ z←A⍳B"]'
measure 'index-of 10M' "$f"

qsetup="$gdbsetup
$gdbdefs
$gdbtab
j:!1000
q1000:gdb.mk[\`sym\`tm\`bid;((syms@(md[j;10]));(md[j*37;100000]);(md[j;1000]))]
wq:gdb.mk[\`sym\`tm\`px;((syms@(md[j;10]));(md[j*37;100000]);(10.0+(md[j*7;1000])*0.01))]"
mkcase "$f" "$qsetup" 'g:gdb.sel[t;nul;`sym;((`total;{[d] +/d[`qty]});(`avgpx;{[d] (+/d[`px])%#d[`px]});(`n;{[d] #d[`qty]}))]'
measure 'gkapldb group by 100k' "$f"
mkcase "$f" "$qsetup" 'r:gdb.wj[(-1000j;0j);t;wq;`tm;`sym;((`maxpx;`max;`px);(`minpx;`min;`px);(`cnt;`count;`px);(`avgpx;`avg;`px))]'
measure 'gkapldb wj 100k x 10k' "$f"
