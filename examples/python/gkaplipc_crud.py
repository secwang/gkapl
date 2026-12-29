"""CRUD against a remote apldb process. Replies are Python values from IPC.

    python3 examples/python/gkaplipc_crud.py
    python3 examples/python/gkaplipc_crud.py --connect --port 5614

The script starts examples/python/dbserver.gkapl unless --connect.
Each line is one round trip: send APL, evaluate on that process, decode
the bd payload. Tables stay in the gkapldb registry between calls.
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
from gkaplipc import Gkapl, GkaplError  # noqa: E402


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
    env["GKAPL_DBSERVER_PORT"] = str(port)
    proc = subprocess.Popen(
        [gkapl, "examples/python/dbserver.gkapl"],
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
            return Gkapl(host, port)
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


def show(label, val):
    print("%-8s %s" % (label, val))
    return val


def expect(label, got, want):
    if got != want:
        raise SystemExit("%s: got %r want %r" % (label, got, want))


def crud(db):
    # create: store a table in the remote registry
    created = show("create", db(
        "'ord' gdb_set gdb_mk (('id' 'sym' 'qty') ((1 2 3) ('aa' 'bb' 'cc') (10 20 30)))"))
    expect("create", created, {"id": [1, 2, 3], "sym": ["aa", "bb", "cc"], "qty": [10, 20, 30]})

    # insert one row, then read the stored table
    # ⊂ keeps the two-character symbol as one cell; a bare 'dd' is a char vector
    inserted = show("insert", db("'ord' gdb_set (gdb_get 'ord') gdb_ins (4 (⊂'dd') 40)"))
    expect("insert", inserted["id"], [1, 2, 3, 4])
    expect("insert sym", inserted["sym"], ["aa", "bb", "cc", "dd"])

    # select rows whose qty is above 15
    selected = show("select", db(
        "(gdb_get 'ord') gdb_sel (((gdb_get 'ord')['qty']>15) ⍬ ('id' 'sym' 'qty'))"))
    expect("select", selected, {"id": [2, 3, 4], "sym": ["bb", "cc", "dd"], "qty": [20, 30, 40]})

    # update qty of id 2
    updated = show("update", db(
        "'ord' gdb_set (gdb_get 'ord') gdb_upd ((((gdb_get 'ord')['id']=2) ('qty' 99)))"))
    expect("update", updated["qty"], [10, 99, 30, 40])

    # delete id 1
    deleted = show("delete", db(
        "'ord' gdb_set (gdb_get 'ord') gdb_dlt ((gdb_get 'ord')['id']=1)"))
    expect("delete", deleted, {"id": [2, 3, 4], "sym": ["bb", "cc", "dd"], "qty": [99, 30, 40]})

    # the same table is still there on the next call
    again = show("read", db("gdb_get 'ord'"))
    expect("read", again, deleted)

    # K on the same process, same registry
    n = show("k", db.k("#.k.gkapldb.get[`ord][`qty]"))
    expect("k", n, 3)

    show("drop", db("gdb_rm 'ord'"))
    tabs = show("tabs", db("gdb_tabs ⍬"))
    if tabs not in ([], "", None) and "ord" in (tabs if isinstance(tabs, list) else [tabs]):
        raise SystemExit("drop: ord still listed in %r" % (tabs,))

    try:
        db("1+'a'")
    except GkaplError as exc:
        show("error", str(exc))
    else:
        raise SystemExit("error: bad APL did not raise")


def main():
    ap = argparse.ArgumentParser(description="gkapl IPC CRUD example")
    ap.add_argument("--connect", action="store_true",
                    help="use a server that is already listening")
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=5614)
    args = ap.parse_args()
    root = Path(__file__).resolve().parents[2]
    proc = None
    port = args.port
    try:
        if args.connect:
            db = Gkapl(args.host, port)
        else:
            port = free_port()
            proc, log = start_server(root, port)
            db = wait_ready(proc, log, args.host, port)
        with db:
            crud(db)
        print("PASS gkaplipc crud")
    finally:
        stop_server(proc)


if __name__ == "__main__":
    main()
