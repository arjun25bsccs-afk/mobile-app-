"""Repeatable seed script for SYNTHETIC demonstration salary records.

All rows produced here are labelled data_source='synthetic' and are invented
for demonstration only. They are not verified real compensation data.
"""
from __future__ import annotations

import hashlib
import random
import sys
from datetime import date
from pathlib import Path

if __package__ is None or __package__ == "":
    sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent))

from backend.api.validation import (
    CITIES,
    COMPANY_SIZES,
    EMPLOYMENT_TYPES,
    EXPERIENCE_LEVELS,
    ROLES,
)
from backend.database.db import init_db

SEED = 20261226
MONTHS = [(2026, month) for month in range(3, 11)]  # Mar 2026 - Oct 2026

ROLE_FACTOR = {
    "Software Engineer": 1.0,
    "Senior Software Engineer": 1.28,
    "Engineering Manager": 1.56,
    "Product Manager": 1.34,
    "Data Analyst": 0.84,
    "Data Scientist": 1.36,
    "UX Designer": 0.96,
    "QA Engineer": 0.80,
    "DevOps Engineer": 1.18,
    "Business Analyst": 0.90,
    "HR Business Partner": 0.76,
    "Finance Analyst": 0.82,
}
CITY_FACTOR = {
    "Bengaluru": 1.18,
    "Hyderabad": 1.04,
    "Mumbai": 1.12,
    "Delhi NCR": 1.06,
    "Pune": 0.96,
    "Chennai": 0.94,
    "Kolkata": 0.84,
    "Ahmedabad": 0.82,
}
LEVEL_FACTOR = {
    "0-2 years": 0.62,
    "3-5 years": 1.0,
    "6-9 years": 1.48,
    "10+ years": 2.04,
}
SIZE_FACTOR = {
    "Startup (1-50)": 0.88,
    "Small (51-200)": 0.95,
    "Mid-size (201-1000)": 1.02,
    "Large (1001-5000)": 1.12,
    "Enterprise (5000+)": 1.2,
}
LEVEL_YEARS = {
    "0-2 years": (0.5, 2.0),
    "3-5 years": (3.0, 5.0),
    "6-9 years": (6.0, 9.0),
    "10+ years": (10.0, 18.0),
}


def _hash(row: dict) -> str:
    canonical = "|".join(
        str(row[key])
        for key in (
            "role", "city", "experience_years", "company_size",
            "annual_base", "bonus", "equity", "currency",
            "employment_type", "submission_date", "data_source",
        )
    )
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def _make_row(
    rng: random.Random,
    role: str,
    city: str,
    level: str,
    company_size: str,
    currency: str,
    submission_date: str,
    scale: float,
) -> dict:
    lo, hi = LEVEL_YEARS[level]
    years = round(rng.uniform(lo, hi), 1)
    base = (
        880000
        * ROLE_FACTOR[role]
        * CITY_FACTOR[city]
        * LEVEL_FACTOR[level]
        * SIZE_FACTOR[company_size]
        * scale
        * rng.uniform(0.84, 1.18)
    )
    annual_base = round(base, -3)
    bonus = round(annual_base * rng.uniform(0.04, 0.18), -3)
    equity_share = rng.uniform(0.02, 0.10)
    if company_size in ("Startup (1-50)", "Enterprise (5000+)"):
        equity_share = rng.uniform(0.05, 0.24)
    equity = round(annual_base * equity_share, -3)
    employment_type = "Contract" if rng.random() < 0.08 else "Full-time"

    row = {
        "role": role,
        "city": city,
        "experience_years": years,
        "experience_level": level,
        "company_size": company_size,
        "annual_base": annual_base,
        "bonus": bonus,
        "equity": equity,
        "total_compensation": round(annual_base + bonus + equity, 2),
        "currency": currency,
        "employment_type": employment_type,
        "submission_date": submission_date,
        "data_source": "synthetic",
    }
    row["dedupe_hash"] = _hash(row)
    return row


def generate_records() -> list[dict]:
    """Generate deterministic synthetic records with multi-month dates."""
    rng = random.Random(SEED)
    records: list[dict] = []

    for role in ROLES:
        for city in CITIES:
            for level in EXPERIENCE_LEVELS:
                for company_size in COMPANY_SIZES:
                    for variant in range(2):
                        year, month = MONTHS[(ROLES.index(role) * 3 + CITIES.index(city)
                                              + EXPERIENCE_LEVELS.index(level)
                                              + COMPANY_SIZES.index(company_size)
                                              + variant * 4) % len(MONTHS)]
                        day = rng.randint(4, 25)
                        records.append(_make_row(
                            rng, role, city, level, company_size, "INR",
                            date(year, month, day).isoformat(), 1.0,
                        ))

    # A smaller USD set demonstrates strict currency separation.
    for role in ROLES[:4]:
        for city in ("Bengaluru", "Mumbai"):
            for level in EXPERIENCE_LEVELS:
                for company_size in COMPANY_SIZES[:3]:
                    year, month = MONTHS[rng.randrange(len(MONTHS))]
                    day = rng.randint(4, 25)
                    records.append(_make_row(
                        rng, role, city, level, company_size, "USD",
                        date(year, month, day).isoformat(), 1 / 85,
                    ))
    return records


INSERT_SQL = """
INSERT OR IGNORE INTO salary_submissions (
    role, city, experience_years, experience_level, company_size,
    annual_base, bonus, equity, total_compensation, currency,
    employment_type, submission_date, data_source, dedupe_hash
) VALUES (
    :role, :city, :experience_years, :experience_level, :company_size,
    :annual_base, :bonus, :equity, :total_compensation, :currency,
    :employment_type, :submission_date, :data_source, :dedupe_hash
)
"""


def seed(db_path=None) -> tuple[int, int]:
    """Insert synthetic records idempotently; returns (inserted, total)."""
    conn = init_db(db_path)
    try:
        records = generate_records()
        cursor = conn.executemany(INSERT_SQL, records)
        conn.commit()
        total = conn.execute("SELECT COUNT(*) FROM salary_submissions").fetchone()[0]
        print(f"[SYNTHETIC DATA] Processed {len(records)} synthetic records; "
              f"inserted {cursor.rowcount} new; total {total} in database.")
        return cursor.rowcount, total
    finally:
        conn.close()


if __name__ == "__main__":
    seed()
