# Implementation Plan — Career Specific Applications

## Goal
A fully offline salary benchmarking app where professionals anonymously enter compensation by
role, city, experience and company size, then immediately see where they stand against clearly
labelled synthetic demonstration aggregates and use negotiation guidance for appraisals and job
offers. No backend, no login, and no personal identifiers.

## Screens & navigation
| Route | Screen | Purpose |
|---|---|---|
| `/` | Landing | Hero, benefits of anonymous sharing, feature highlights, CTA |
| `/dashboard` | Dashboard | Average, median, sample count, live percentile, trends, quick actions |
| `/benchmark` | Salary Benchmark | Filtered min/median/max, p25/p75, sample counts |
| `/share` | Share Salary | Anonymous input form with instant on-device benchmark output |
| `/trends` | Salary Trends | Interactive monthly/quarterly median charts |
| `/compare` | Salary Comparison | Compare two roles / cities / experience groups |
| `/negotiation` | Negotiation Tips | Advice, checklists, phrases, session planner |
| `/profile` | Profile | On-device display preferences (no account) |
| any other | Not Found | Recovery navigation |

Navigation: responsive sidebar/rail on tablet & desktop, bottom bar on mobile, active states.

## Data model & local persistence
- Deterministic synthetic demonstration catalogue generated in Dart
  (`local_salary_engine.dart`, 11,040 records across INR and smaller USD/EUR/GBP sets). All rows are
  invented for demonstration and labelled synthetic.
- Anonymous submissions entered on `/share` are added to the in-memory engine immediately and
  persisted on-device with `shared_preferences` (`SubmissionStore`). No PII fields exist.
- Every result is computed synchronously in Dart (no HTTP client, no server). Aggregate-only
  output; minimum sample size 5; strict currency separation.
- Negotiation planner values stay in memory only.

## Theme & lib/ structure
Material 3, navy (`#0B1F3A`), teal (`#0F9D8A`), white/soft slate surfaces; light and dark themes.

```
Source-Code/lib/
  main.dart
  styles/      colors.dart, typography.dart, theme.dart, spacing.dart, components.dart
  models/      salary_models.dart, user_profile.dart
  services/    local_salary_engine.dart, submission_store.dart,
               profile_store.dart, app_scopes.dart
  utils/       formatters.dart, validators.dart
  components/  app_shell.dart, empty_state.dart, charts.dart, filters.dart
  pages/       landing_page.dart, dashboard_page.dart, benchmark_page.dart,
               share_salary_page.dart, trends_page.dart, comparison_page.dart,
               negotiation_page.dart, profile_page.dart, not_found_page.dart
assets/screenshots/  NN-short-name.png
```

## Milestones & screenshots
| Milestone | Delivers | Screenshot | Verification |
|---|---|---|---|
| M1 | Setup, template files, folder skeleton | — | `flutter analyze`, `flutter test`, Chrome boot |
| M2 | Design system, landing page, navigation shell, not-found | `01-landing.png` | analyze, test, Chrome |
| M3 | Local synthetic engine, aggregate stats, currency separation | `02-api-dashboard.png` | analyze, test, Chrome |
| M4 | Dashboard + Share Salary + instant input-to-output | `03-share-salary.png` | analyze, test, Chrome |
| M5 | Benchmark search + trends + comparison + local charts | `04-benchmark-trends.png` | analyze, test, Chrome |
| M6 | Negotiation tips + planner + profile + responsive/a11y polish | `05-negotiation.png`, `06-dashboard.png` | analyze, test, Chrome |
| M7 | Remove backend, local-only engine, offline APK | `07-local-instant-output.png` | analyze, test, `flutter build apk --release` |

## Risks / open questions
- `JAVA_HOME` is not set globally; a JDK 17 exists at `C:\android-toolchain\jdk\jdk-17.0.21.1+2`. Set `JAVA_HOME` and prepend its `bin` to `PATH` before `flutter build apk --release`.
- Demonstration figures are synthetic, not verified real compensation data.
- Individual salary records are never displayed; minimum sample size is 5.
