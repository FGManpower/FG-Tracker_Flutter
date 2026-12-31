#!/usr/bin/env python3
"""
Local CORS reverse proxy for FG-Tracker Flutter Web development.
Forwards http://localhost:8080/* -> https://api.fgtracker.fgmanpower.co.in/*
and adds permissive CORS headers so Chrome on localhost:8000 does not block
Authorization headers or preflight OPTIONS requests.
"""
import http.server
import ssl
import sys
import urllib.error
import urllib.request

TARGET = "https://api.fgtracker.fgmanpower.co.in"
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
SSL_CTX = ssl.create_default_context()


class CorsProxyHandler(http.server.BaseHTTPRequestHandler):
    def _send_cors_headers(self):
        origin = self.headers.get("Origin", "*")
        self.send_header("Access-Control-Allow-Origin", origin)
        self.send_header("Access-Control-Allow-Credentials", "true")
        self.send_header(
            "Access-Control-Allow-Methods",
            "GET, POST, PUT, PATCH, DELETE, OPTIONS, HEAD",
        )
        self.send_header(
            "Access-Control-Allow-Headers",
            self.headers.get(
                "Access-Control-Request-Headers",
                "Authorization, Content-Type, Accept, Origin, X-Requested-With",
            ),
        )
        self.send_header("Access-Control-Max-Age", "86400")

    def do_OPTIONS(self):
        self.send_response(204)
        self._send_cors_headers()
        self.end_headers()

    def _proxy(self):
        url = f"{TARGET}{self.path}"
        length = int(self.headers.get("Content-Length", "0") or "0")
        body = self.rfile.read(length) if length > 0 else None

        headers = {}
        for k, v in self.headers.items():
            kl = k.lower()
            if kl in ("host", "origin", "referer", "content-length", "connection"):
                continue
            headers[k] = v

        req = urllib.request.Request(url, data=body, headers=headers, method=self.command)
        try:
            with urllib.request.urlopen(req, context=SSL_CTX, timeout=30) as resp:
                data = resp.read()
                self.send_response(resp.status)
                for k, v in resp.getheaders():
                    kl = k.lower()
                    if kl.startswith("access-control-") or kl in (
                        "transfer-encoding",
                        "connection",
                    ):
                        continue
                    self.send_header(k, v)
                self._send_cors_headers()
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
        except urllib.error.HTTPError as e:
            data = e.read()
            self.send_response(e.code)
            self._send_cors_headers()
            ct = e.headers.get("Content-Type", "application/json")
            self.send_header("Content-Type", ct)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        except Exception as e:
            msg = str(e).encode("utf-8")
            self.send_response(502)
            self._send_cors_headers()
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers()
            self.wfile.write(msg)

    def do_GET(self):
        self._proxy()

    def do_POST(self):
        self._proxy()

    def do_PUT(self):
        self._proxy()

    def do_PATCH(self):
        self._proxy()

    def do_DELETE(self):
        self._proxy()

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), CorsProxyHandler)
    print(f"FG-Tracker CORS proxy listening on http://localhost:{PORT} -> {TARGET}")
    server.serve_forever()
