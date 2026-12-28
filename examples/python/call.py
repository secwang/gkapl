"""Call gkapl from Python.

Same shape as J's api_python3 client: one sentence is do/dor, a script
file is script, and getr is the text from the last call. get and set
move a rectangular array through numpy (i64, f64, f32, char).

`make -C examples/python` builds gitignored libgkapl.so. Opening the
client runs gkapl_init, which loads the standard library from the
library's own location. Nothing is taken from PATH.

    from call import Gkapl
    with Gkapl() as g:
        g.dor("+/⍳5")
        g.script("demo.gkapl")
        g.getr()

    make -C examples/python
    python3 examples/python/call.py
"""

import ctypes
import os
import sys
import tempfile
from pathlib import Path

import numpy as np


class GkaplError(Exception):
    pass


_DTYPE = {
    8: np.dtype("int64"),
    2: np.dtype("float64"),
    9: np.dtype("float32"),
    3: np.dtype("S1"),
}
_TYPE = {v: k for k, v in _DTYPE.items()}


def _as_array(data):
    if isinstance(data, str):
        raw = data.encode("utf-8")
        return np.frombuffer(raw, dtype="S1").copy()
    if isinstance(data, bytes):
        return np.frombuffer(data, dtype="S1").copy()
    if isinstance(data, np.ndarray):
        arr = data
    elif isinstance(data, np.generic):
        arr = np.array(data)
    elif isinstance(data, bool):
        arr = np.array(data, dtype=np.int64)
    elif isinstance(data, int):
        arr = np.array(data, dtype=np.int64)
    elif isinstance(data, float):
        arr = np.array(data, dtype=np.float64)
    else:
        arr = np.array(data)
    if arr.dtype == np.dtype("S1"):
        pass
    elif arr.dtype == np.dtype("float32"):
        pass
    elif arr.dtype.kind == "f":
        arr = np.asarray(arr, dtype=np.float64)
    elif arr.dtype.kind == "b":
        arr = np.asarray(arr, dtype=np.int64)
    elif arr.dtype.kind in ("i", "u"):
        arr = np.asarray(arr, dtype=np.int64)
    else:
        raise GkaplError("type")
    # ascontiguousarray forces ndmin=1, which turns an atom into a length-1 vector.
    if arr.ndim == 0 or arr.flags.c_contiguous:
        return arr
    return np.ascontiguousarray(arr)


def _lib_path(explicit):
    if explicit:
        p = Path(explicit)
        if not p.is_file():
            raise GkaplError("libgkapl not found at %s" % p)
        return p.resolve()
    env = os.environ.get("GKAPL_LIB")
    if env:
        p = Path(env)
        if not p.is_file():
            raise GkaplError("GKAPL_LIB not found at %s" % p)
        return p.resolve()
    here = Path(__file__).resolve().parent
    for name in ("libgkapl.so", "libgkapl.dylib"):
        p = here / name
        if p.is_file():
            return p
    raise GkaplError(
        "libgkapl.so is not next to call.py; run make -C examples/python"
    )


