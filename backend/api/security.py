"""Lightweight in-memory rate limiting and JSON response helpers."""
from __future__ import annotations

import json
import threading
import time
from collections import defaultdict, deque


class RateLimiter:
    """Sliding-window request limiter keyed by client IP."""

    def __init__(self, max_requests: int = 60, window_seconds: float = 60.0):
        self.max_requests = max(1, max_requests)
        self.window_seconds = window_seconds
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = threading.Lock()

    def allow(self, key: str) -> tuple[bool, int]:
        now = time.monotonic()
        with self._lock:
            bucket = self._hits[key]
            while bucket and now - bucket[0] >= self.window_seconds:
                bucket.popleft()
            if len(bucket) >= self.max_requests:
                retry_after = max(1, int(self.window_seconds - (now - bucket[0])) + 1)
                return False, retry_after
            bucket.append(now)
            # Periodically prune idle clients to keep memory bounded.
            if len(self._hits) > 512:
                for idle in [k for k, v in self._hits.items() if not v]:
                    del self._hits[idle]
            return True, 0


def dumps(payload: dict) -> bytes:
    return json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def ok(data: dict, status: int = 200) -> tuple[int, dict]:
    return status, {"ok": True, "data": data}


def fail(code: str, message: str, status: int = 400, details: dict | None = None) -> tuple[int, dict]:
    error: dict = {"code": code, "message": message}
    if details:
        error["details"] = details
    return status, {"ok": False, "error": error}
