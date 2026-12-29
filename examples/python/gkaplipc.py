"""Connection to a remote gkapl/apldb process.

Each call sends APL (or K, with a leading "k ") and returns the reply
decoded from the gk IPC payload: dicts, lists, numbers, strings.
No embed and no display text.

    from gkaplipc import Gkapl
    with Gkapl("127.0.0.1", 5614) as db:
        db("'ord' gdb_set gdb_mk (('id' 'qty') ((1 2) (10 20)))")
        print(db("gdb_get 'ord'"))

Start the process with:
    sleep 120 | bin/gkapl examples/python/dbserver.gkapl
"""

import array
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kipc import Gk, GkError  # noqa: E402

GkaplError = GkError


def py(val):
    """Turn bd vectors into plain Python lists. Dicts and lists recurse."""
    if isinstance(val, array.array):
        return val.tolist()
    if isinstance(val, dict):
        return {k: py(v) for k, v in val.items()}
    if isinstance(val, list):
        return [py(v) for v in val]
    return val


class Gkapl:
    """One persistent connection. `db(apl)` evaluates on the remote process."""

    def __init__(self, host="127.0.0.1", port=5614, timeout=30):
        self.gk = Gk(host, port, timeout)

    def __call__(self, text):
        return py(self.gk(text))

    def k(self, text):
        if not isinstance(text, str):
            raise GkaplError("query is a string")
        return self("k " + text)

    def send(self, val):
        """Send a structured value (tick/feed records)."""
        return py(self.gk.send(val))

    def close(self):
        self.gk.close()

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()
