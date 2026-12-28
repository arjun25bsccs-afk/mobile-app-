# Career Specific Applications — PayLens

An anonymous salary benchmarking app for professionals. Explore compensation ranges by role,
city, experience and company size, track market trends, compare groups, and prepare for job
offers or appraisals.

**Fully local — no backend required.** Enter your pay on the Share screen and get an instant
benchmark result on your device. Every figure is computed synchronously from deterministic,
clearly labelled `synthetic` demonstration records plus your own anonymous on-device inputs.
No names, emails, phone numbers or employer identities are collected or stored. A minimum of
5 matching records is required before any aggregate is shown, and currencies are never mixed
(`INR`, `USD`, `EUR`, `GBP` stay strictly separated). The Android release requests no
`INTERNET` permission.

## Project layout

| Path | Contents |
|---|---|
| `Source-Code/` | Flutter app (Material 3, navy / teal / white, light + dark themes) |
| `Source-Code/lib/services/local_salary_engine.dart` | Deterministic synthetic catalogue + instant aggregate calculations |
| `Source-Code/lib/services/submission_store.dart` | On-device anonymous submission persistence |
| `assets/screenshots/` | Numbered screenshots captured from the running app |
| `IMPLEMENTATION_PLAN.md` | Feature plan, routes, milestones and verification |
| `setup/` | Required template tooling and commit progression skill |
| `Common-Template/` | Untouched upstream template reference (gitlink) |

## Quick start

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=8080
```

Open `http://localhost:8080/`. No server, `.env`, port forwarding or LAN configuration is
needed.

### Release APK

Set `JAVA_HOME` to a JDK 17 installation first (this environment has
`C:\android-toolchain\jdk\jdk-17.0.21.1+2`):

```powershell
$env:JAVA_HOME = 'C:\android-toolchain\jdk\jdk-17.0.21.1+2'
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
flutter build apk --release
```

Output: `Source-Code/build/app/outputs/flutter-apk/app-release.apk`.
Install on a connected Android device with `flutter install`.

## Local computation (aggregate-only)

| Engine method | What it returns immediately |
|---|---|
| `submitSalary(submission)` | Receipt with percentile, median, p25/p75, gap and count; stores input locally |
| `dashboard(filters, salary:)` | Stats, last 8 monthly medians and medians by role |
| `benchmarks(filters, salary:)` | Min, p25, median, mean, p75, max, sample counts and percentile |
| `trends(filters, period:)` | Monthly or quarterly medians; each bucket needs 5+ records |
| `comparison(metric:, valueA:, valueB:, currency:)` | Two group summaries and median difference in one currency |

Filters: `role`, `city`, `experienceLevel`, `companySize`, `currency`. Currencies are checked
on every query so figures from different currencies are never combined. Sample counts below 5
suppress all aggregate figures. Only aggregate values are rendered; individual records are
never shown in the UI.

## Screens

- `/` — Landing page with privacy guarantees and quick entry
- `/dashboard` — Instant pay snapshot, live percentile lookup, trends and role breakdown
- `/benchmark` — Filtered market range (p25/median/p75) and percentile check
- `/share` — Anonymous input form with instant local benchmark and negotiation anchor
- `/trends` — Interactive monthly/quarterly median chart and period table
- `/compare` — Side-by-side roles, cities or experience bands
- `/negotiation` — On-device offer/appraisal planner, suggested ask and checklists
- `/profile` — Local profile preferences saved on-device
- Any unknown route — Recovery not-found page
