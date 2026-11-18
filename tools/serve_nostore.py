"""Serve the built game with caching disabled, so a reload always shows the
current play.html instead of a stale copy from the browser cache.

Usage: python tools/serve_nostore.py [port] [dir]
Defaults: port 8124, dir game/
"""
import functools
import http.server
import os
import sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8124
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "game")


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()

    def log_message(self, *args):
        pass


print(f"serving {DIR} at http://localhost:{PORT}/ (no-store)")
http.server.ThreadingHTTPServer(("", PORT), functools.partial(Handler, directory=DIR)).serve_forever()
