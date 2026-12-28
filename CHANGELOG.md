# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [0d809ea] - 2026-12-28 18:44:04 IST

- **Progression**: `56399df` --> `0d809ea`
- **Old Commit Hash**: `56399df`
- **New Commit Hash**: `0d809ea`
- **Timestamp (IST)**: `2026-12-28 18:44:04 IST`
- **Commit Message**: `feat(app): remove backend and compute salary benchmarks locally`

### Progression Summary
Removed the Python/SQLite backend, HTTP client, .env.example and the Android INTERNET permission so PayLens runs fully offline.
Added LocalSalaryEngine with 11,040 labelled synthetic records and on-device anonymous submission storage; every valid input yields an instant benchmark with currency-safe minimum-5 aggregates.
Rewired all screens to synchronous local computation, added the local Profile page, updated docs and tests (analyze clean, 20/20 passing), captured 07-local-instant-output.png and built apk/paylens-4.0.0.apk.

### Keylogger Report
Checked latest keylog file 2026-12-28__18-13-24.log against commit 0d809ea; it records the_backend_was_removed, yes, open, README editing and an asset paste in VS Code and Chrome.
Those actions align with staging all 49 files (including README.md and the WhatsApp image) and confirming this local-only backend-removal commit.
Generated apk/*.apk artifacts stay gitignored; no secrets or android/local.properties were committed.

---

## [658d550] - 2026-12-26 13:04:58 IST

- **Progression**: `e441bf0` --> `21da368` --> `658d550`
- **Old Commit Hash**: `e441bf0` (changelog commit: `21da368`)
- **New Commit Hash**: `658d550`
- **Timestamp (IST)**: `2026-12-26 13:04:58 IST`
- **Commit Message**: `Update Salary Scope application and backend`

### Progression Summary
Implemented the Python standard-library aggregate salary API with SQLite schema, deterministic synthetic seeding, privacy validation, percentile lookup and 13 passing backend tests.
Completed all PayLens screens (Dashboard, Benchmark, Share Salary, Trends, Comparison, Negotiation) with responsive layouts, interactive charts, filters, and clearly labelled opt-in offline demo.
Captured development screenshots 02-api-dashboard.png through 06-dashboard.png, documented setup in PROJECT_README.md, and built release APK/AAB 1.0.0; flutter analyze is clean and all 15 Flutter tests pass.

### Keylogger Report
setup/keylogger/Windows/check.ps1 reports NOT BUILT / NOT RUNNING (klog.exe is missing); the newest real log is setup/keylogger/Windows/logs/2026-12-26__12-00-00.log (1569 bytes, last activity ~12:02 IST), recording VS Code and WhatsApp copy-paste.
No newer keystroke lines were logged during commit 658d550, so there is no direct keystroke correlation, though the log reflects the same OpenCode/VS Code session.
No secrets or android/local.properties were committed; generated .apk/.aab artifacts are gitignored.

---

## [e441bf0] - 2026-12-26 12:20:59 IST

- **Progression**: `8987d3c` --> `8d3151d` --> `e441bf0`
- **Old Commit Hash**: `8987d3c` (changelog commit: `8d3151d`)
- **New Commit Hash**: `e441bf0`
- **Timestamp (IST)**: `2026-12-26 12:20:59 IST`
- **Commit Message**: `feat(app): initialize Flutter project, design system and landing page`

### Progression Summary
Promoted the Common-Template scaffolding into the root workspace and initialized the Career Specific Applications (PayLens) Flutter project with added http dependency and tests.
Built the navy, teal and white Material 3 design system, responsive navigation shell, named routes, not-found page and landing page explaining anonymous salary sharing.
Added the backend API service client, data models, formatters, validators, labeled synthetic demo fallback, .env.example and implementation plan.
Captured the landing screen into assets/screenshots/01-landing.png; flutter analyze reported no issues and all 5 Flutter tests passed.

### Keylogger Report
The latest keylog file setup/keylogger/Windows/logs/2026-12-26__12-00-00.log (1569 bytes, last modified 12:03:32) records OpenCode/VS Code and WhatsApp copy-paste activity around 12:01-12:02, before this Flutter scaffold was written.
klog_main.exe is running (PID 10340), but no newer log lines were captured for the commits made at 12:20 IST, so no direct keystroke correlation exists for commit e441bf0.
The staged changes are the Flutter project scaffold, design system, landing page, tests and assets/screenshots/01-landing.png, which are consistent with the OpenCode session shown in the log.
No secrets or android/local.properties were staged.

---

## [8987d3c] - 2026-12-26 10:48:20 IST

- **Progression**: `None (Initial Commit)` --> `8987d3c`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `8987d3c`
- **Timestamp (IST)**: `2026-12-26 10:48:20 IST`
- **Commit Message**: `first commit`

### Progression Summary
Initialized the workspace repository on `master` with the initial root commit `8987d3c`.
Added the `Common-Template` project directory as subproject commit `0bc95d4`.
Captured the baseline project template, agent wiring, and keylogger setup in the repository.

### Keylogger Report
`Common-Template/setup/keylogger/Windows/logs/2026-12-26__10-41-15.log` (206 bytes) records the VS Code session leading to this commit.
It captures configuring the remote (`git remote add origin ...`), verifying remotes (`git remote -v`), and staging (`git add .`).
It also records invoking `commit-progression-changelog-builder` to run the two-commit progression workflow.

---
