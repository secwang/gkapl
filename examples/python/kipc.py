"""Raw gk binary IPC client.

Speaks the gk TCP wire directly. No libgkapl, no embedded interpreter.
A sync call is the same shape as a kdb+ client: send one value, wait
for the reply.

    from kipc import Gk
    q = Gk("127.0.0.1", 5613)
    q("≢t['sym']")
    q("k #.k.t[`sym]")
    q.close()

The frame is the 8-byte little-endian header from gk src/ipc.c
(arch, msgtype, version, reserved, length) plus a bd payload, the
same bytes `1:` writes. Version 3 of that payload is what current gk
emits. Numeric vectors come back as array.array.
"""

import array
import socket
import struct
import sys


class GkError(Exception):
    pass


_HDR = 12  # type i32, subtype i32, pad i32

# array.array codes. Wire integers and floats are little-endian.
_VEC = {
    -1: ("i", 4),
    -2: ("d", 8),
    -8: ("q", 8),
    -9: ("f", 4),
}


def _need(buf, i, n):
    if i + n > len(buf):
        raise GkError("short bd")


def _i32(buf, i):
    _need(buf, i, 4)
    return struct.unpack_from("<i", buf, i)[0], i + 4


def _u64(buf, i):
    _need(buf, i, 8)
    return struct.unpack_from("<Q", buf, i)[0], i + 8


def _cstr(buf, i):
    z = buf.find(b"\x00", i)
    if z < 0:
        raise GkError("short symbol")
    return buf[i:z].decode("utf-8"), z + 1


def _vec(buf, i, n, code, size):
    nbytes = n * size
    _need(buf, i, nbytes)
    col = array.array(code)
    col.frombytes(buf[i:i + nbytes])
    if sys.byteorder != "little":
        col.byteswap()
    return col, i + nbytes


def _obj(buf, i):
    t, i = _i32(buf, i)
    st, i = _i32(buf, i)
    pad, i = _i32(buf, i)
    if pad != 0:
        raise GkError("bad bd pad")
    if t == 0:
        n, i = _u64(buf, i)
        items = []
        for _ in range(n):
            item, i = _obj(buf, i)
            items.append(item)
        if st == 0x80:
            if len(items) < 2:
                raise GkError("short dict")
            keys, vals = items[0], items[1]
            if not isinstance(keys, list) or not isinstance(vals, list):
                raise GkError("dict shape")
            if len(keys) != len(vals):
                raise GkError("dict length")
            return dict(zip(keys, vals)), i
        return items, i
    if t == 1:
        v, i = _i32(buf, i)
        return v, i
    if t == 2:
        _need(buf, i, 8)
        return struct.unpack_from("<d", buf, i)[0], i + 8
    if t == 3:
        _need(buf, i, 1)
        return chr(buf[i]), i + 1
    if t == 4:
        return _cstr(buf, i)
    if t == 6 or t == 10:
        return None, i
    if t == 8:
        _need(buf, i, 8)
        return struct.unpack_from("<q", buf, i)[0], i + 8
    if t == 9:
        _need(buf, i, 4)
        return struct.unpack_from("<f", buf, i)[0], i + 4
    if t == -3:
        n, i = _u64(buf, i)
        _need(buf, i, n)
        return buf[i:i + n].decode("utf-8"), i + n
    if t == -4:
        n, i = _u64(buf, i)
        syms = []
        for _ in range(n):
            s, i = _cstr(buf, i)
            syms.append(s)
        return syms, i
    if t in _VEC:
        n, i = _u64(buf, i)
        code, size = _VEC[t]
        return _vec(buf, i, n, code, size)
    raise GkError("bd type %s" % t)


def bd_decode(buf):
    """Decode one bd blob, including its 4-byte version header."""
    if len(buf) < 4 or buf[0] not in (2, 3):
        raise GkError("bad bd version")
    val, i = _obj(buf, 4)
    if i != len(buf):
        raise GkError("trailing bd")
    return val


def bd_encode(text):
    """Encode a Python str as a bd char vector (version 3)."""
    raw = text.encode("utf-8")
    # type -3, subtype 0, pad 0, count, bytes
    return b"\x03\x00\x00\x00" + struct.pack("<iiiQ", -3, 0, 0, len(raw)) + raw


