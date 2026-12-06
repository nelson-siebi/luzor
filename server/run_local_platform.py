#!/usr/bin/env python3
"""
Local all-in-one LUZOR Platform Preview Server (Web Portal + API + Admin).
Runs strictly on localhost (127.0.0.1:8766) without touching the live VPS.
"""

from __future__ import annotations

import argparse
import mimetypes
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

import api_server

ROOT_DIR = Path(__file__).resolve().parent.parent
WEB_DIR = ROOT_DIR / "web"
BUILD_WEB_DIR = ROOT_DIR / "build" / "web"


class LocalPlatformHandler(api_server.LuzorHandler):
    def do_GET(self) -> None:
        path = urlparse(self.path).path
        if path.startswith("/api/") or path == "/health":
            super().do_GET()
            return

        if path == "/play" or path.startswith("/play/"):
            rel = path[6:] if path.startswith("/play/") else ""
            if rel == "" or rel.endswith("/"):
                rel += "index.html"
            target = (BUILD_WEB_DIR / rel).resolve()
            if not str(target).startswith(str(BUILD_WEB_DIR.resolve())) or not target.is_file():
                self.send_error(404, "Fichier WebGL introuvable")
                return
            self._serve_file(target)
            return

        rel = path.lstrip("/") or "index.html"
        target = (WEB_DIR / rel).resolve()
        if not str(target).startswith(str(WEB_DIR.resolve())) or not target.is_file():
            self.send_error(404, "Page introuvable")
            return
        self._serve_file(target)

    def _serve_file(self, target: Path) -> None:
        ctype, _ = mimetypes.guess_type(str(target))
        if target.suffix == ".wasm":
            ctype = "application/wasm"
        elif target.suffix == ".webp":
            ctype = "image/webp"
        elif target.suffix == ".woff2":
            ctype = "font/woff2"
        raw = target.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", ctype or "application/octet-stream")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)


def ensure_admin(email: str, password: str) -> None:
    api_server.init_db()
    pw_hash, salt = api_server.hash_password(password)
    with api_server._DB_LOCK:
        con = api_server._conn()
        try:
            row = con.execute("SELECT id FROM users WHERE email = ?", (email.lower(),)).fetchone()
            if row:
                con.execute("UPDATE users SET role='admin', is_verified=1, password_hash=?, salt=? WHERE id=?", (pw_hash, salt, row["id"]))
            else:
                con.execute(
                    "INSERT INTO users(username, email, password_hash, salt, role, is_verified, created_at) VALUES(?,?,?,?,?,?,?)",
                    ("NelsiusAdmin", email.lower(), pw_hash, salt, "admin", 1, int(time.time())),
                )
            con.commit()
        finally:
            con.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="LUZOR Local Platform Preview")
    parser.add_argument("--port", type=int, default=8766)
    parser.add_argument("--create-admin", nargs=2, metavar=("EMAIL", "PASSWORD"))
    args = parser.parse_args()

    api_server.init_db()
    if args.create_admin:
        ensure_admin(args.create_admin[0], args.create_admin[1])
        print(f"Admin account ready: {args.create_admin[0]}")

    stop_evt = threading.Event()
    worker = threading.Thread(target=api_server._email_worker, args=(stop_evt,), daemon=True)
    worker.start()

    srv = ThreadingHTTPServer(("127.0.0.1", args.port), LocalPlatformHandler)
    print(f"LUZOR Local Portal: http://127.0.0.1:{args.port}/")
    print(f"LUZOR Admin Panel : http://127.0.0.1:{args.port}/admin.html")
    print(f"LUZOR WebGL Client: http://127.0.0.1:{args.port}/play/")
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        stop_evt.set()
        srv.server_close()


if __name__ == "__main__":
    main()
