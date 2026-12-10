#!/usr/bin/env python3
"""Serve build/web with an SPA fallback so /wallets/<address> survives refresh.

Usage: python3 tool/serve_web.py [port]   (default 8080)
"""
import http.server
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def send_head(self):
        path = self.translate_path(self.path.split("?", 1)[0])
        if not os.path.exists(path):
            # Unknown paths are app routes: serve index.html.
            self.path = "/index.html"
        return super().send_head()

    def end_headers(self):
        if self.path.endswith("index.html") or self.path == "/":
            self.send_header("Cache-Control", "no-cache")
        super().end_headers()


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
    print(f"Serving {os.path.normpath(ROOT)} on http://localhost:{port}")
    http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
