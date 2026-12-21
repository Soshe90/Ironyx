# Liftanium

Offline-first workout tracker. Flutter — Android first; iOS and Web build but
are not launch targets (see `TODO.md` decisions D1 and D5). English and
Arabic (RTL).

## Status

**Production access granted, not in production yet (2026-12-21, Play
Console dashboard).** Version 1.0.13 (14) is built from `main` as the
release candidate and not uploaded; it goes to internal testing, is run on a
phone from Play, and the same bundle is then promoted to production. Earlier:
1.0.12 (13) on internal testing since 2026-12-20, 1.0.10 (11) on open
testing since 2026-12-19, 1.0.9 (10) on the closed track; 1.0.11 (12) was
never uploaded. The history up to then: The v1 feature set is built, the
policy pages are hosted, and version 1.0.9 (10) was uploaded to Play on
2026-12-01 (owner's report; 1.0.8 (9) was on the closed track before it). The
first application for production access was refused on 2026-11-22 ("more
testing required"): Google asks for 14 more days of closed testing with at
least 12 testers from that date, so the earliest new application is about
2026-12-06, and public availability follows Google's review after that. What is still open is tracked in `TODO.md`.
The earlier 12-week plan is archived in `docs/archive/TODO-full-plan.md`.

Latest check, 2026-12-21, on branch `release/1.0.13-2026-12-21` (version
1.0.13+14, `main` after PR 31): the same four gates, **1,526 passed, 2
skipped, 0 failed**. Earlier that day, on branch `arch/evolution-2026-12-21` (the
architecture review's changes, stacked on PR 28): the same four gates,
**1,526 passed, 2 skipped, 0 failed**. On 2026-12-20, on branch
`test/strategy-2026-12-20` (PR 28: upgrade, fuzz, property and accessibility
tests, and the fixes they led to): **1,510 passed, 2 skipped**. Earlier that day, on branch
`fix/rest-alert-2026-12-20` (the rest
alert on a locked phone, after PR 26): the same four gates, **1,435 passed,
2 skipped, 0 failed**. Earlier that day, on `release/1.0.12-2026-12-20` (version
1.0.12+13, `main` after PR 25 plus the contact address): the same four
gates, **1,427 passed, 2 skipped, 0 failed**. On 2026-12-19, on
`release/1.0.11-2026-12-19` (1.0.11+12), the same result. Before that, 2026-12-17, on branch `fix/workouts-review-2026-12-17`
(the Workouts review, not in any bundle yet, on top of `main` after PR 23:
the four fixes from the walk through release 1.0.9 on a second phone,
the Single-Leg Hack Squat, the wording fixes, the weekly goal, the release-review fixes, the exercise review, the Progress review and the Home review; those are all in the 1.0.10+11 bundle, built 2026-12-17 and not uploaded yet; not in 1.0.9+10): `dart format` and
`flutter analyze --fatal-infos --fatal-warnings` are clean, the asset-licence
check passes and `flutter test` reports **1,427 passed, 2 skipped, 0 failed**
(1,369, 1,348, 1,336 and 1,323 earlier that day; 1,284 on 2026-12-02; 1,283 on 2026-12-01; 1,272 on 2026-11-30 for 1.0.9+10; 1,229 on 2026-11-15 for the new icon; without this branch one test with a
fixed clock fails from the week of 2026-11-16 on, see `TODO.md`).
Version 1.0.9+10 is the latest bundle uploaded to Play (built 2026-11-30; it
supersedes 1.0.8+9; the owner uploaded it to Play Console on 2026-12-01); 1.0.5 is the build from Play on the
owner's Samsung (SM N970F), where debug builds
are checked side by side with it (`TODO.md` has what was checked and what
was not). Nothing has been run on iOS at all. (Checked 2026-09-20: 438
passed, 1 skipped, and a release-signed AAB built with the upload key
confirmed by certificate fingerprint.)

| Milestone | Scope | State |
|---|---|---|
| M0 | Repo, tooling, CI, ADRs | done |
| M1 | Theme, router shell, shared widgets | done (teal brand — decision D3) |
| M2 | Drift schema + Library (339 exercises: 335 public-domain, 4 written for the app; 34 barbell exercises added 2026-11-30; Single-Leg Hack Squat 2026-12-02; seed 30) | done |
| M3 | Tracker: workouts, history, calendar, programs, XLSX/CSV import | done in code; real-device validation open |
| M4 | Timer: wall-clock engine, presets, notifications, haptics, bundled sound cues | core done; cues confirmed on an emulator only; physical-device and iOS validation open |
| M5 | Progress & analytics: insights, consistency, strength, RPE/rest | done |
| M6 | Dashboard, settings, versioned export/import, delete-all | done |
| M7 | Hardening, a11y, release | superseded by the launch plan in `TODO.md` |
| Accounts | Optional Supabase sign-in, password recovery, in-app account deletion, manual cloud backup (ADR-8) | built; sign-up, backup rules, password reset and deletion passed against the live project by API on 2026-12-19 and again on 2026-12-20 with custom SMTP: the mails come from `no-reply@enkivara.com` through Resend and pass DKIM, SPF and DMARC at Gmail; a non-Gmail inbox is not tested |

What is still open before launch, in short (2026-12-20): the release build
on internal testing and on a device from Play, the Data safety answers, new
store screenshots, a sign-up from a non-Gmail address, and Google's answer
on production access. Custom SMTP is done. Done since this list was first
written: the Play developer account, the policy pages on GitHub Pages, the
feature graphic and two closed tests.
`TODO.md` has the dated, owner-tagged list.

## Setup

See `SETUP.md` for prerequisites, Supabase and release-signing set-up, and
Windows notes. Short version:

    flutter pub get
    dart run build_runner build
    flutter run --dart-define-from-file=supabase.json

`build_runner` is required before the first compile: `*.g.dart` and
`*.freezed.dart` are gitignored, so generated providers do not exist until
you generate them.

### Accounts (Supabase) credentials

Sign-in is optional — workouts are stored on-device either way — but the
credentials are `String.fromEnvironment` constants, so they are baked in at
**compile time**. A build that omits them ships with auth disabled and Settings
shows "Accounts unavailable"; hot reload cannot fix it, only a rebuild can.

Copy `supabase.example.json` to `supabase.json` (gitignored) and fill in your
project URL and anon/publishable key, then use any of:

    scripts/build_android.sh run       # debug on the connected device
    scripts/build_android.sh apk       # release APK
    scripts/build_android.sh bundle    # release AAB for Play
    scripts/build_android.sh install   # release APK, installed on the device

VS Code users can pick the **Liftanium (debug)** launch configuration instead;
`.vscode/launch.json` passes the same flag. Never hand out a bare
`flutter build apk` — it silently has accounts off.

## Architecture

`docs/ADR.md` is binding. Read it before writing code, and paste it into the
context of any AI-assisted session. Several ADRs carry dated amendments
recording where the code has moved or deviates; read those too.

Summary: Drift (SQLite) for persistence · Riverpod codegen for state ·
go_router with a 5-branch `StatefulShellRoute` · wall-clock timer engine ·
UUID-keyed nested form state · web-safe capability services · versioned
export envelope · optional Supabase accounts behind an `AuthService` seam.

Documentation map:

| File | What it is |
|---|---|
| `TODO.md` | The live tracker: the two-day finish plan, decisions and risks. The old 12-week plan, roadmap and audits are in `docs/archive/TODO-full-plan.md` |
| `docs/ADR.md` | Binding architecture decisions and amendments |
| `docs/widgets.md` | Shared widget reference |
| `docs/PRIVACY_POLICY.md` | The privacy policy (published through GitHub Pages once enabled, `TODO.md` C2) |
| `docs/STORE_LISTING.md` | Play Store listing drafts and ASO notes |
| `docs/cloud_backup_setup.sql` | One-time Supabase server set-up (backup table, RLS, account deletion) |
| `docs/v2-ideas.md` | Parked ideas — nothing here is in v1 |
| `docs/build-plan.md`, `docs/M0-SETUP.md` | Historical: the original build plan and M0 runbook |
| `ASSETS-LICENSE.md` | Licence of every shipped asset, enforced in CI |
| `SETUP.md` | Getting a working checkout, signing and releasing |

## Programs & spreadsheet import

The **Tracker** tab lists training programs (Full Body, Upper/Lower,
Push/Pull/Legs) above workout history. Open a program to see its day-templates
(Workout A/B/C…) and start one as a workout.

Programs can be imported from a **CSV** spreadsheet (Excel can save/export
`.csv`, including "CSV UTF-8"). Open the ⋮ menu next to the Programs heading
and choose **Import programs from CSV**. Expected header:

    program,day,exercise,sets,reps

- `program` — the program name (groups rows into a program).
- `day` — the day label, e.g. `Workout A`.
- `exercise` — matched against the seeded exercise catalogue by its English
  name, ignoring case.
- `sets` — optional; a whole number from 1 to 20. Blank means 1.
- `reps` — optional, e.g. `8-12` (empty means AMRAP).

Nothing is dropped silently. The preview lists, before anything is written:
unknown exercise names; programs whose name already exists on the device
(rename them in the file to import them); and rows left out because a required
cell is empty or `sets` is unusable, by spreadsheet row number. The import is
one transaction: if saving fails, nothing is written and the app says so.

### Historical XLSX workout import

The Tracker history header includes an XLSX import action for the structured
workout tracker format used by the supplied `Intermediate (V1-3 day)` workbook.
It reads dated workout columns across all sheets, maps exercise names to the
seeded catalogue, imports completed reps and weights into workout history, and
shows a preview before writing. Select the workbook's source unit during the
preview; values are always converted to kilograms in storage. Imported workouts
then appear in the calendar, history, estimated-1RM, volume, frequency, and
muscle-group analytics automatically. Unknown exercise names are reported and
added to the local catalogue as custom exercises rather than guessed. Re-importing
the same workbook is detected by content and skipped, and an import is atomic —
a failure leaves nothing behind.

## Commands

    dart run build_runner watch
    dart format .
    flutter analyze --fatal-infos --fatal-warnings
    flutter test --coverage
    dart run tool/check_asset_licenses.dart   # asset-licence gate, also run in CI

`riverpod_lint` / `custom_lint` are not enabled (analyzer-version conflict
with the pinned build tooling); the standard analyzer plus the strict options
in `analysis_options.yaml` is what runs, in CI as well.

## Conventions

- Weight is stored in kilograms. Conversion happens in
  `core/formatters/unit_formatters.dart` and nowhere else.
- No magic numbers. Spacing, radii and durations come from
  `core/theme/app_spacing.dart`.
- Numbers that change live use tabular figures
  (`core/theme/app_typography.dart`).
- Every user-facing string lives in `lib/l10n/*.arb`, in English **and**
  Arabic; an untranslated key is reported in `lib/l10n/untranslated.json`.
- `presentation/` may import `domain/`. `domain/` imports neither `data/`
  nor `presentation/`.
