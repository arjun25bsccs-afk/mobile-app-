"""Server-side validation and deduplication for anonymous salary submissions."""
from __future__ import annotations

import hashlib
import re
from datetime import date, timedelta

ROLES = (
    "Software Engineer",
    "Senior Software Engineer",
    "Engineering Manager",
    "Product Manager",
    "Data Analyst",
    "Data Scientist",
    "UX Designer",
    "QA Engineer",
    "DevOps Engineer",
    "Business Analyst",
    "HR Business Partner",
    "Finance Analyst",
)
CITIES = (
    "Bengaluru",
    "Hyderabad",
    "Mumbai",
    "Delhi NCR",
    "Pune",
    "Chennai",
    "Kolkata",
    "Ahmedabad",
)
EXPERIENCE_LEVELS = ("0-2 years", "3-5 years", "6-9 years", "10+ years")
COMPANY_SIZES = (
    "Startup (1-50)",
    "Small (51-200)",
    "Mid-size (201-1000)",
    "Large (1001-5000)",
    "Enterprise (5000+)",
)
CURRENCIES = ("INR", "USD", "EUR", "GBP")
EMPLOYMENT_TYPES = ("Full-time", "Contract", "Part-time", "Internship")

CURRENCY_CEILING = {
    "INR": 50_000_000,
    "USD": 2_000_000,
    "EUR": 2_000_000,
    "GBP": 2_000_000,
}
DATE_PATTERN = re.compile(r"^\d{4}-\d{2}-\d{2}$")


class ValidationError(ValueError):
    def __init__(self, message: str, details: dict | None = None):
        super().__init__(message)
        self.message = message
        self.details = details or {}


def level_for_years(years: float) -> str:
    if years <= 2:
        return EXPERIENCE_LEVELS[0]
    if years <= 5:
        return EXPERIENCE_LEVELS[1]
    if years <= 9:
        return EXPERIENCE_LEVELS[2]
    return EXPERIENCE_LEVELS[3]


def _choice(payload: dict, key: str, choices: tuple[str, ...], label: str) -> str:
    value = payload.get(key)
    if not isinstance(value, str) or value.strip() not in choices:
        raise ValidationError(f"Select a valid {label}", {key: f"must be one of {list(choices)}"})
    return value.strip()


def _number(payload: dict, key: str, label: str, *, minimum: float, maximum: float) -> float:
    raw = payload.get(key)
    if isinstance(raw, bool) or raw is None:
        raise ValidationError(f"{label} is required", {key: "required"})
    try:
        value = float(raw)
    except (TypeError, ValueError):
        raise ValidationError(f"Enter a valid number for {label}", {key: "invalid number"})
    if value != value or value in (float("inf"), float("-inf")):
        raise ValidationError(f"Enter a valid number for {label}", {key: "invalid number"})
    if value < minimum or value > maximum:
        raise ValidationError(
            f"{label} must be between {minimum:g} and {maximum:g}",
            {key: f"must be between {minimum:g} and {maximum:g}"},
        )
    return round(value, 2)


def validate_submission(payload: dict) -> dict:
    """Validate an anonymous submission and compute derived fields.

    Explicitly rejects personal identifier keys so callers cannot accidentally
    store names, emails or employer identities.
    """
    forbidden = {"name", "full_name", "email", "phone", "company", "employer", "user_id"}
    present = forbidden.intersection(payload)
    if present:
        raise ValidationError(
            "Personal or employer identifiers are not accepted",
            {"forbidden_fields": sorted(present)},
        )

    role = _choice(payload, "role", ROLES, "job role")
    city = _choice(payload, "city", CITIES, "city")
    company_size = _choice(payload, "company_size", COMPANY_SIZES, "company size")
    currency = _choice(payload, "currency", CURRENCIES, "currency")
    employment_type = _choice(payload, "employment_type", EMPLOYMENT_TYPES, "employment type")
    ceiling = CURRENCY_CEILING[currency]

    years = _number(payload, "experience_years", "experience", minimum=0, maximum=50)
    annual_base = _number(payload, "annual_base", "annual base salary", minimum=1, maximum=ceiling)
    bonus = _number(payload, "bonus", "bonus", minimum=0, maximum=ceiling)
    equity = _number(payload, "equity", "equity compensation", minimum=0, maximum=ceiling)
    total = round(annual_base + bonus + equity, 2)
    if total > ceiling:
        raise ValidationError("Total compensation exceeds the allowed limit",
                              {"total_compensation": f"must be <= {ceiling}"})

    # Server-controlled date for user submissions; seed script passes its own dates.
    submission_date = date.today().isoformat()
    if "submission_date" in payload:
        candidate = str(payload["submission_date"])
        if not DATE_PATTERN.match(candidate):
            raise ValidationError("Invalid submission date", {"submission_date": "YYYY-MM-DD"})
        try:
            parsed = date.fromisoformat(candidate)
        except ValueError:
            raise ValidationError("Invalid submission date", {"submission_date": "YYYY-MM-DD"})
        if parsed < date.today() - timedelta(days=366) or parsed > date.today():
            raise ValidationError("Submission date out of allowed range",
                                  {"submission_date": "must be within the last year"})

    canonical = "|".join(
        str(part)
        for part in (
            role, city, years, company_size, annual_base, bonus, equity,
            currency, employment_type, submission_date,
        )
    )
    dedupe_hash = hashlib.sha256(canonical.encode("utf-8")).hexdigest()

    return {
        "role": role,
        "city": city,
        "experience_years": years,
        "experience_level": level_for_years(years),
        "company_size": company_size,
        "annual_base": annual_base,
        "bonus": bonus,
        "equity": equity,
        "total_compensation": total,
        "currency": currency,
        "employment_type": employment_type,
        "submission_date": submission_date,
        "data_source": "user_submitted",
        "dedupe_hash": dedupe_hash,
    }


def validate_filter(value: str | None, choices: tuple[str, ...]) -> str | None:
    if value is None or value.strip() == "" or value.strip().lower() == "all":
        return None
    cleaned = value.strip()
    if cleaned not in choices:
        raise ValidationError(f"Invalid filter value: {cleaned}")
    return cleaned


def validate_currency(value: str | None) -> str:
    if value is None or value.strip() == "":
        return "INR"
    cleaned = value.strip().upper()
    if cleaned not in CURRENCIES:
        raise ValidationError("Unsupported currency")
    return cleaned
