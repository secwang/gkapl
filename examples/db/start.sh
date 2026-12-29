#!/bin/sh
# Start hdb, rdb, tick and feed. Keep stdin open so gk's poll loop serves IPC.
set -eu
ROOT=$(CDPATH= cd -P "$(dirname "$0")/../.." && pwd)
cd "$ROOT"
export GKAPL_TICK_PORT=${GKAPL_TICK_PORT:-5615}
export GKAPL_RDB_PORT=${GKAPL_RDB_PORT:-5616}
export GKAPL_HDB_PORT=${GKAPL_HDB_PORT:-5617}
export GKAPL_FEED_PORT=${GKAPL_FEED_PORT:-5618}
export GKAPL_TICK_DIR=${GKAPL_TICK_DIR:-/tmp/gkapl_tick}
sleep 86400 | "$ROOT/bin/gkapl" examples/db/hdb.gkapl &
HPID=$!
sleep 86400 | "$ROOT/bin/gkapl" examples/db/rdb.gkapl &
RPID=$!
sleep 86400 | "$ROOT/bin/gkapl" examples/db/tick.gkapl &
TPID=$!
sleep 86400 | "$ROOT/bin/gkapl" examples/db/feed.gkapl &
FPID=$!
trap 'kill $HPID $RPID $TPID $FPID 2>/dev/null || true' EXIT INT TERM
echo "hdb $GKAPL_HDB_PORT pid $HPID"
echo "rdb $GKAPL_RDB_PORT pid $RPID"
echo "tick $GKAPL_TICK_PORT pid $TPID"
echo "feed $GKAPL_FEED_PORT pid $FPID"
wait
