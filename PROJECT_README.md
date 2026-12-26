# Career Specific Applications — PayLens

An anonymous salary benchmarking app for professionals. Explore compensation ranges by role,
city, experience and company size, track market trends, compare groups, and prepare for job
offers or appraisals.

**Privacy first:** no names, emails, phone numbers or employer identities are collected or stored.
All individual submissions are aggregated; a minimum of 5 matching records is required before
any figure is shown. Demonstration records are deterministic and clearly labelled `synthetic`.
Currencies are never mixed (`INR`, `USD`, `EUR`, `GBP` are queried and displayed separately).

## Project layout

| Path | Contents |
|---|---|
| `Source-Code/` | Flutter app (Material 3, navy / teal / white, light + dark themes) |
| `backend/` | Zero-dependency Python `http.server` + SQLite API |
| `assets/screenshots/` | Numbered screenshots captured from the running app |
| `IMPLEMENTATION_PLAN.md` | Feature plan, routes, milestones and verification |
| `setup/` | Required template tooling and commit progression skill |
| `Common-Template/` | Untouched upstream template reference (gitlink) |

## Quick start

### 1. Backend (Python 3.10+, standard library only)

```powershell
& "C:\Users\arjun\AppData\Local\Python\bin\python.exe" -m backend.server
```

The server listens on `http://127.0.0.1:8081` by default and seeds 3,936 synthetic
demonstration records on first boot if the database is empty. Copy `.env.example` to `.env`
to customize `HOST`, `PORT`, `DB_PATH`, `CORS_ORIGINS`, `RATE_LIMIT_PER_MINUTE`,
`MIN_SAMPLE_SIZE`, `SEED_SYNTHETIC` and `API_BASE_URL`.

Run backend tests:

```powershell
& "C:\Users\arjun\AppData\Local\Python\bin\python.exe" -m unittest discover -s backend/tests -v
```

### 2. Flutter app

```powershell
cd Source-Code
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=8080
```

To point the app at a different backend host:

```powershell
flutter build web --dart-define=API_BASE_URL=http://your-host:8081
```

### 3. Release APK

Set `JAVA_HOME` to a JDK 17 installation first (this environment has
`C:\android-toolchain\jdk\jdk-17.0.21.1+2`):

```powershell
$env:JAVA_HOME = 'C:\android-toolchain\jdk\jdk-17.0.21.1+2'
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
flutter build apk --release
```

Output: `Source-Code/build/app/outputs/flutter-apk/app-release.apk`.
Install on a connected Android device with `flutter install`.

The release manifest includes `INTERNET` and `usesCleartextTraffic` so the APK can reach an HTTP
backend. By default the app looks for `http://localhost:8081` (which on a phone means the phone
itself). To connect a physical device to the backend running on your computer:

1. Start the backend with `HOST=0.0.0.0` and allow your LAN origin in `CORS_ORIGINS`.
2. Build with your computer's LAN address, for example
   `flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.10:8081`.

Without a reachable backend, the app offers an explicit, clearly labelled **Offline demo** mode.

## API endpoints (aggregate-only JSON)

All successful responses use `{"ok": true, "data": ...}`; errors use
`{"ok": false, "error": {"code": ..., "message": ...}}`.

| Method & path | Purpose |
|---|---|
| `GET /api/health` | Service/database status, minimum sample size, aggregate record count |
| `GET /api/options` | Allowed roles, cities, experience levels, company sizes |
| `GET /api/benchmarks` | Min, p25, median, mean, p75, max, sample counts, optional `salary` percentile |
| `GET /api/trends` | Monthly or quarterly medians (`period=month\|quarter`); each bucket needs 5+ records |
| `GET /api/dashboard` | Stats, trend series, medians by role, optional `salary` percentile |
| `GET /api/comparison` | Compare two `role`, `city` or `experience` groups in one currency |
| `POST /api/submissions` | Store an anonymous submission; rejects PII keys, validates ranges, deduplicates |

Filters: `role`, `city`, `experience_level`, `company_size`, `currency`; `currency` is mandatory
in every SQL query so figures from different currencies are never combined.

## Screens

- `/` — Landing page with privacy guarantees and quick entry
- `/dashboard` — Aggregated pay snapshot, percentile lookup, trends and role breakdown
- `/benchmark` — Filtered market range (p25/median/p75) and percentile check
- `/share` — Anonymous submission form with client + server validation
- `/trends` — Interactive monthly/quarterly median chart and period table
- `/compare` — Side-by-side roles, cities or experience bands
- `/negotiation` — On-device offer/appraisal planner, suggested ask and checklists
- Any unknown route — Recovery not-found page

Offline behavior: if the backend is unreachable, the app shows a connection error and offers an
explicit **Offline demo** opt-in that displays clearly labelled synthetic figures only.
