-- Anonymous salary submissions schema.
-- No names, email addresses, phone numbers, employer names or other personal identifiers.
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS salary_submissions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    role TEXT NOT NULL CHECK(length(role) BETWEEN 2 AND 80),
    city TEXT NOT NULL CHECK(length(city) BETWEEN 2 AND 60),
    experience_years REAL NOT NULL CHECK(experience_years >= 0 AND experience_years <= 50),
    experience_level TEXT NOT NULL CHECK(
        experience_level IN ('0-2 years', '3-5 years', '6-9 years', '10+ years')
    ),
    company_size TEXT NOT NULL CHECK(length(company_size) BETWEEN 2 AND 40),
    annual_base REAL NOT NULL CHECK(annual_base > 0),
    bonus REAL NOT NULL CHECK(bonus >= 0),
    equity REAL NOT NULL CHECK(equity >= 0),
    total_compensation REAL NOT NULL CHECK(total_compensation > 0),
    currency TEXT NOT NULL CHECK(currency IN ('INR', 'USD', 'EUR', 'GBP')),
    employment_type TEXT NOT NULL CHECK(length(employment_type) BETWEEN 2 AND 30),
    submission_date TEXT NOT NULL CHECK(
        submission_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
    ),
    data_source TEXT NOT NULL CHECK(data_source IN ('synthetic', 'user_submitted')),
    dedupe_hash TEXT NOT NULL UNIQUE,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_salary_filters
    ON salary_submissions(currency, role, city, experience_level, company_size);
CREATE INDEX IF NOT EXISTS idx_salary_date
    ON salary_submissions(currency, submission_date);
CREATE INDEX IF NOT EXISTS idx_salary_source
    ON salary_submissions(data_source);
