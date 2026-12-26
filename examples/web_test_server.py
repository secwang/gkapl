#!/usr/bin/env python3
"""Deterministic local HTTP/HTTPS/WebSocket test server for gkapl examples.

Usage: python3 examples/web_test_server.py <tmpdir>

Writes a self-signed localhost certificate to <tmpdir>/cert.pem (and key.pem),
then serves:
  HTTP  on 127.0.0.1:18080  (GET /get, POST /post)
  HTTPS on 127.0.0.1:18443  (same handlers, localhost cert)
  WS    on 127.0.0.1:18081  (echo frames)
  WSS   on 127.0.0.1:18444  (echo frames, localhost cert)
Environment variables GKAPL_TEST_{HTTP,HTTPS,WS,WSS}_PORT override ports.
Prints READY once all listeners are up.  No external network is used.
"""
import base64
import hashlib
import os
import socket
import ssl
import struct
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def make_handler():
    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, fmt, *args):
            pass

        def _send(self, body, ctype="application/json"):
            self.send_response(200)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            if self.path.startswith("/get"):
                body = b'{"method":"GET","gkapl":"ok"}'
            else:
                body = b'{"method":"GET","gkapl":"ok"}'
            self._send(body)

        def do_POST(self):
            n = int(self.headers.get("Content-Length", "0"))
            data = self.rfile.read(n)
            body = b'{"method":"POST","payload":' + data + b"}"
            self._send(body)

    return Handler


def recv_exact(c, n):
    out = b""
    while len(out) < n:
        chunk = c.recv(n - len(out))
        if not chunk:
            raise ConnectionError("eof")
        out += chunk
    return out


def ws_conn(c, is_tls):
    try:
        data = b""
        while b"\r\n\r\n" not in data:
            chunk = c.recv(4096)
            if not chunk:
                return
            data += chunk
        headers = {}
        for line in data.split(b"\r\n")[1:]:
            if b":" in line:
                k, v = line.split(b":", 1)
                headers[k.strip().lower()] = v.strip()
        key = headers.get(b"sec-websocket-key", b"")
        acc = base64.b64encode(
            hashlib.sha1(key + b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest()
        )
        resp = (
            b"HTTP/1.1 101 Switching Protocols\r\n"
            b"Upgrade: websocket\r\n"
            b"Connection: Upgrade\r\n"
            b"Sec-WebSocket-Accept: " + acc + b"\r\n\r\n"
        )
        c.sendall(resp)
        c.settimeout(5)
        while True:
            b1 = recv_exact(c, 2)
            op = b1[0] & 0x0F
            masked = b1[1] >> 7
            ln = b1[1] & 0x7F
            if ln == 126:
                ln = struct.unpack("!H", recv_exact(c, 2))[0]
            elif ln == 127:
                ln = struct.unpack("!Q", recv_exact(c, 8))[0]
            mask = recv_exact(c, 4) if masked else b""
            payload = recv_exact(c, ln) if ln else b""
            if masked:
                payload = bytes(b ^ mask[i % 4] for i, b in enumerate(payload))
            if op == 8:
                return
            if op == 9:
                out_op = 10
            elif op in (1, 2):
                out_op = op
            else:
                continue
            hdr = bytes([0x80 | out_op])
            if len(payload) < 126:
                hdr += bytes([len(payload)])
            elif len(payload) < 65536:
                hdr += bytes([126]) + struct.pack("!H", len(payload))
            else:
                hdr += bytes([127]) + struct.pack("!Q", len(payload))
            try:
                c.sendall(hdr + payload)
            except OSError:
                return
            if op in (1, 2):
                try:
                    c.sendall(b"\x88\x00")
                    c.settimeout(1)
                    while True:
                        h = recv_exact(c, 2)
                        o2 = h[0] & 0x0F
                        m2 = h[1] >> 7
                        l2 = h[1] & 0x7F
                        if l2 == 126:
                            l2 = struct.unpack("!H", recv_exact(c, 2))[0]
                        elif l2 == 127:
                            l2 = struct.unpack("!Q", recv_exact(c, 8))[0]
                        if m2:
                            recv_exact(c, 4)
                        if l2:
                            recv_exact(c, l2)
                        if o2 == 8:
                            break
                except Exception:
                    pass
                return
    except Exception:
        pass
    finally:
        try:
            if is_tls:
                try:
                    c.unwrap()
                except Exception:
                    pass
            c.close()
        except OSError:
            pass


def ws_listener(port, tls_ctx=None):
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", port))
    srv.listen(16)
    while True:
        c, _ = srv.accept()
        if tls_ctx is not None:
            try:
                c = tls_ctx.wrap_socket(c, server_side=True)
            except Exception:
                try:
                    c.close()
                except OSError:
                    pass
                continue
        threading.Thread(target=ws_conn, args=(c, tls_ctx is not None), daemon=True).start()


def env_port(name, default):
    v = os.environ.get(name, "")
    return int(v) if v else default


def main():
    tmp = sys.argv[1] if len(sys.argv) > 1 else "/tmp"
    cert = os.path.join(tmp, "cert.pem")
    key = os.path.join(tmp, "key.pem")
    subprocess.check_call(
        [
            "openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes",
            "-keyout", key, "-out", cert, "-days", "1",
            "-subj", "/CN=localhost",
            "-addext", "subjectAltName=DNS:localhost,IP:127.0.0.1",
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    http_port = env_port("GKAPL_TEST_HTTP_PORT", 18080)
    https_port = env_port("GKAPL_TEST_HTTPS_PORT", 18443)
    ws_port = env_port("GKAPL_TEST_WS_PORT", 18081)
    wss_port = env_port("GKAPL_TEST_WSS_PORT", 18444)
    handler = make_handler()
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(certfile=cert, keyfile=key)

    class TLSHTTPServer(ThreadingHTTPServer):
        def get_request(self):
            sock, addr = super().get_request()
            return ctx.wrap_socket(sock, server_side=True), addr

    httpd = ThreadingHTTPServer(("127.0.0.1", http_port), handler)
    httpsd = TLSHTTPServer(("127.0.0.1", https_port), handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    threading.Thread(target=httpsd.serve_forever, daemon=True).start()
    threading.Thread(target=ws_listener, args=(ws_port,), daemon=True).start()
    threading.Thread(target=ws_listener, args=(wss_port, ctx), daemon=True).start()
    print("READY", flush=True)
    threading.Event().wait()


if __name__ == "__main__":
    main()
