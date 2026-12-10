#!/usr/bin/env python3
"""Serve build/web like a real static host, so local timings are realistic.

- SPA fallback: /wallets/<address> survives refresh.
- gzip for text and wasm (main.dart.js 3.1 MB -> ~0.9 MB), compressed once
  per file and cached, as a CDN would.
- index.html is never cached; everything else revalidates (If-Modified-Since
  -> 304), because Flutter's output file names are not content-hashed.
- Cross-origin isolated (COOP/COEP), so a --wasm build's skwasm renderer runs
  multi-threaded. Everything the app loads cross-origin allows it: the
  engine and Roboto on gstatic send CORP + CORS headers, the Hyperliquid REST
  API sends CORS headers, and WebSockets are not subject to COEP. A real host
  needs the same two headers.

Usage: python3 tool/serve_web.py [port] [dir]   (defaults: 8080, build/web)
"""
import gzip
import http.server
import os
import sys
from email.utils import formatdate

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")

COMPRESSIBLE = (
    ".js", ".mjs", ".wasm", ".json", ".html", ".css", ".otf", ".ttf",
    ".frag", ".bin", ".symbols", ".map", "NOTICES",
)

_gzip_cache = {}  # path -> (mtime, bytes)


def _gzipped(path):
    mtime = os.path.getmtime(path)
    hit = _gzip_cache.get(path)
    if hit and hit[0] == mtime:
        return hit[1]
    with open(path, "rb") as f:
        data = gzip.compress(f.read(), compresslevel=6)
    _gzip_cache[path] = (mtime, data)
    return data


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def send_head(self):
        path = self.translate_path(self.path.split("?", 1)[0])
        if not os.path.exists(path):
            # Unknown paths are app routes: serve index.html.
            self.path = "/index.html"
            path = self.translate_path(self.path)
        if os.path.isdir(path):
            return super().send_head()
        accepts_gzip = "gzip" in self.headers.get("Accept-Encoding", "")
        if not (accepts_gzip and path.endswith(COMPRESSIBLE)):
            return super().send_head()

        mtime = os.path.getmtime(path)
        since = self.headers.get("If-Modified-Since")
        last_modified = formatdate(mtime, usegmt=True)
        if since == last_modified:
            self.send_response(304)
            self.end_headers()
            return None

        body = _gzipped(path)
        self.send_response(200)
        self.send_header("Content-Type", self.guess_type(path))
        self.send_header("Content-Encoding", "gzip")
        self.send_header("Vary", "Accept-Encoding")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Last-Modified", last_modified)
        self.end_headers()
        return _Body(body)

    def end_headers(self):
        if self.path.endswith("index.html") or self.path == "/":
            self.send_header("Cache-Control", "no-cache")
        else:
            self.send_header("Cache-Control", "public, max-age=0, must-revalidate")
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        super().end_headers()


class _Body:
    """File-like wrapper so SimpleHTTPRequestHandler can copy bytes out."""

    def __init__(self, data):
        self._data = data
        self._done = False

    def read(self, n=-1):
        if self._done:
            return b""
        self._done = True
        return self._data

    def close(self):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
    if len(sys.argv) > 2:
        ROOT = os.path.abspath(sys.argv[2])
    print(f"Serving {os.path.normpath(ROOT)} on http://localhost:{port}")
    http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
