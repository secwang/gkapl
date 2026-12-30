"""Feed + tick + rdb + hdb: write records, read the replica, roll the day, query HDB.

    python3 examples/python/tick.py
    python3 examples/python/tick.py --k
    python3 examples/python/tick.py --gkapl

Default runs both sets. --k starts examples/k/{h,r,tick,f}.k.
--gkapl starts examples/db/{hdb,rdb,tick,feed}.gkapl.
"""

import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gkaplipc import Gkapl  # noqa: E402
from kipc import Gk  # noqa: E402


def gkapl_bin():
    p = ROOT / "bin" / "gkapl"
    if p.is_file() and os.access(p, os.X_OK):
        return str(p)
    found = shutil.which("gkapl")
    if found:
        return found
    raise SystemExit("gkapl not found")


def gk_bin():
    for key in ("GKAPL_GK", "GK"):
        p = os.environ.get(key)
        if p and os.access(p, os.X_OK):
            return p
    for c in (
        ROOT / "gk",
        ROOT.parent / "gk" / "gk",
        Path("/opt/homebrew/opt/gkapl/libexec/gkapl/gk"),
        Path("/usr/local/opt/gkapl/libexec/gkapl/gk"),
    ):
        if c.is_file() and os.access(c, os.X_OK):
            return str(c)
    found = shutil.which("gk")
    if found:
        return found
    raise SystemExit("gk not found")


def free_port():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def drain(stream, out):
    try:
        while True:
            line = stream.readline()
            if not line:
                break
            out.append(line)
    except Exception:
        pass


