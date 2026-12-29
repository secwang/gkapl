"""Time raw gk IPC calls against a gkapl process that holds a gkapldb table.

Starts examples/gkapl/ipcbench_server.gkapl with bin/gkapl (no embed).
A sync message is APL, evaluated with ⍎. A message that starts with
"k " is evaluated as K with ⎕gk. The wire is the same either way.

    python3 examples/python/ipcbench.py
    python3 examples/python/ipcbench.py --connect --port 5613

The server keeps a 100000-row table `t` (sym, grp, qty, px, tm), the
same columns as examples/k/gkapldb_bench.k. From K the table is `.k.t`
and the engine is `.k.gdb`.
Each line below is one round trip: send, query, reply, and decode.
"""

import argparse
import os
import shutil
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kipc import Gk, GkError, _selftest  # noqa: E402


N = 100000
SYMS = list("abcdefghij")

# APL sent to the gkapl process. Same role as a q string to kdb+.
APL = {
    "ping": "1",
    "n": "≢t['sym']",
    "filter": "t gdb_sel (({⍵['qty']>500} t) ⍬ ('sym' 'qty'))",
    "group": "t gdb_sel (⍬ 'sym' (('total' {+/⍵['qty']}) ('n' {≢⍵['qty']})))",
    "trade": "t",
}

# K, marked with the server's "k " prefix. Same table, .k.gdb.sel.
K = {
    "ping": "k 1",
    "n": "k #.k.t[`sym]",
    "filter": "k .k.gdb.sel[.k.t;{[d] d[`qty]>500};nul;`sym`qty]",
    "group": "k .k.gdb.sel[.k.t;nul;`sym;((`total;{[d] +/d[`qty]});(`n;{[d] #d[`qty]}))]",
    "trade": "k .k.t",
}

LANG = (("apl", APL), ("k", K))
REPS = (("ping", 2000), ("n", 1000), ("filter", 20), ("group", 20), ("trade", 5))


def gkapl_bin(root):
    p = root / "bin" / "gkapl"
    if p.is_file() and os.access(p, os.X_OK):
        return str(p)
    found = shutil.which("gkapl")
    if found:
        return found
    raise SystemExit("gkapl not found; expected %s" % p)


def gk_bin(root):
    for key in ("GKAPL_GK", "GK"):
        p = os.environ.get(key)
        if p and os.access(p, os.X_OK):
            return p
    cands = (
        root / "gk",
        root.parent / "gk" / "gk",
        Path("/opt/homebrew/opt/gkapl/libexec/gkapl/gk"),
        Path("/usr/local/opt/gkapl/libexec/gkapl/gk"),
    )
    for c in cands:
        if c.is_file() and os.access(c, os.X_OK):
            return str(c)
    return shutil.which("gk")


def free_port():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def _drain(stream, out):
    try:
        while True:
            line = stream.readline()
            if not line:
                break
            out.append(line)
    except Exception:
        pass


def start_server(root, port):
    gkapl = gkapl_bin(root)
    gk = gk_bin(root)
    env = os.environ.copy()
    if gk:
        env["GKAPL_GK"] = gk
        env["GK"] = gk
    env["GKAPL_IPCBENCH_PORT"] = str(port)
    proc = subprocess.Popen(
        [gkapl, "examples/gkapl/ipcbench_server.gkapl"],
        cwd=str(root),
        env=env,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    log = []
    threading.Thread(target=_drain, args=(proc.stdout, log), daemon=True).start()
    threading.Thread(target=_drain, args=(proc.stderr, log), daemon=True).start()
    return proc, log


def wait_ready(proc, log, host, port):
    deadline = time.perf_counter() + 8
    last = None
    while time.perf_counter() < deadline:
        if proc.poll() is not None:
            text = b"".join(log).decode("utf-8", "replace")
            raise SystemExit("server exited %s\n%s" % (proc.returncode, text))
        try:
            return Gk(host, port)
        except (ConnectionRefusedError, OSError) as exc:
            last = exc
            time.sleep(0.02)
    text = b"".join(log).decode("utf-8", "replace")
    raise SystemExit("server did not listen (%s)\n%s" % (last, text))


def stop_server(proc):
    if proc is None or proc.poll() is not None:
        return
    proc.terminate()
    try:
        proc.wait(timeout=2)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait(timeout=2)


def as_int(v):
    if isinstance(v, int) and not isinstance(v, bool):
        return v
    raise GkError("expected int, got %s" % type(v).__name__)


def expect_filter():
    """Rows whose qty = (i*17) mod 1000 is above 500. Original order."""
    rows = []
    for i in range(N):
        qty = (i * 17) % 1000
        if qty > 500:
            rows.append((SYMS[i % 10], qty))
    return rows


def expect_group():
    total = [0] * 10
    for i in range(N):
        total[i % 10] += (i * 17) % 1000
    return total


def check(q, lang, src):
    bad = lang + " "
    if as_int(q(src["ping"])) != 1:
        raise SystemExit(bad + "ping")
    if as_int(q(src["n"])) != N:
        raise SystemExit(bad + "n")
    filt = q(src["filter"])
    want = expect_filter()
    if list(filt["sym"]) != [s for s, _ in want]:
        raise SystemExit(bad + "filter sym")
    if list(filt["qty"]) != [qty for _, qty in want]:
        raise SystemExit(bad + "filter qty")
    grp = q(src["group"])
    if list(grp["sym"]) != SYMS:
        raise SystemExit(bad + "group sym")
    if [as_int(x) for x in grp["n"]] != [N // 10] * 10:
        raise SystemExit(bad + "group n")
    if [as_int(x) for x in grp["total"]] != expect_group():
        raise SystemExit(bad + "group total")
    trade = q(src["trade"])
    if list(trade["sym"][:5]) != SYMS[:5]:
        raise SystemExit(bad + "trade sym")
    if as_int(trade["qty"][1]) != 17:
        raise SystemExit(bad + "trade qty")
    if abs(float(trade["px"][1]) - 10.37) > 1e-9:
        raise SystemExit(bad + "trade px")
    if as_int(trade["tm"][1]) != 13:
        raise SystemExit(bad + "trade tm")
    if len(trade["sym"]) != N:
        raise SystemExit(bad + "trade rows")


def bench(q, lang, name, src, reps):
    q(src)  # one warm call, not timed
    t0 = time.perf_counter()
    last = None
    for _ in range(reps):
        last = q(src)
    dt = time.perf_counter() - t0
    ms = dt / reps * 1000
    extra = ""
    if isinstance(last, dict) and "sym" in last:
        extra = "  rows %d" % len(last["sym"])
    mb = q.last_bytes * reps / dt / 1e6
    print("%-4s %-8s %5d  %8.3f ms  %7.1f MB/s%s" % (lang, name, reps, ms, mb, extra))


def main():
    ap = argparse.ArgumentParser(description="gkapldb IPC bench (APL and K)")
    ap.add_argument("--connect", action="store_true",
                    help="use a server that is already listening")
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=5613)
    args = ap.parse_args()
    _selftest()
    root = Path(__file__).resolve().parents[2]
    proc = None
    port = args.port
    try:
        if args.connect:
            q = Gk(args.host, port)
        else:
            port = free_port()
            proc, log = start_server(root, port)
            q = wait_ready(proc, log, args.host, port)
        with q:
            for lang, src in LANG:
                check(q, lang, src)
            print("lang query     n        each       wire")
            for lang, src in LANG:
                for name, reps in REPS:
                    bench(q, lang, name, src[name], reps)
        print("PASS ipcbench")
    finally:
        stop_server(proc)


if __name__ == "__main__":
    main()
