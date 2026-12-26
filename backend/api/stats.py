"""Aggregate statistics and percentile calculations (never returns raw records)."""
from __future__ import annotations

import math


def percentile(sorted_values: list[float], q: float) -> float:
    """Linear-interpolation percentile for q in [0, 100]."""
    if not sorted_values:
        return 0.0
    if len(sorted_values) == 1:
        return round(sorted_values[0], 2)
    position = (q / 100.0) * (len(sorted_values) - 1)
    lower = math.floor(position)
    upper = math.ceil(position)
    if lower == upper:
        return round(sorted_values[lower], 2)
    weight = position - lower
    value = sorted_values[lower] * (1 - weight) + sorted_values[upper] * weight
    return round(value, 2)


def percentile_rank(sorted_values: list[float], salary: float) -> float:
    """Share of records at or below the given salary (0-100)."""
    if not sorted_values:
        return 0.0
    below = sum(1 for value in sorted_values if value <= salary)
    return round((below / len(sorted_values)) * 100, 1)


def summarize(rows: list[dict], *, min_sample_size: int = 5, salary: float | None = None) -> dict:
    """Return aggregate compensation figures and anonymity-safe sample counts."""
    values = sorted(float(row["total_compensation"]) for row in rows)
    count = len(values)
    if count < min_sample_size:
        result = {
            "min": 0.0,
            "max": 0.0,
            "mean": 0.0,
            "median": 0.0,
            "p25": 0.0,
            "p75": 0.0,
            "count": count,
            "synthetic_count": sum(1 for row in rows if row["data_source"] == "synthetic"),
            "user_submitted_count": sum(
                1 for row in rows if row["data_source"] == "user_submitted"
            ),
            "percentile": None,
        }
        return result
    result = {
        "min": round(values[0], 2),
        "max": round(values[-1], 2),
        "mean": round(sum(values) / count, 2),
        "median": percentile(values, 50),
        "p25": percentile(values, 25),
        "p75": percentile(values, 75),
        "count": count,
        "synthetic_count": sum(1 for row in rows if row["data_source"] == "synthetic"),
        "user_submitted_count": sum(1 for row in rows if row["data_source"] == "user_submitted"),
        "percentile": percentile_rank(values, salary) if salary is not None else None,
    }
    return result