def _bd_obj(val):
    """Encode one Python value as a bd object (no version header)."""
    if val is None:
        return struct.pack("<iii", 6, 0, 0)
    if isinstance(val, bool):
        return struct.pack("<iiii", 1, 0, 0, int(val))
    if isinstance(val, int):
        if -2**31 <= val < 2**31:
            return struct.pack("<iiii", 1, 0, 0, val)
        return struct.pack("<iiiq", 8, 0, 0, val)
    if isinstance(val, float):
        return struct.pack("<iiid", 2, 0, 0, val)
    if isinstance(val, str):
        raw = val.encode("utf-8") + b"\x00"
        return struct.pack("<iii", 4, 0, 0) + raw
    if isinstance(val, dict):
        keys = list(val)
        kb = struct.pack("<iiiQ", -4, 0, 0, len(keys))
        kb += b"".join(str(k).encode("utf-8") + b"\x00" for k in keys)
        vb = _bd_obj(list(val.values()))
        third = _bd_obj(128)
        return struct.pack("<iiiQ", 0, 0x80, 0, 3) + kb + vb + third
    if isinstance(val, (list, tuple)):
        if val and all(isinstance(x, int) and not isinstance(x, bool) for x in val):
            if all(-2**31 <= x < 2**31 for x in val):
                return struct.pack("<iiiQ", -1, 0, 0, len(val)) + struct.pack(
                    "<" + "i" * len(val), *val
                )
        body = b"".join(_bd_obj(x) for x in val)
        return struct.pack("<iiiQ", 0, 0, 0, len(val)) + body
    if hasattr(val, "tolist"):
        return _bd_obj(val.tolist())
    raise GkError("cannot encode %r" % (type(val),))


def bd_encode_val(val):
    """Encode a Python value as a bd blob (version 3). Strings become symbols."""
    return b"\x03\x00\x00\x00" + _bd_obj(val)


def _frame(payload, msgtype):
    # v1 while the message fits the old 31-bit length. v2 (u64 length)
    # only when it does not. Length includes the header.
    n = len(payload)
    if n + 8 <= 0x7FFFFFFF:
        return struct.pack("<BBBBI", 1, msgtype, 1, 0, 8 + n) + payload
    return struct.pack("<BBBBQ", 1, msgtype, 2, 0, 12 + n) + payload


def _readn(sock, n):
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise GkError("connection closed")
        buf += chunk
    return bytes(buf)


def _read_frame(sock):
    hdr = _readn(sock, 8)
    arch, msgtype, ver, reserved = struct.unpack_from("<BBBB", hdr)
    if arch != 1 or reserved != 0 or msgtype > 3:
        raise GkError("bad ipc header")
    if ver == 1:
        (total,) = struct.unpack_from("<I", hdr, 4)
        if total < 8:
            raise GkError("bad ipc length")
        body = _readn(sock, total - 8)
        return msgtype, body, total
    if ver == 2:
        (total,) = struct.unpack("<Q", hdr[4:8] + _readn(sock, 4))
        if total < 12:
            raise GkError("bad ipc length")
        body = _readn(sock, total - 12)
        return msgtype, body, total
    raise GkError("bad ipc version")


class Gk:
    """One persistent sync connection. `q(text)` sends a char vector."""

    def __init__(self, host="127.0.0.1", port=5613, timeout=30):
        self.host = host
        self.port = port
        self.sock = socket.create_connection((host, port), timeout)
        self.sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        self.sock.settimeout(timeout)
        self.last_bytes = 0

    def _ask(self, payload):
        self.sock.sendall(_frame(payload, 1))  # SYNC_REQ
        msgtype, body, total = _read_frame(self.sock)
        self.last_bytes = total
        val = bd_decode(body)
        if msgtype == 3:
            raise GkError(val if isinstance(val, str) else repr(val))
        if msgtype != 2:
            raise GkError("unexpected ipc message %s" % msgtype)
        return val

    def __call__(self, text):
        if not isinstance(text, str):
            raise GkError("query is a string")
        return self._ask(bd_encode(text))

    def send(self, val):
        """Send a structured K value (list, dict, symbol, number)."""
        return self._ask(bd_encode_val(val))

    def close(self):
        try:
            self.sock.close()
        except OSError:
            pass

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()


def _selftest():
    hello = bytes.fromhex(
        "03000000fdffffff0000000000000000050000000000000068656c6c6f")
    if bd_encode("hello") != hello:
        raise SystemExit("encode hello")
    if bd_decode(hello) != "hello":
        raise SystemExit("decode hello")
    empty = bytes.fromhex("03000000fdffffff00000000000000000000000000000000")
    if bd_decode(empty) != "":
        raise SystemExit("decode empty")
    ivec = bytes.fromhex(
        "03000000ffffffff00000000000000000300000000000000010000000200000003000000")
    got = bd_decode(ivec)
    if list(got) != [1, 2, 3]:
        raise SystemExit("decode i32")
    rec = ["set", "ord", {"id": [1, 2], "qty": [10, 20]}]
    got = bd_decode(bd_encode_val(rec))
    if got[0] != "set" or got[1] != "ord" or list(got[2]["id"]) != [1, 2] or list(got[2]["qty"]) != [10, 20]:
        raise SystemExit("encode record")
    print("PASS kipc codec")


if __name__ == "__main__":
    _selftest()
