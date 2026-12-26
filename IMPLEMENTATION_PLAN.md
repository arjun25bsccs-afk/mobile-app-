# Implementation Plan — Career Specific Applications

## Goal
A salary benchmarking app where professionals anonymously share compensation by role, city,
experience and company size, then compare their pay against market ranges and use negotiation
guidance for appraisals and job offers. No personal identifiers are collected.

## Screens & navigation
| Route | Screen | Purpose |
|---|---|---|
| `/` | Landing | Hero, benefits of anonymous sharing, feature highlights, CTA |
| `/dashboard` | Dashboard | Average, median, sample count, percentile, trends, quick actions |
| `/benchmark` | Salary Benchmark | Filtered min/median/max, p25/p75, sample counts |
| `/share` | Share Salary | Anonymous submission form with validation |
| `/trends` | Salary Trends | Interactive monthly/quarterly median charts |
| `/compare` | Salary Comparison | Compare two roles / cities / experience groups |
| `/negotiation` | Negotiation Tips | Advice, checklists, phrases, session planner |
| any other | Not Found | Recovery navigation |

Navigation: responsive sidebar/rail on tablet & desktop, bottom bar on mobile, active states.

## Data model & persistence
- SQLite database (`backend/database/salary_benchmark.db`), configured by `DB_PATH`.
- Table `salary_submissions`: role, city, experience_years, experience_level, company_size,
  annual_base, bonus, equity, total_compensation, currency, employment_type, submission_date,
  data_source (`synthetic` | `user_submitted`), dedupe_hash, created_at. No PII columns.
- Repeatable deterministic seed script generates clearly labeled synthetic records.
- Flutter is online-first against the backend API, with an explicitly labeled offline synthetic
  fallback when the backend is unreachable; negotiation planner values stay in memory only.

## Theme & lib/ structure
Material 3, navy (`#0B1F3A`), teal (`#0F9D8A`), white/soft slate surfaces; light and dark themes.

```
Source-Code/lib/
  main.dart
  styles/      colors.dart, typography.dart, theme.dart, spacing.dart, components.dart
  models/      salary_models.dart
  services/    api_service.dart, demo_data.dart
  utils/       formatters.dart, validators.dart
  components/  app_shell.dart, widgets.dart, charts.dart
  pages/       landing_page.dart, dashboard_page.dart, benchmark_page.dart,
               share_salary_page.dart, trends_page.dart, comparison_page.dart,
               negotiation_page.dart, not_found_page.dart
backend/
  server.py
  config.py
  api/         handlers.py, validation.py, stats.py, security.py
  database/    db.py, schema.sql
  scripts/     seed.py
  tests/       test_api.py
assets/screenshots/  NN-short-name.png
```

## Milestones & screenshots
| Milestone | Delivers | Screenshot | Verification |
|---|---|---|---|
| M1 | Setup, template files, folder skeleton | — | `flutter analyze`, `flutter test`, Chrome boot |
| M2 | Design system, landing page, navigation shell, not-found | `01-landing.png` | analyze, test, Chrome |
| M3 | Backend server, SQLite schema, seed, submission & benchmark APIs | `02-api-dashboard.png` | `python -m unittest discover backend/tests`, curl |
| M4 | Dashboard + Share Salary + validation + integration | `03-share-salary.png` | analyze, test, Chrome |
| M5 | Benchmark search + trends + comparison + backend charts | `04-benchmark-trends.png` | analyze, test, Chrome |
| M6 | Negotiation tips + planner + responsive/a11y polish, docs | `05-negotiation.png`, `06-dashboard.png` | analyze, test, backend tests, Chrome |

## Risks / open questions
- `JAVA_HOME` is not set globally; a JDK 17 exists at `C:\android-toolchain\jdk\jdk-17.0.21.1+2`. Set `JAVA_HOME` and prepend its `bin` to `PATH` before `flutter build apk --release`.
- `python` is not on PATH (Store alias); use `C:\Users\arjun\AppData\Local\Python\bin\python.exe` or add to PATH locally.
- Individual salary records are never returned by aggregation endpoints; minimum sample size is 5.
