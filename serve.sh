#!/bin/sh
set -eu
cd "$(dirname "$0")" || exit 1
mkdir -p counts place guestbook

exec python3 - <<'PY'
from http.server import CGIHTTPRequestHandler, ThreadingHTTPServer
import os


class AWKwardHandler(CGIHTTPRequestHandler):
    def _rewire_status(self):
        base, q = self.path.split("?", 1) if "?" in self.path else (self.path, "")
        if base == "/status" or base == "/status/":
            self.path = "/cgi-bin/status.awk" + ("?" + q if q else "")

    def do_GET(self):
        self._rewire_status()
        return super().do_GET()

    def do_HEAD(self):
        self._rewire_status()
        return super().do_HEAD()

    def do_POST(self):
        self._rewire_status()
        return super().do_POST()


def main(port):
    server = ThreadingHTTPServer(("", port), AWKwardHandler)
    server.serve_forever()


if __name__ == "__main__":
    main(int(os.environ.get("PORT", "8000")))
PY
