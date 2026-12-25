#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest="$(cd "${1:-build}" && pwd)"
fixture="$(mktemp -d "$dest/probe.XXXXXXXX")"
ditto "$dest/Test.app" "$fixture/Test.app"
export PERDE_CACHE="${PERDE_CACHE:-$dest/ModuleCache}"
python3 - "$fixture" <<'PY'
import http.server, os, pathlib, subprocess, sys, threading

root = pathlib.Path(sys.argv[1])
app = root / "Test.app"

class Fixture(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/fixture.xml":
            self.send_error(404)
            return
        data = (root / "fixture.xml").read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "application/xml")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

with http.server.HTTPServer(("127.0.0.1", 0), Fixture) as server:
    url = f"http://127.0.0.1:{server.server_port}/fixture.xml"
    subprocess.run(["swift", "-module-cache-path", os.environ["PERDE_CACHE"],
                    "Tests/UpdateFixture.swift", root, url], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", app], check=True)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    sys.exit(subprocess.run([app / "Contents/MacOS/Perde", root / "Tests", "--updates"], timeout=25).returncode)
PY
