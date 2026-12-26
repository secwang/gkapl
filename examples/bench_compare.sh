#!/bin/sh
# Compare gkapldb and DuckDB on the same 100k-row workload (single thread).
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
GK=${GK:-../gk/gk}
if [ ! -x "$GK" ]; then GK=$(command -v gk 2>/dev/null || true); fi
if [ -z "$GK" ]; then echo "gk not found; set GK=/path/to/gk" >&2; exit 1; fi
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
GKPATH=$(cd .. && pwd) "$GK" -q examples/gkapldb_bench.k > "$TMP/gk.out" 2>&1
if ! command -v duckdb >/dev/null 2>&1; then
  echo "duckdb not found; gkapldb timings:"
  cat "$TMP/gk.out"
  exit 0
fi
duckdb < examples/duckdb_bench.sql > "$TMP/duck.out" 2>/dev/null
awk '
NR==FNR {
  if ($0 ~ /^[0-9]+\.[0-9]+$/) {
    if (prev != "") { nk++; kl[nk]=prev; kt[nk]=$1; prev="" }
  } else if ($0 !~ /^rows:/ && $0 !~ /^  / && $0 != "") {
    prev=$0
  }
  next
}
/^###/ { lab=substr($0,4); next }
/Run Time/ {
  if (lab != "") { nd++; dl[nd]=lab; dt[nd]=$5*1000; lab="" }
}
END {
  printf "%-18s %12s %12s\n", "operation", "gkapldb", "duckdb"
  for (i=1; i<=nk; i++) {
    k=kl[i]
    if (k ~ /^filter/) key="filter_project"
    else if (k ~ /^group/) key="group_by"
    else if (k ~ /^sort/) key="sort"
    else if (k ~ /^left join/) key="left_join"
    else if (k ~ /^fby/) key="fby"
    else if (k ~ /^asof/) key="asof_join"
    else if (k ~ /^multi-key/) key="multikey_lj"
    else if (k ~ /^window join/) key="wj"
    else continue
    dtv="-"
    for (j=1; j<=nd; j++) if (dl[j] == key) dtv=sprintf("%.3f", dt[j])
    printf "%-18s %10.3f ms %10s ms\n", key, kt[i], dtv
  }
}' "$TMP/gk.out" "$TMP/duck.out"
