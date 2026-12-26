"""HTTP API route handlers for anonymous salary benchmarking."""
from __future__ import annotations

import json
import sqlite3
from contextlib import closing
from datetime import datetime, timezone
from typing import Any

from backend.api.security import fail, ok
from backend.api.stats import percentile, summarize
from backend.api.validation import (
    CITIES,
    COMPANY_SIZES,
    EXPERIENCE_LEVELS,
    ROLES,
    ValidationError,
    validate_currency,
    validate_filter,
    validate_submission,
)
from backend.config import MIN_SAMPLE_SIZE
from backend.database.db import connect

FILTER_CHOICES = {
    "role": ROLES,
    "city": CITIES,
    "experience_level": EXPERIENCE_LEVELS,
    "company_size": COMPANY_SIZES,
}

MONTH_LABELS = (
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
)


class SalaryAPI:
    """Dispatches requests to aggregate-only endpoints."""

    def __init__(self, db_path=None, min_sample_size: int = MIN_SAMPLE_SIZE):
        self.db_path = db_path
        self.min_sample_size = min_sample_size

    def _connect(self) -> sqlite3.Connection:
        return connect(self.db_path)

    def handle(
        self,
        method: str,
        path: str,
        query: dict[str, str],
        body: dict | None,
    ) -> tuple[int, dict]:
        try:
            if method == "GET" and path == "/api/health":
                return self.health()
            if method == "GET" and path == "/api/options":
                return ok({
                    "roles": list(ROLES),
                    "cities": list(CITIES),
                    "experience_levels": list(EXPERIENCE_LEVELS),
                    "company_sizes": list(COMPANY_SIZES),
                    "min_sample_size": self.min_sample_size,
                })
            if method == "POST" and path == "/api/submissions":
                return self.submit(body or {})
            if method == "GET" and path == "/api/benchmarks":
                return self.benchmarks(query)
            if method == "GET" and path == "/api/trends":
                return self.trends(query)
            if method == "GET" and path == "/api/dashboard":
                return self.dashboard(query)
            if method == "GET" and path == "/api/comparison":
                return self.comparison(query)
            return fail("not_found", "Endpoint not found", 404)
        except ValidationError as exc:
            return fail("validation_error", exc.message, 400, exc.details)
        except json.JSONDecodeError:
            return fail("invalid_json", "Request body must be valid JSON", 400)
        except sqlite3.Error:
            return fail("database_error", "A database error occurred", 500)

    def health(self) -> tuple[int, dict]:
        with closing(self._connect()) as conn:
            conn.execute("SELECT 1").fetchone()
            total = conn.execute("SELECT COUNT(*) FROM salary_submissions").fetchone()[0]
        return ok({
            "status": "ok",
            "database": "ok",
            "min_sample_size": self.min_sample_size,
            "total_records": total,
            "note": "Aggregate-only API; individual salary records are never returned.",
            "checked_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        })

    def _where(self, query: dict[str, str]) -> tuple[str, list[Any], str]:
        currency = validate_currency(query.get("currency"))
        clauses = ["currency = ?"]  # Strict currency separation on every query.
        params: list[Any] = [currency]
        for name, choices in FILTER_CHOICES.items():
            value = validate_filter(query.get(name), choices)
            if value is not None:
                clauses.append(f"{name} = ?")
                params.append(value)
        return " WHERE " + " AND ".join(clauses), params, currency

    def submit(self, body: dict) -> tuple[int, dict]:
        if not isinstance(body, dict):
            return fail("validation_error", "Request body must be a JSON object", 400)
        record = validate_submission(body)
        columns = ",".join(record.keys())
        placeholders = ",".join("?" for _ in record)
        with closing(self._connect()) as conn:
            cursor = conn.execute(
                f"INSERT OR IGNORE INTO salary_submissions ({columns}) VALUES ({placeholders})",
                tuple(record.values()),
            )
            conn.commit()
        if cursor.rowcount == 0:
            return fail(
                "duplicate_submission",
                "An identical anonymous submission already exists and was not recorded again",
                409,
            )
        return ok({
            "message": "Thank you for sharing anonymously.",
            "total_compensation": record["total_compensation"],
            "experience_level": record["experience_level"],
            "currency": record["currency"],
            "data_source": record["data_source"],
        }, status=201)

    def benchmarks(self, query: dict[str, str]) -> tuple[int, dict]:
        where, params, currency = self._where(query)
        with closing(self._connect()) as conn:
            rows = [dict(row) for row in conn.execute(
                f"SELECT total_compensation, data_source FROM salary_submissions{where}", params
            )]
        salary_param = query.get("salary")
        salary = None
        if salary_param:
            try:
                salary = float(salary_param)
                if salary <= 0 or salary > 100_000_000:
                    raise ValueError()
            except ValueError:
                raise ValidationError("Salary must be a positive number for percentile lookup")
        stats = summarize(rows, min_sample_size=self.min_sample_size, salary=salary)
        suppressed = stats["count"] < self.min_sample_size
        return ok({
            "currency": currency,
            "filters": {k: v for k, v in query.items() if k in FILTER_CHOICES},
            "stats": stats,
            "suppressed": suppressed,
            "min_sample_size": self.min_sample_size,
            "message": (
                f"Fewer than {self.min_sample_size} matching records; results suppressed "
                "to protect anonymity. Try broader filters."
                if suppressed else None
            ),
        })

    def _series(
        self,
        rows: list[dict],
        period: str,
    ) -> tuple[list[dict], int]:
        buckets: dict[str, dict] = {}
        for row in rows:
            day = str(row["submission_date"])
            if period == "quarter":
                quarter = (int(day[5:7]) + 2) // 3
                sort_key = f"{day[:4]}-Q{quarter}"
                label = sort_key
            else:
                month = int(day[5:7])
                sort_key = day[:7]
                label = f"{MONTH_LABELS[month - 1]} {day[:4]}"
            bucket = buckets.setdefault(
                sort_key, {"label": label, "values": [], "synthetic": 0}
            )
            bucket["values"].append(float(row["total_compensation"]))
            if row["data_source"] == "synthetic":
                bucket["synthetic"] += 1

        points: list[dict] = []
        suppressed = 0
        for sort_key in sorted(buckets):
            bucket = buckets[sort_key]
            values = sorted(bucket["values"])
            if len(values) < self.min_sample_size:
                suppressed += 1
                continue
            points.append({
                "period": bucket["label"],
                "median": percentile(values, 50),
                "count": len(values),
                "synthetic_count": bucket["synthetic"],
                "user_submitted_count": len(values) - bucket["synthetic"],
            })
        return points, suppressed

    def trends(self, query: dict[str, str]) -> tuple[int, dict]:
        period = (query.get("period") or "month").strip().lower()
        if period not in ("month", "quarter"):
            raise ValidationError("Period must be 'month' or 'quarter'")
        where, params, currency = self._where(query)
        with closing(self._connect()) as conn:
            rows = [dict(row) for row in conn.execute(
                f"SELECT total_compensation, submission_date, data_source "
                f"FROM salary_submissions{where}", params
            )]
        points, suppressed = self._series(rows, period)
        return ok({
            "currency": currency,
            "period": period,
            "points": points,
            "suppressed_buckets": suppressed,
            "insufficient_data": len(points) < 2,
            "min_sample_size": self.min_sample_size,
            "message": (
                "Insufficient trend data for these filters. "
                f"Each period needs at least {self.min_sample_size} records."
                if len(points) < 2 else None
            ),
        })

    def dashboard(self, query: dict[str, str]) -> tuple[int, dict]:
        where, params, currency = self._where(query)
        salary_param = query.get("salary")
        salary = None
        if salary_param:
            try:
                salary = float(salary_param)
                if salary <= 0 or salary > 100_000_000:
                    raise ValueError()
            except ValueError:
                raise ValidationError("Salary must be a positive number for percentile lookup")

        with closing(self._connect()) as conn:
            rows = [dict(row) for row in conn.execute(
                f"SELECT total_compensation, submission_date, data_source, role "
                f"FROM salary_submissions{where}", params
            )]
        stats = summarize(rows, min_sample_size=self.min_sample_size, salary=salary)
        trend, _ = self._series(rows, "month")
        trend = trend[-8:]

        # Median by role using the same currency and remaining filters.
        role_groups: dict[str, list[float]] = {}
        for row in rows:
            role_groups.setdefault(row["role"], []).append(float(row["total_compensation"]))
        by_role = [
            {"period": role, "median": percentile(sorted(values), 50), "count": len(values)}
            for role, values in sorted(role_groups.items())
            if len(values) >= self.min_sample_size
        ]
        by_role.sort(key=lambda item: item["median"], reverse=True)
        return ok({
            "currency": currency,
            "filters": {k: v for k, v in query.items() if k in FILTER_CHOICES},
            "stats": stats,
            "trend": trend,
            "by_role": by_role,
            "insufficient_data": stats["count"] < self.min_sample_size,
            "min_sample_size": self.min_sample_size,
        })

    def comparison(self, query: dict[str, str]) -> tuple[int, dict]:
        metric = (query.get("metric") or "role").strip().lower()
        column = {"role": "role", "city": "city", "experience": "experience_level"}.get(metric)
        if column is None:
            raise ValidationError("Metric must be 'role', 'city' or 'experience'")
        choices = {
            "role": ROLES,
            "city": CITIES,
            "experience": EXPERIENCE_LEVELS,
        }[metric]
        value_a = validate_filter(query.get("a"), choices)
        value_b = validate_filter(query.get("b"), choices)
        if value_a is None or value_b is None:
            raise ValidationError("Select both comparison groups")
        if value_a == value_b:
            raise ValidationError("Choose two different groups to compare")
        currency = validate_currency(query.get("currency"))

        where, params, _ = self._where({"currency": currency})

        def group_stats(value: str) -> dict:
            with closing(self._connect()) as conn:
                rows = [dict(row) for row in conn.execute(
                    f"SELECT total_compensation, data_source FROM salary_submissions{where} AND {column} = ?",
                    [*params, value],
                )]
            summary = summarize(rows, min_sample_size=self.min_sample_size)
            return {
                "label": value,
                "median": summary["median"],
                "p25": summary["p25"],
                "p75": summary["p75"],
                "count": summary["count"],
            }

        group_a = group_stats(value_a)
        group_b = group_stats(value_b)
        suppressed = (
            group_a["count"] < self.min_sample_size
            or group_b["count"] < self.min_sample_size
        )
        difference = round(group_b["median"] - group_a["median"], 2)
        percent = (
            round((difference / group_a["median"]) * 100, 1)
            if group_a["median"] > 0 and not suppressed else 0.0
        )
        return ok({
            "currency": currency,
            "metric": metric,
            "group_a": group_a,
            "group_b": group_b,
            "median_difference": 0.0 if suppressed else difference,
            "median_difference_percent": percent,
            "suppressed": suppressed,
            "min_sample_size": self.min_sample_size,
            "message": (
                f"Each group needs at least {self.min_sample_size} records in {currency}. "
                "Try broader groups or another currency."
                if suppressed else None
            ),
        })