def start(cmd, env):
    proc = subprocess.Popen(
        cmd,
        cwd=str(ROOT),
        env=env,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    log = []
    threading.Thread(target=drain, args=(proc.stdout, log), daemon=True).start()
    threading.Thread(target=drain, args=(proc.stderr, log), daemon=True).start()
    return proc, log


def wait_ready(proc, log, port, kmode, query):
    deadline = time.perf_counter() + 8
    last = None
    while time.perf_counter() < deadline:
        if proc.poll() is not None:
            text = b"".join(log).decode("utf-8", "replace")
            raise SystemExit("server exited %s\n%s" % (proc.returncode, text))
        db = None
        try:
            db = Gk("127.0.0.1", port) if kmode else Gkapl("127.0.0.1", port)
            db(query)
            return db
        except Exception as exc:
            last = exc
            if db is not None:
                db.close()
            time.sleep(0.02)
    text = b"".join(log).decode("utf-8", "replace")
    raise SystemExit("server did not listen (%s)\n%s" % (last, text))


def stop(proc):
    if proc is None or proc.poll() is not None:
        return
    proc.terminate()
    try:
        proc.wait(timeout=2)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait(timeout=2)


def same_table(got, want):
    if got == want:
        return True
    if not isinstance(got, dict) or not isinstance(want, dict):
        return False
    if set(got) != set(want):
        return False
    for k in want:
        gv, wv = got[k], want[k]
        if hasattr(gv, "tolist"):
            gv = gv.tolist()
        if hasattr(wv, "tolist"):
            wv = wv.tolist()
        if gv != wv:
            return False
    return True


def empty_tabs(tabs):
    return tabs in ([], (), None) or list(tabs) == []


def run_pair(kmode):
    tick_port, rdb_port = free_port(), free_port()
    hdb_port, feed_port = free_port(), free_port()
    backup = tempfile.mkdtemp(prefix="gkapl_tick_")
    day0, day1 = "20261228", "20261229"
    Path(backup, "date").write_text(day0 + "\n")
    env = os.environ.copy()
    gk = gk_bin()
    env["GKAPL_GK"] = gk
    env["GK"] = gk
    env["GKAPL_TICK_PORT"] = str(tick_port)
    env["GKAPL_RDB_PORT"] = str(rdb_port)
    env["GKAPL_HDB_PORT"] = str(hdb_port)
    env["GKAPL_FEED_PORT"] = str(feed_port)
    env["GKAPL_TICK_DIR"] = backup
    env["GKAPL_TICK_TIMER"] = "1"
    hproc = rproc = tproc = fproc = None
    try:
        if kmode:
            hproc, hlog = start([gk, "-q", "examples/k/h.k"], env)
            rproc, rlog = start([gk, "-q", "examples/k/r.k"], env)
            tproc, tlog = start([gk, "-q", "examples/k/tick.k"], env)
            fproc, flog = start([gk, "-q", "examples/k/f.k"], env)
            get = "gdb.get[`ord]"
            qsum = "+/(gdb.get[`ord])[`qty]"
            tabsq = "gdb.tabs[]"
        else:
            hproc, hlog = start([gkapl_bin(), "examples/db/hdb.gkapl"], env)
            rproc, rlog = start([gkapl_bin(), "examples/db/rdb.gkapl"], env)
            tproc, tlog = start([gkapl_bin(), "examples/db/tick.gkapl"], env)
            fproc, flog = start([gkapl_bin(), "examples/db/feed.gkapl"], env)
            get = "gdb_get 'ord'"
            qsum = "+/ (gdb_get 'ord')['qty']"
            tabsq = "gdb_tabs ⍬"
        hdb = wait_ready(hproc, hlog, hdb_port, kmode, tabsq)
        rdb = wait_ready(rproc, rlog, rdb_port, kmode, tabsq)
        tick = wait_ready(tproc, tlog, tick_port, kmode, tabsq)
        feed = wait_ready(fproc, flog, feed_port, kmode, "ping")
        created_want = {"id": [1, 2], "qty": [10, 20]}
        inserted_want = {"id": [1, 2, 3], "qty": [10, 20, 30]}
        with feed, tick, rdb, hdb:
            created = feed.send(["set", "ord", created_want])
            if not same_table(created, created_want):
                raise SystemExit("feed create: %r" % (created,))
            got = None
            deadline = time.perf_counter() + 3
            while time.perf_counter() < deadline:
                try:
                    got = rdb(get)
                    if same_table(got, created_want):
                        break
                except Exception:
                    pass
                time.sleep(0.05)
            if not same_table(got, created_want):
                raise SystemExit("rdb replica: %r" % (got,))
            inserted = feed.send(["ins", "ord", [3, 30]])
            qty = inserted["qty"].tolist() if hasattr(inserted["qty"], "tolist") else inserted["qty"]
            if qty != [10, 20, 30]:
                raise SystemExit("feed insert: %r" % (inserted,))
            again = rdb(get)
            if not same_table(again, inserted_want):
                raise SystemExit("rdb after insert: %r" % (again,))
            local = rdb(qsum)
            if local != 60:
                raise SystemExit("rdb query: %r" % (local,))
            try:
                feed.send("not-a-record")
                raise SystemExit("feed accepted a non-record")
            except SystemExit:
                raise
            except Exception:
                pass
            tick.close()
            rdb.close()
            feed.close()
            stop(tproc)
            stop(rproc)
            stop(fproc)
            if kmode:
                tproc, tlog = start([gk, "-q", "examples/k/tick.k"], env)
                rproc, rlog = start([gk, "-q", "examples/k/r.k"], env)
                fproc, flog = start([gk, "-q", "examples/k/f.k"], env)
            else:
                tproc, tlog = start([gkapl_bin(), "examples/db/tick.gkapl"], env)
                rproc, rlog = start([gkapl_bin(), "examples/db/rdb.gkapl"], env)
                fproc, flog = start([gkapl_bin(), "examples/db/feed.gkapl"], env)
            tick = wait_ready(tproc, tlog, tick_port, kmode, tabsq)
            rdb = wait_ready(rproc, rlog, rdb_port, kmode, tabsq)
            feed = wait_ready(fproc, flog, feed_port, kmode, "ping")
            replayed = tick(get)
            if not same_table(replayed, inserted_want):
                raise SystemExit("tick replay: %r" % (replayed,))
            if not same_table(rdb(get), inserted_want):
                raise SystemExit("rdb resub: %r" % (rdb(get),))
            log = Path(backup) / "tick.log"
            if not log.is_file():
                raise SystemExit("missing tick log %s" % log)
            raw = log.read_bytes()
            if b"gdb.set" in raw or b"gdb.ins" in raw or b"gdb_set" in raw:
                raise SystemExit("tick log still stores query text")
            Path(backup, "date").write_text(day1 + "\n")
            rolled = False
            deadline = time.perf_counter() + 5
            while time.perf_counter() < deadline:
                if empty_tabs(rdb(tabsq)) and empty_tabs(tick(tabsq)):
                    rolled = True
                    break
                time.sleep(0.1)
            if not rolled:
                raise SystemExit("idle timer did not roll the day")
            hist = hdb(get)
            if not same_table(hist, inserted_want):
                raise SystemExit("hdb yesterday: %r" % (hist,))
            hsum = hdb(qsum)
            if hsum != 60:
                raise SystemExit("hdb query: %r" % (hsum,))
            created2 = feed.send(["set", "ord", created_want])
            if not same_table(created2, created_want):
                raise SystemExit("feed after roll: %r" % (created2,))
            ended = tick("end")
            if ended != day1:
                raise SystemExit("tick end: %r" % (ended,))
            if not empty_tabs(rdb(tabsq)):
                raise SystemExit("rdb after end: %r" % (rdb(tabsq),))
            today = hdb(get)
            if not same_table(today, created_want) and not same_table(today, inserted_want):
                # loadall concatenates 20261228 and 20261229
                ids = today["id"].tolist() if hasattr(today["id"], "tolist") else today["id"]
                if ids != [1, 2, 3, 1, 2]:
                    raise SystemExit("hdb after end: %r" % (today,))
            tick.close()
        hfile = Path(backup) / "h" / day0 / "ord.k"
        if not hfile.is_file():
            raise SystemExit("missing hdb %s" % hfile)
        print("tick", created_want)
        print("rdb ", inserted_want)
        print("log ", log)
        print("hdb ", hfile)
        print("PASS tick replica")
    finally:
        stop(fproc)
        stop(tproc)
        stop(rproc)
        stop(hproc)
        shutil.rmtree(backup, ignore_errors=True)


def main():
    args = sys.argv[1:]
    if "--k" in args and "--gkapl" in args:
        raise SystemExit("use --k or --gkapl, not both")
    if "--k" in args:
        run_pair(True)
    elif "--gkapl" in args:
        run_pair(False)
    else:
        run_pair(True)
        run_pair(False)


if __name__ == "__main__":
    main()
