"""Zero-dependency HTTP backend for the anonymous salary benchmarking app."""
from __future__ import annotations

import json
import sys
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

if __package__ is None or __package__ == "":
    sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from backend.api.handlers import SalaryAPI
from backend.api.security import RateLimiter, dumps, fail
from backend.config import (
    CORS_ORIGINS,
    HOST,
    PORT,
    RATE_LIMIT_PER_MINUTE,
    SEED_SYNTHETIC,
)
from backend.database.db import init_db
from backend.scripts.seed import seed

MAX_BODY_BYTES = 16 * 1024


class SalaryRequestHandler(BaseHTTPRequestHandler):
    server_version = "PayLensAPI/1.0"
    protocol_version = "HTTP/1.1"

    @property
    def api(self) -> SalaryAPI:
        return self.server.api  # type: ignore[attr-defined]

    @property
    def limiter(self) -> RateLimiter:
        return self.server.limiter  # type: ignore[attr-defined]

    def _allowed_origin(self) -> str:
        origin = self.headers.get("Origin", "")
        if origin in CORS_ORIGINS:
            return origin
        if "*" in CORS_ORIGINS:
            return "*"
        return CORS_ORIGINS[0] if CORS_ORIGINS else "null"

    def end_headers(self) -> None:
        self.send_header("Access-Control-Allow-Origin", self._allowed_origin())
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Vary", "Origin")
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        super().end_headers()

    def _send(self, status: int, payload: dict, extra: dict[str, str] | None = None) -> None:
        body = dumps(payload)
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        for key, value in (extra or {}).items():
            self.send_header(key, value)
        self.end_headers()
        self.wfile.write(body)

    def _check_rate_limit(self) -> bool:
        allowed, retry_after = self.limiter.allow(self.client_address[0])
        if not allowed:
            self._send(429, fail(
                "rate_limited",
                "Too many requests. Please wait before trying again.",
                429,
            )[1], {"Retry-After": str(retry_after)})
            return False
        return True

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(204)
        self.send_header("Access-Control-Max-Age", "600")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        if not self._check_rate_limit():
            return
        parsed = urlsplit(self.path)
        query = {k: v[0] for k, v in parse_qs(parsed.query, keep_blank_values=True).items()}
        status, payload = self.api.handle("GET", parsed.path, query, None)
        self._send(status, payload)

    def do_POST(self) -> None:  # noqa: N802
        if not self._check_rate_limit():
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            self._send(400, fail("invalid_request", "Invalid Content-Length", 400)[1])
            return
        if length <= 0 or length > MAX_BODY_BYTES:
            self._send(400, fail("invalid_request", "Request body is empty or too large", 400)[1])
            return
        try:
            body = json.loads(self.rfile.read(length).decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError):
            self._send(400, fail("invalid_json", "Request body must be valid JSON", 400)[1])
            return
        parsed = urlsplit(self.path)
        query = {k: v[0] for k, v in parse_qs(parsed.query, keep_blank_values=True).items()}
        status, payload = self.api.handle("POST", parsed.path, query, body)
        self._send(status, payload)

    def log_message(self, format: str, *args) -> None:  # noqa: A002
        stamp = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        print(f"[{stamp}] {self.client_address[0]} - {format % args}", flush=True)


def create_server(host: str = HOST, port: int = PORT, db_path=None) -> ThreadingHTTPServer:
    init_db(db_path)
    if SEED_SYNTHETIC:
        conn = init_db(db_path)
        try:
            count = conn.execute("SELECT COUNT(*) FROM salary_submissions").fetchone()[0]
        finally:
            conn.close()
        if count == 0:
            print("[server] Database is empty; loading SYNTHETIC demonstration records.", flush=True)
            seed(db_path)
    server = ThreadingHTTPServer((host, port), SalaryRequestHandler)
    server.api = SalaryAPI(db_path=db_path)  # type: ignore[attr-defined]
    server.limiter = RateLimiter(RATE_LIMIT_PER_MINUTE)  # type: ignore[attr-defined]
    return server


def main() -> None:
    server = create_server()
    print(f"[server] PayLens API listening on http://{HOST}:{PORT} "
          f"(CORS origins: {', '.join(CORS_ORIGINS)})", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("[server] Shutting down.", flush=True)
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
