# TABARC-Code
# server/mock_server.py
#
# A tiny file-backed API mock server.
# The goal is "good enough for dev" not "perfect HTTP semantics".
#
# Late-night note:
# - yes, this ignores query strings for routing
# - yes, that's on purpose
# - if you want real routing, go build it and enjoy the maintenance

import argparse
import json
import mimetypes
import os
import re
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse

STATUS_SUFFIX_RE = re.compile(r"^(?P<name>.+)__(?P<code>\d{3})$")

def _pick_content_type(path: str) -> str:
    ctype, _ = mimetypes.guess_type(path)
    return ctype or "application/octet-stream"

def _route_candidates(route_root: str, url_path: str):
    base = url_path.rstrip("/")
    if base == "":
        base = "/"
    if base == "/":
        base = "/index"
    base = base.lstrip("/")

    # direct file
    for ext in (".json", ".txt", ".html"):
        yield os.path.join(route_root, base + ext)

    # folder index
    for ext in (".json", ".txt", ".html"):
        yield os.path.join(route_root, base, "index" + ext)

def _extract_status_from_filename(path: str) -> int:
    fn = os.path.basename(path)
    stem, _ext = os.path.splitext(fn)
    m = STATUS_SUFFIX_RE.match(stem)
    if not m:
        return 200
    return int(m.group("code"))

def _candidate_with_status(path: str, code: int) -> str:
    stem, ext = os.path.splitext(path)
    return f"{stem}__{code}{ext}"

class Handler(BaseHTTPRequestHandler):
    server_version = "TABARC-MockServer/1.0"

    def log_message(self, fmt, *args):
        if getattr(self.server, "quiet", False):
            return
        super().log_message(fmt, *args)

    def do_GET(self):
        parsed = urlparse(self.path)
        url_path = parsed.path

        try:
            self._handle(url_path)
        except Exception as e:
            self.send_response(500)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write((f"Internal error: {e}\n").encode("utf-8"))

    def _handle(self, url_path: str):
        route_root = self.server.route_root

        matched = None
        status_code = 200

        for candidate in _route_candidates(route_root, url_path):
            # Probe for common status variants first, then plain file.
            probes = []
            for code in (200, 201, 202, 204, 301, 302, 400, 401, 403, 404, 409, 418, 429, 500, 503):
                probes.append(_candidate_with_status(candidate, code))
            probes.append(candidate)

            for p in probes:
                if os.path.isfile(p):
                    matched = p
                    status_code = _extract_status_from_filename(p)
                    break
            if matched:
                break

        delay_ms = getattr(self.server, "delay_ms", 0)
        if delay_ms:
            import time
            time.sleep(delay_ms / 1000.0)

        if not matched:
            self.send_response(404)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.end_headers()
            body = {"error": "not_found", "path": url_path}
            self.wfile.write((json.dumps(body, indent=2) + "\n").encode("utf-8"))
            return

        ctype = _pick_content_type(matched)
        with open(matched, "rb") as f:
            data = f.read()

        if ctype == "application/json":
            try:
                obj = json.loads(data.decode("utf-8"))
                data = (json.dumps(obj, indent=2) + "\n").encode("utf-8")
            except Exception:
                pass

        if ctype.startswith("text/") or ctype == "application/json":
            if b"\r\n" not in data:
                # keep line endings civil-ish for text
                data = data.replace(b"\n", b"\r\n")

        self.send_response(status_code)
        if ctype.startswith("text/") or ctype == "application/json":
            self.send_header("Content-Type", f"{ctype}; charset=utf-8")
        else:
            self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--routes", required=True, help="Routes directory (contains api/ etc)")
    ap.add_argument("--bind", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=8000)
    ap.add_argument("--quiet", action="store_true")
    ap.add_argument("--delay-ms", type=int, default=0)
    args = ap.parse_args()

    route_root = os.path.abspath(args.routes)

    class Server(HTTPServer):
        def __init__(self, addr, handler):
            super().__init__(addr, handler)
            self.route_root = route_root
            self.quiet = args.quiet
            self.delay_ms = args.delay_ms

    httpd = Server((args.bind, args.port), Handler)

    if not args.quiet:
        print(f"Routes: {route_root}")
        print(f"Listening: http://{args.bind}:{args.port}")

    httpd.serve_forever()

if __name__ == "__main__":
    main()