class Gkapl:
    def __init__(self, lib=None):
        self._so = None
        self._last = ""
        self._open = False
        so = ctypes.CDLL(str(_lib_path(lib)))
        so.gkapl_init.restype = ctypes.c_int
        so.gkapl_eval.argtypes = [ctypes.c_char_p]
        so.gkapl_eval.restype = ctypes.c_void_p
        so.gkapl_status.restype = ctypes.c_int
        so.gkapl_err.restype = ctypes.c_char_p
        so.gkapl_free.argtypes = [ctypes.c_void_p]
        so.gkapl_get.argtypes = [
            ctypes.c_char_p,
            ctypes.POINTER(ctypes.c_int),
            ctypes.POINTER(ctypes.c_int),
            ctypes.POINTER(ctypes.c_int64),
            ctypes.c_int,
            ctypes.POINTER(ctypes.c_void_p),
            ctypes.POINTER(ctypes.c_int64),
        ]
        so.gkapl_get.restype = ctypes.c_int
        so.gkapl_set.argtypes = [
            ctypes.c_char_p,
            ctypes.c_int,
            ctypes.c_int,
            ctypes.POINTER(ctypes.c_int64),
            ctypes.c_void_p,
        ]
        so.gkapl_set.restype = ctypes.c_int
        if so.gkapl_init() != 0:
            raw = so.gkapl_err()
            msg = raw.decode("utf-8", "replace") if raw else ""
            raise GkaplError(msg or "gkapl_init")
        self._so = so
        self._open = True

    def close(self):
        self._open = False

    def do(self, sent):
        """One APL sentence. Returns 0, or 1 when the sentence failed."""
        self._check()
        body = sent[:-1] if sent.endswith("\n") else sent
        if "\n" in body or "\r" in body:
            self._last = "do takes one sentence; use script\n"
            return 1
        return self._run(sent)

    def getr(self):
        """Display text from the most recent do, dor, or script."""
        self._check()
        return self._last

    def dor(self, sent):
        """One APL sentence. Returns its display text."""
        self.do(sent)
        return self.getr()

    def script(self, path):
        """Run a .gkapl file. Newlines separate statements. Returns 0 or 1."""
        self._check()
        text = Path(path).read_text(encoding="utf-8")
        return self._run(text)

    def get(self, name):
        """APL name as a numpy array. Rank 0 comes back as a 0-d array."""
        self._check()
        typ = ctypes.c_int()
        rank = ctypes.c_int()
        nelt = ctypes.c_int64()
        shape = (ctypes.c_int64 * 8)()
        data = ctypes.c_void_p()
        rc = self._so.gkapl_get(
            name.encode(), ctypes.byref(typ), ctypes.byref(rank), shape, 8,
            ctypes.byref(data), ctypes.byref(nelt),
        )
        if rc != 0:
            raise GkaplError(self._err() or "get")
        dt = _DTYPE.get(typ.value)
        if dt is None:
            raise GkaplError("type")
        if nelt.value:
            raw = ctypes.string_at(data, nelt.value * dt.itemsize)
            self._so.gkapl_free(data)
            buf = np.frombuffer(raw, dtype=dt).copy()
        else:
            buf = np.empty((0,), dtype=dt)
        if rank.value == 0:
            return np.array(buf[0], dtype=dt)
        return buf.reshape(shape[: rank.value])

    def set(self, name, data):
        """Store a numpy array, bytes, str, or Python number under an APL name."""
        self._check()
        arr = _as_array(data)
        typ = _TYPE.get(arr.dtype)
        if typ is None:
            raise GkaplError("type")
        rank = arr.ndim
        if rank > 8:
            raise GkaplError("rank")
        sh = (ctypes.c_int64 * max(rank, 1))()
        for i in range(rank):
            sh[i] = int(arr.shape[i])
        rc = self._so.gkapl_set(
            name.encode(), typ, rank, sh, arr.ctypes.data_as(ctypes.c_void_p)
        )
        if rc != 0:
            raise GkaplError(self._err() or "set")

    def _err(self):
        raw = self._so.gkapl_err()
        if not raw:
            return ""
        return raw.decode("utf-8", "replace")

    def repl(self):
        """Read a sentence, print its display. Enter .... to leave."""
        sent = input("      ")
        while sent != "....":
            res = self.dor(sent)
            if len(res) > 0:
                print(res[:-1] if res.endswith("\n") else res)
            sent = input("      ")

    def _run(self, src):
        p = self._so.gkapl_eval(src.encode())
        if not p:
            raw = self._so.gkapl_err()
            self._last = (raw.decode("utf-8", "replace") if raw else "") or "gkapl_eval"
            return -1
        text = ctypes.string_at(p).decode("utf-8")
        self._so.gkapl_free(p)
        self._last = text
        return self._so.gkapl_status()

    def _check(self):
        if not self._open:
            raise GkaplError("gkapl is not running")

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, tb):
        self.close()
        return False

    def __del__(self):
        try:
            self.close()
        except Exception:
            pass


def main():
    with Gkapl() as g:
        one = g.dor("+/⍳5")
        if g.do("v←3 3⍴⍳9") != 0:
            raise SystemExit(g.getr())
        mat = g.dor("v")
        fd, name = tempfile.mkstemp(suffix=".gkapl")
        os.close(fd)
        try:
            Path(name).write_text(
                "fib←{⍵≤1:⍵\n (∇⍵-1)+∇⍵-2}\nfib 10\n",
                encoding="utf-8",
            )
            err = g.script(name)
        finally:
            os.unlink(name)
        fib = g.getr()
        sys.stdout.write(one)
        sys.stdout.write(mat)
        sys.stdout.write(fib)
        if one != "10\n":
            raise SystemExit("+/⍳5 returned %r" % one)
        if mat != "0 1 2\n3 4 5\n6 7 8\n":
            raise SystemExit("matrix returned %r" % mat)
        apl = g.get("v")
        if apl.dtype != np.dtype("int64") or not np.array_equal(
            apl, np.arange(9).reshape(3, 3)
        ):
            raise SystemExit("apl get returned %s %r" % (apl.dtype, apl))
        if err != 0 or fib != "55\n":
            raise SystemExit("fib script returned %s %r" % (err, fib))
        if g.do("'abc") == 0 or "SYNTAX ERROR" not in g.getr():
            raise SystemExit("syntax error text was %r" % g.getr())
        if g.do("+/⍳5\n+/⍳3") == 0:
            raise SystemExit("do accepted two sentences")
        grid = np.arange(6, dtype=np.int64).reshape(2, 3)
        g.set("a", grid)
        got = g.get("a")
        shown = g.dor("a")
        if not np.array_equal(got, grid):
            raise SystemExit("get(a) returned %r" % got)
        if shown != "0 1 2\n3 4 5\n":
            raise SystemExit("matrix display was %r" % shown)
        g.set("e", np.int64(42))
        if g.dor("e+1") != "43\n" or not np.array_equal(g.get("e"), np.int64(42)):
            raise SystemExit("atom round trip failed")
        g.set("f", np.array([1.5, 2.5]))
        if not np.allclose(g.get("f"), [1.5, 2.5]):
            raise SystemExit("float round trip failed")
        g.set("c", b"ab")
        if g.get("c").tobytes() != b"ab":
            raise SystemExit("char round trip failed")
        g.set("h", np.array([1.25, 2.5], dtype=np.float32))
        h = g.get("h")
        if h.dtype != np.float32 or not np.allclose(h, [1.25, 2.5]):
            raise SystemExit("f32 round trip failed: %s %r" % (h.dtype, h))
        g.set("z", np.zeros(0, dtype=np.int64))
        if g.get("z").shape != (0,) or g.get("z").dtype != np.dtype("int64"):
            raise SystemExit("empty vector round trip failed")
    try:
        g.dor("+/⍳5")
    except GkaplError:
        pass
    else:
        raise SystemExit("closed client still ran")
    print("PASS python embed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
