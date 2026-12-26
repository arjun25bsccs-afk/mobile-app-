"""Unit and API tests for the anonymous salary backend (stdlib unittest)."""
from __future__ import annotations

import sys
import tempfile
import unittest
from contextlib import closing
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from backend.api.handlers import SalaryAPI
from backend.api.stats import percentile, summarize
from backend.api.validation import ValidationError, validate_submission
from backend.database.db import connect
from backend.scripts.seed import seed

VALID_SUBMISSION = {
    "role": "Software Engineer",
    "city": "Bengaluru",
    "experience_years": 5,
    "company_size": "Mid-size (201-1000)",
    "annual_base": 2100000,
    "bonus": 200000,
    "equity": 150000,
    "currency": "INR",
    "employment_type": "Full-time",
}


class StatsTests(unittest.TestCase):
    def test_percentile_interpolation(self):
        values = [100.0, 200.0, 300.0, 400.0, 500.0]
        self.assertEqual(percentile(values, 50), 300.0)
        self.assertEqual(percentile(values, 25), 200.0)
        self.assertEqual(percentile(values, 75), 400.0)
        self.assertEqual(percentile([10.0, 20.0, 30.0, 40.0], 25), 17.5)

    def test_suppression_below_five_records(self):
        rows = [{"total_compensation": 100.0 + i, "data_source": "synthetic"} for i in range(4)]
        result = summarize(rows, min_sample_size=5)
        self.assertEqual(result["count"], 4)
        self.assertEqual(result["median"], 0.0)
        self.assertEqual(result["synthetic_count"], 4)

    def test_percentile_rank(self):
        rows = [{"total_compensation": float(i * 100), "data_source": "user_submitted"}
                for i in range(1, 11)]
        result = summarize(rows, min_sample_size=5, salary=550)
        self.assertEqual(result["percentile"], 50.0)
        self.assertEqual(result["user_submitted_count"], 10)


class ValidationTests(unittest.TestCase):
    def test_rejects_personal_identifiers(self):
        with self.assertRaises(ValidationError) as ctx:
            validate_submission({**VALID_SUBMISSION, "email": "someone@example.com"})
        self.assertIn("identifiers", ctx.exception.message)

    def test_rejects_invalid_salary_and_choice(self):
        with self.assertRaises(ValidationError):
            validate_submission({**VALID_SUBMISSION, "annual_base": -100})
        with self.assertRaises(ValidationError):
            validate_submission({**VALID_SUBMISSION, "city": "Atlantis"})

    def test_computes_total_and_level(self):
        record = validate_submission(VALID_SUBMISSION)
        self.assertEqual(record["total_compensation"], 2450000.0)
        self.assertEqual(record["experience_level"], "3-5 years")
        self.assertEqual(record["data_source"], "user_submitted")


class ApiTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.db_path = Path(cls.tmp.name) / "salary_test.db"
        cls.inserted, cls.total = seed(cls.db_path)
        cls.api = SalaryAPI(db_path=cls.db_path)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_seed_is_repeatable_and_synthetic_only(self):
        with tempfile.TemporaryDirectory() as isolated:
            db = Path(isolated) / "seed_only.db"
            first_inserted, first_total = seed(db)
            second_inserted, second_total = seed(db)
            self.assertGreater(first_inserted, 1000)
            self.assertEqual(first_inserted, first_total)
            self.assertEqual(second_inserted, 0)
            self.assertEqual(second_total, first_total)
            with closing(connect(db)) as conn:
                sources = [row[0] for row in conn.execute(
                    "SELECT DISTINCT data_source FROM salary_submissions")]
                columns = [row[1] for row in conn.execute("PRAGMA table_info(salary_submissions)")]
            self.assertEqual(sources, ["synthetic"])
            for forbidden in ("name", "email", "phone", "company", "employer"):
                self.assertNotIn(forbidden, columns)

    def test_health_and_unknown_endpoint(self):
        status, body = self.api.handle("GET", "/api/health", {}, None)
        self.assertEqual(status, 200)
        self.assertEqual(body["data"]["status"], "ok")
        status, body = self.api.handle("GET", "/api/nope", {}, None)
        self.assertEqual(status, 404)
        self.assertFalse(body["ok"])

    def test_submission_creates_total_and_blocks_duplicates(self):
        payload = {**VALID_SUBMISSION, "city": "Pune", "annual_base": 2400000}
        status, body = self.api.handle("POST", "/api/submissions", {}, payload)
        self.assertEqual(status, 201)
        self.assertEqual(body["data"]["total_compensation"], 2750000.0)
        self.assertEqual(body["data"]["data_source"], "user_submitted")
        self.assertNotIn("id", body["data"])
        status, body = self.api.handle("POST", "/api/submissions", {}, payload)
        self.assertEqual(status, 409)
        self.assertEqual(body["error"]["code"], "duplicate_submission")

    def test_benchmark_currency_separation_and_suppression(self):
        status, _ = self.api.handle("POST", "/api/submissions", {}, VALID_SUBMISSION)
        self.assertEqual(status, 201)
        status, body = self.api.handle("GET", "/api/benchmarks", {"currency": "INR"}, None)
        self.assertEqual(status, 200)
        inr = body["data"]["stats"]
        self.assertGreater(inr["count"], 100)
        self.assertGreater(inr["user_submitted_count"], 0)
        self.assertLessEqual(inr["min"], inr["median"])
        self.assertLessEqual(inr["median"], inr["p75"])
        self.assertLessEqual(inr["p75"], inr["max"])

        status, usd_body = self.api.handle("GET", "/api/benchmarks", {"currency": "USD"}, None)
        self.assertEqual(usd_body["data"]["stats"]["count"], 96)
        self.assertLess(usd_body["data"]["stats"]["median"], inr["median"] / 50)

        # Narrow combination with no matching records is suppressed.
        status, empty = self.api.handle("GET", "/api/benchmarks",
                                        {"currency": "EUR", "role": "Software Engineer"}, None)
        self.assertTrue(empty["data"]["suppressed"])
        self.assertEqual(empty["data"]["stats"]["count"], 0)

    def test_benchmark_percentile_lookup(self):
        status, body = self.api.handle("GET", "/api/benchmarks",
                                       {"currency": "INR", "salary": "1500000"}, None)
        self.assertEqual(status, 200)
        self.assertIsNotNone(body["data"]["stats"]["percentile"])
        self.assertGreaterEqual(body["data"]["stats"]["percentile"], 0)
        self.assertLessEqual(body["data"]["stats"]["percentile"], 100)
        status, bad = self.api.handle("GET", "/api/benchmarks",
                                      {"currency": "INR", "salary": "-5"}, None)
        self.assertEqual(status, 400)
        self.assertEqual(bad["error"]["code"], "validation_error")

    def test_trends_and_dashboard_aggregates(self):
        status, body = self.api.handle("GET", "/api/trends",
                                       {"currency": "INR", "period": "month"}, None)
        self.assertEqual(status, 200)
        self.assertGreaterEqual(len(body["data"]["points"]), 6)
        self.assertTrue(all(p["count"] >= 5 for p in body["data"]["points"]))

        status, quarterly = self.api.handle("GET", "/api/trends",
                                           {"currency": "INR", "period": "quarter"}, None)
        self.assertEqual(status, 200)
        self.assertGreaterEqual(len(quarterly["data"]["points"]), 2)

        status, dash = self.api.handle("GET", "/api/dashboard",
                                       {"currency": "INR", "salary": "2450000"}, None)
        self.assertEqual(status, 200)
        self.assertEqual(dash["data"]["stats"]["count"], inr_count(self.db_path))
        self.assertIsNotNone(dash["data"]["stats"]["percentile"])
        self.assertGreater(len(dash["data"]["by_role"]), 8)
        self.assertNotIn("records", dash["data"])
        self.assertNotIn("rows", dash["data"])

    def test_comparison_percent_difference_and_suppression(self):
        status, body = self.api.handle("GET", "/api/comparison", {
            "metric": "role", "a": "Software Engineer", "b": "Engineering Manager",
            "currency": "INR",
        }, None)
        self.assertEqual(status, 200)
        self.assertFalse(body["data"]["suppressed"])
        self.assertGreater(body["data"]["median_difference"], 0)
        self.assertGreater(body["data"]["median_difference_percent"], 0)

        status, same = self.api.handle("GET", "/api/comparison", {
            "metric": "city", "a": "Pune", "b": "Pune", "currency": "INR",
        }, None)
        self.assertEqual(status, 400)

        status, eur = self.api.handle("GET", "/api/comparison", {
            "metric": "role", "a": "Software Engineer", "b": "Product Manager",
            "currency": "EUR",
        }, None)
        self.assertTrue(eur["data"]["suppressed"])


def inr_count(db_path: Path) -> int:
    with closing(connect(db_path)) as conn:
        return conn.execute(
            "SELECT COUNT(*) FROM salary_submissions WHERE currency = 'INR'"
        ).fetchone()[0]


if __name__ == "__main__":
    unittest.main()
