#!/usr/bin/env python3
"""End-to-end automated verification for server/api_server.py."""

import json
import os
import sqlite3
import tempfile
import threading
import time
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer

import api_server


def req(base: str, method: str, path: str, body=None, token: str = ""):
    data = json.dumps(body).encode("utf-8") if body is not None else None
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    r = urllib.request.Request(base + path, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(r, timeout=5) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8"))


def main() -> None:
    tmp = tempfile.NamedTemporaryFile(suffix=".db", delete=False)
    tmp.close()
    api_server.DB_PATH = tmp.name
    api_server.init_db()
    stop_evt = threading.Event()
    worker = threading.Thread(target=api_server._email_worker, args=(stop_evt,), daemon=True)
    worker.start()

    srv = ThreadingHTTPServer(("127.0.0.1", 0), api_server.LuzorHandler)
    port = srv.server_address[1]
    t = threading.Thread(target=srv.serve_forever, daemon=True)
    t.start()
    base = f"http://127.0.0.1:{port}"

    try:
        st, d = req(base, "GET", "/api/health")
        assert st == 200 and d["ok"] is True

        st, d = req(base, "POST", "/api/auth/register", {"username": "PilotTest", "email": "pilot@luzor.test", "password": "secret123"})
        assert st == 201, (st, d)

        # Read generated verify_code from SQLite and check email queue processed
        time.sleep(0.15)
        con = sqlite3.connect(tmp.name)
        code = con.execute("SELECT verify_code FROM users WHERE email='pilot@luzor.test'").fetchone()[0]
        q_status = con.execute("SELECT status FROM email_queue WHERE to_email='pilot@luzor.test'").fetchone()[0]
        con.close()
        assert len(code) == 6
        assert q_status == "sent", q_status

        st, d = req(base, "POST", "/api/auth/verify-email", {"email": "pilot@luzor.test", "code": code})
        assert st == 200 and "access_token" in d, (st, d)
        token = d["access_token"]

        st, d = req(base, "POST", "/api/auth/login", {"email": "pilot@luzor.test", "password": "secret123"})
        assert st == 200 and d["user"]["username"] == "PilotTest"

        st, d = req(base, "POST", "/api/profile/sync", {"equipped_car_id": "vantor_gt_s", "best_times": {"douala_port": 102.45}}, token=token)
        assert st == 200 and d["user"]["best_times"]["douala_port"] == 102.45

        st, d = req(base, "GET", "/api/leaderboard")
        assert st == 200 and len(d) == 1 and d[0]["username"] == "PilotTest"

        st, d = req(base, "GET", "/api/content/manifest.json")
        assert st == 200 and "packs" in d

        # Non-admin must get 403
        st, _ = req(base, "POST", "/api/admin/config", {"commission_pct": 8}, token=token)
        assert st == 403

        # NelsiusPay (+237) & Escrow unit tests
        import hashlib, hmac
        from nelsiupay_escrow import EscrowLobby, normalize_cm_phone, verify_webhook_signature
        assert normalize_cm_phone("6 77 12 34 56") == "+237677123456"
        assert normalize_cm_phone("+237699001122") == "+237699001122"
        raw = b'{"event":"payment.paid","amount":1000}'
        sig = hmac.new(b"whsec_test", raw, hashlib.sha256).hexdigest()
        assert verify_webhook_signature(raw, "sha256=" + sig, "whsec_test") is True
        assert verify_webhook_signature(raw, "sha256=bad", "whsec_test") is False

        esc = EscrowLobby(room_code="ABCD", stake_fcfa=1000, commission_pct=10.0)
        esc.record_deposit(1, 1000)
        assert esc.can_start([1, 2]) is False
        esc.record_deposit(2, 1000)
        assert esc.can_start([1, 2]) is True
        esc.lock_for_race([1, 2])
        payout, comm = esc.settle_winner(1)
        assert (payout, comm) == (1800, 200), (payout, comm)

        esc2 = EscrowLobby(room_code="EFGH", stake_fcfa=500)
        esc2.record_deposit(3, 500)
        assert esc2.refund_all() == {3: 500}
        assert esc2.status == "REFUNDED"

        print("ALL API & ESCROW TESTS PASSED")
    finally:
        stop_evt.set()
        srv.shutdown()
        srv.server_close()
        try:
            os.unlink(tmp.name)
        except OSError:
            pass


if __name__ == "__main__":
    main()
