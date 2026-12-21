# Ironyx — TODO (two-day finish)

Replanned 2026-09-20. The full 12-week plan, the post-launch roadmap and both
engineering audits are unchanged in [`docs/archive/TODO-full-plan.md`](docs/archive/TODO-full-plan.md).
Older references in code and docs ("TODO.md A2.14", "Roadmap Phase 5", "C6",
"D1", "Week 2") point into that file.

Owner tags: **me** = you, the account holder (consoles, passwords, devices);
**dev** = code or file changes Claude can do in this repo.

## Where the app really stands

**1.0.13 (14) checked on the phone as installed from Play, 2026-12-21.**
Uploaded by the owner to internal testing; the Play copy on the SM-N970F
updated to versionCode 14, versionName 1.0.13, installer
`com.android.vending`, at 16:33 (Google's signing key). Arabic, light, text
size 1.1, phone on silent. Evidence in
`ironyx-phone-audit/2026-12-21-play-1.0.13`. This is the signed, shrunk,
obfuscated release build, the first time R8 has been exercised on these paths.

- **Rest alert, screen locked:** alarm set; notification 30000 «انتهت
  الراحة — حان وقت المجموعة التالية.» posted on time; cleared on return.
- **Timer (Tabata), screen locked:** nothing queued on screen; 16 alarms on
  lock; «مرحلة راحة» and «مرحلة عمل» posted; queue empty on return. Ended
  early with "End timer": one partial Tabata session is in this copy's
  timer history.
- **Backups, read only:** the status line shows the account's latest
  backup, and Restore lists the latest and the one before it from the
  server; cancelled. Not repeated destructively: this copy holds 4 workouts
  and the debug copy 13 on the same account, and two backups from here
  would have pushed the 13-workout backup off the server.
- **About:** 1.0.13, `support@enkivara.com`; Copy diagnostics confirms.
- **Crash log:** nothing for the app.
- Test workout started and discarded; last workout still 47 days ago.
- **Release decision:** the candidate behaves on the device. Promote the
  same bundle to production, staged, once the Play Console items are done.

**Release 1.0.13+14, the production candidate, 2026-12-21.** Branch
`release/1.0.13-2026-12-21` from `main` at `42af4be` (PR 31). Production
access is granted (Play Console dashboard offers a production release, seen
2026-12-21). Not uploaded.

- **Version** 1.0.12+13 -> 1.0.13+14. `CHANGELOG.md`: the next-build section
  is 1.0.13 (14), with PR 28's user-visible fixes added, and release notes in
  English and Arabic (349 and 310 characters) for production and for testers
  on 1.0.10 to 1.0.12. The Arabic notes have not been read by a native
  reader. 1.0.12 (13) marked as on internal testing since 2026-12-20.
- **Gates:** format, analyze, licences clean; `flutter test` 1,526 passed,
  2 skipped.
- **Build:** `scripts/build_android.sh bundle` and `apk` from `1293d3a`
  against production Supabase (the script printed `prod`); archived with
  symbols in `ironyx-releases/1.0.13+14`; tag `v1.0.13+14`. Bundle SHA-256
  `cc253bfd…69d552`, APK `aee11b5d…629f5c` (full values in `SHA256SUMS`).
  **Verified on the files:** versionCode 14, versionName 1.0.13, target 36,
  the same nine permissions, signed with the upload key (`57:08:11:C8…`),
  native libraries stripped, `support@enkivara.com`, the Supabase address
  and the diagnostics log compiled in, the old Gmail address absent.
- **Not checked:** this signed build on a device (it has to come from Play).
- **Next (owner):** upload to internal testing; update the phone from Play;
  then promote the same bundle to production, staged. Before or during:
  Data safety answers, Console contact email, discard the Alpha draft, store
  screenshots, a non-Gmail sign-up, Supabase pause-on-idle.

**Phone pass on current `main`, 2026-12-21.** Debug build of `09662d0`
(PR 30 merged) installed over the debug copy, data kept; owner's SM-N970F,
Android 12, Arabic, light, text size 1.1, phone on silent. Evidence in
`ironyx-phone-audit/2026-12-21-main-pass`. No release build was made (owner:
build only when production is ready).

- **Notifications:** Android's settings page showed "Show notifications" on.
  The `allowNoti=false` that `dumpsys notification` prints on this Samsung is
  not that switch; the earlier notes that notifications were "off on the
  owner's phone" (2026-12-20) rested on it and were probably wrong.
- **Rest alert, screen locked:** alarm set, notification 30000 posted on time
  («انتهت الراحة — حان وقت المجموعة التالية.»), one vibration; cleared on
  return.
- **Timer tab, screen locked (Tabata):** nothing queued on screen; 16 alarms
  queued on lock; phase notifications posted («مرحلة راحة», «مرحلة عمل»);
  queue empty on return. One completed Tabata session is now in the
  owner's timer history.
- **Two backups kept (the server SQL works):** two backups made; Restore
  asked «أيّ نسخة تريد استعادتها؟» with the latest and the one before;
  restoring the earlier succeeded; 13 workouts before and after. Not
  captured: a screenshot of the earlier option selected before Restore.
- **Copy diagnostics:** row in About; tapping shows «نُسخت. الصقها في رسالتك
  إلينا.» The copied text itself was not read on the phone.
- **Twice the text size (Workouts, Timer, Progress, Arabic):** no overflow;
  the log recorded none. Seen: the history row's date tile breaks "14"
  over two lines; Progress's «جلسات قياسية» is cut to «جلسات ق…»; the
  "Volume" chapter tab scales its text down. Text size put back to 1.1.
- **Store screenshot candidates:** `S-ar-01..06`, `S-en-01..06` (workout in
  progress, Progress, a program, Settings → Data, Home, Library), light,
  the owner's real figures; Samsung ignored demo mode, so the real clock
  and the mute icon show. No email address in them.
- **Questions for the owner:** the Full Body program shows "Type: Custom"
  (right only if it was edited); the backup status line shows «KB 272»
  with the unit first (older text).
- One test workout started and discarded; 13 workouts before and after.
  Language switched to English for screenshots and back to Arabic.

**Architecture review and its changes, 2026-12-21.** Branch
`arch/evolution-2026-12-21`, stacked on PR 28 (`test/strategy-2026-12-20`).
Not in any bundle yet. The review rated the design 7/10: sound, well
documented, data integrity taken seriously; blind in production, one shared
backend, one fragile backup, some boundary erosion. The owner chose the
recommended option on all four decisions it raised.

- **Errors are kept on the phone** (owner: on-device log, not a crash
  service). `reportError` records into `ErrorLog` in every build (it did
  nothing in release): last 200, type, context, time, first app frame, one
  line of message cut to 300 characters with email addresses masked, no
  workout data, kept in the app's preferences. Settings, About, "Copy
  diagnostics" copies it with the app and system versions; nothing is sent.
  The privacy policy says so (December 21). The notification service's nine
  bare catches now report too: they hid whatever leaves the emulator's alarm
  queue empty in the first timer journey. **Cause found the same day, in
  the test, not the app:** a debug trace on the emulator showed the timer
  handing all four alarms to Android on leaving the screen. The journey
  polled the queue with `pumpFor`, which waits for a frame, and Flutter
  draws none while the app is off screen, so the wait stalled until the
  alarms had fired. It now waits in plain time. The pause and skip journeys
  had passed only because that failure left the app marked as away; they
  now leave the screen themselves before reading the queue. (Ruled out on
  the way: Android reporting the app back on screen; a swallowed error.)
- **The backup before the latest is kept** (owner: keep two). A trigger in
  `docs/cloud_backup_setup.sql` moves the stored backup into `previous_*`
  columns in the same statement as the new write; the restore dialog asks
  which. Old servers and old apps keep working. **The owner must re-run the
  SQL**; it was not run here (no admin access, no local Postgres). Found on
  the way: under `maybeSingle()` the client rebuilds errors with the HTTP
  status as the code, so `head()` and `download()` read a missing or refused
  table as "unknown"; `databaseCode()` reads the real code back.
- **One phone per account** (owner): ADR-8 amended; sync is a non-goal and
  Roadmap Phase 5's per-table sync is withdrawn; the backup section says the
  account does not sync between phones.
- **Android first** (owner): ADR-6 amended; the web compile check stays;
  the iOS compile moves to the nightly workflow.
- **Interval timer alerts no longer delete the rest alert**: `cancelAll`
  became `cancelTimerAlerts`, which cancels what Android holds except the
  rest alert's id. Not checked on a device.
- **Boundaries:** `TimerPreset` and the export envelope moved to
  `lib/core/models/` (core imported features); `SupabaseAuthService` moved to
  `features/auth/data/`; the six empty `data/` placeholders are gone.
- **Development backend:** `SUPABASE_ENV=dev scripts/build_android.sh`
  reads `supabase.dev.json`; a Play bundle is refused against it (checked).
  The second project is the owner's to create (`SETUP.md`).
- **Revised on inspection, left alone:** Tracker and Programs import each
  other only between screens (the Workouts page shows programs; a program
  starts a workout), which is composition, not a domain cycle.
- **Deferred, as the review said:** splitting `workout_dao.dart`,
  `data_export_service.dart` and `draft_editor_widgets.dart` when next
  touched; Flutter 3.50 and a stable `freezed` as their own task; the
  keep-alive provider audit; measuring cold start on a phone before moving
  `Supabase.initialize` after the first frame.
- Tests added: `error_log_test.dart` (8), `copy_diagnostics_test.dart`,
  backup history at the controller, dialog and HTTP levels (incl. an old
  server and the error code read back; that one fails on the old mapping).
- Gates: format, analyze, licences clean; `flutter test` **1,526 passed,
  2 skipped**.

**Test strategy, part 1, 2026-12-20.** Branch `test/strategy-2026-12-20`,
PR 28, from `main` at `381f99f` (PR 27 merged). Not in any bundle yet.

- **Upgrades from every schema** (`test/unit/schema_upgrade_test.dart`).
  Snapshots of schemas 5, 7, 9, 11, 12, 13 in `drift_schemas/`, dumped
  from the commit before each change; helpers generated into
  `test/generated_migrations/`. Schemas 1-4, 6, 8, 10 never existed as a
  commit. What shipped: 11 (1.0.0-1.0.5) and 13 (1.0.6 on). Each old
  database is upgraded and must equal a fresh install (tables, columns,
  indexes, foreign keys, integrity and foreign-key checks); 11 and 12 keep
  a user's data, with the schema-13 volume recount. drift's snapshots
  hold no raw-SQL index, so the test adds the 23 indexes a real install
  of schema 7 on has (a frozen copy: a new index without an upgrade step
  makes it fail). An "every index missing" result on the first run was
  that, not a bug: checked against 1.0.0's code before believing it.
- **Fuzzing the parsers of outside files** (`parser_fuzz_test.dart`):
  backup JSON (parsed and applied to a database with data), cloud payload,
  program CSV, workout XLSX. 400 cases each in CI, `FUZZ_ITERATIONS` and
  `FUZZ_SEED` for long runs and replay. **Found two import defects**, both
  shown as a bare "import failed", the data untouched (the transaction
  rolled back each time): a row leaving out a defaulted column was
  written with NULL (one column list per table) and refused by NOT NULL;
  a wrongly typed value in an older backup made an upgrade step's cast
  throw. Fixed in `DataExportService._applyImport` (each row with its own
  columns; a merge no longer overwrites a column the row left out) and
  `upgradeEnvelope` (a TypeError there is a damaged file). Regression
  tests fail on the old code. Clean at 6,000 cases each afterwards.
- **Export fixtures** for schema 11 (release 1.0.5, `a6c3305`) and 13
  (release 1.0.12, `9d4149a`), written by those releases' own code.
- **Property tests** (`property_test.dart`): Dart and SQL agree on set
  volume and on the weekly bucket (any instant 2020-2031, week start,
  offset -12:00 to +14:00); typed weights show back as typed; week and day
  invariants; Epley; random user data survives export, import, export.
  `WorkoutDao.weekBucketSql` is exposed for it. CI also runs it in its
  three other zones (setting `TZ` does nothing on Windows).
- **Accessibility** (`test/widget/accessibility_test.dart`): tap targets,
  labels and contrast on six screens in both languages held. **Six
  layouts overflowed**: in Arabic at ordinary size, the history row's PR
  badge on a 390-wide screen; at twice the text size, the history row's
  volume, the Timer preset's duration, the strength row's estimate, the
  Body header's action, a share row's value, and the badge's Arabic label.
  Fixed with `TrailingFit` (new) and a wrapping, shrinking badge; nothing
  moves at ordinary sizes. **Not checked on a phone.**
- **Colour contrast** (`test/unit/theme_contrast_test.dart`): the app's
  text and background pairs in both themes, computed exactly. The selected
  pill (and today's date tile) drew primary text at 4.37:1 in the light
  theme, under WCAG AA's 4.5:1; the tint is now `AppColors.selectedTintAlpha`
  0.12 (4.64:1). Found after CI's pixel-sampled contrast check failed an
  Arabic pill at 3.11:1 whose real contrast is 9.00:1: the test font has no
  Arabic glyphs, so pixel sampling now runs for English only. A failed
  guideline left its semantics handle open and failed every later test;
  it is released in a `finally` now (forced failure: one test fails).
- **Nightly** (`.github/workflows/nightly.yaml`, `tool/ci/device_checks.sh`):
  long fuzz; on an Android 12 (API 31) emulator the shrunk release APK
  launched (it was only compiled), a fixed-seed monkey run on it, and the
  24 journeys in `integration_test/` (they ran nowhere automatically). Also
  runs on a PR that changes those files. **First run, on API 34:** the
  release build stayed up with nothing logged, 3,000 monkey events found no
  crash or ANR, and 6 timer journeys timed out: on Android 13+ starting a
  timer opens the notification permission dialog, which a test cannot
  answer (the journeys were written for Android 12, where it is granted at
  install). Hence API 31. **Not covered:** the Android 13+ permission prompt;
  check it by hand on a 13+ phone.
  **Second run, on API 31:** release smoke and monkey clean again; 20 of
  28 journeys passed. The 8 failures were journeys out of date with the
  app (they had run nowhere since November) and one real bug.
  Out of date, now matching the app, purpose kept: Finish asks about
  unticked sets and refuses an empty workout (2026-12-17); the timer
  queues alarms only while the app is away (2026-11-13; the journeys
  expected them on screen and now drive the lifecycle and poll the queue,
  which is filled asynchronously); timer field errors sit under the field
  and a rest of 0 is allowed; saving a preset asks for a name.
  Real: the exercise picker's "No exercises found" overflowed above the
  keyboard (28 px on the emulator, 80 px on a 360x640 screen with a 280 px
  keyboard). It now sits in a `SliverFillRemaining`, as on the Workouts
  page: centred with room, scrolling without
  (`test/widget/exercise_picker_sheet_test.dart`, fails on the old code).
  A first fix inside `EmptyState` with a `LayoutBuilder` broke 45 tests:
  `SliverFillRemaining` asks its child for an intrinsic height, which a
  `LayoutBuilder` cannot give; reverted.
- **Found, not changed:** the golden screen pictures are a review harness,
  skipped in CI (`dart_test.yaml`), not an assertion.
- **Still open from the strategy:** the server contract script in the repo
  against a second Supabase project (the owner's to create); cold-start and
  scroll timings on a real mid-range phone; moving tests that wait on real
  time to a fake clock; changed-line coverage on PRs.
- Gates: format, analyze, licences clean; `flutter test` **1,510 passed,
  2 skipped**.

**The workout rest now alerts a locked phone, and 1.0.12 seen from Play,
2026-12-20.** Branch `fix/rest-alert-2026-12-20`, from `main` at `fc5baf1`
(PR 26 merged). Not in any bundle yet; 1.0.12 (13) does not have it.

- **The problem** (owner: "notification of rest is never working when the
  screen off"; seen the same morning on the SM N970F): the workout's rest
  countdown only counted inside the app. With the screen off nothing
  reached the user: Android drops a touch vibration while the screen is
  off, and nothing was scheduled with the system.
- **The fix** follows ADR-4, as the Timer tab already does: when the app
  leaves the screen during a running rest, `RestCountdownController`
  schedules one "Rest over / Time for your next set." notification for
  the rest's end (`NotificationService.scheduleRestEnd`, its own id 30000
  on the "Timer finished" channel, exact when the OS allows); coming back
  cancels it, also clearing one already shown, since the bar says it.
  Pause, stop, restart cancel it too. An end the alert already announced
  does not vibrate again on return. Permission is asked on the first rest
  of each run that finds it missing; refused, the bar shows a closable
  line saying a locked phone will not be told (`RestAlertsOff`; ADR-4's
  "never a silent failure"). The check is awaited before scheduling, so a
  phone locked at once still gets the alert.
- **Known limit:** the Timer tab clears every pending alert when it
  reschedules (`cancelAll`), so an interval timer run during a rest takes
  the rest's alert with it. Rare; written in the controller's comment.
- **Tests:** `test/unit/rest_alert_test.dart`, 8 cases (scheduled on
  leaving at start + length, in Arabic too; cancelled on return with the
  vibration there; no second signal after an announced end; nothing for a
  paused, stopped or finished rest; a lock before the permission answer;
  refused permission asked once per run and the note closable; a
  permission granted later picked up). Broken on purpose twice (no
  scheduling: 6 failed; double signal: 1 failed) and restored.
- **On the phone, read-only:** the Play copy is 1.0.12 (13), installed
  from Play at 12:05; About reads 1.0.12 and `support@enkivara.com`; no
  crash or Flutter error in the log. **Notifications are switched off for
  both Liftanium copies** in the phone's settings (`allowNoti=false`;
  Android 12 has no runtime prompt, so they were turned off by hand). That
  alone silences every alert, the Timer tab's included, until the owner
  turns them on.
- **The fix on the phone** (SM N970F, Android 12, debug build of this
  branch, the owner's data, Arabic, light, phone on silent; evidence in
  `ironyx-phone-audit/2026-12-20-rest-alert`, 01 to 07). **Locked during
  a 1:00 rest:** an exact alarm was set for the rest's end
  (`exactAllowReason=permission`), and at that second notification 30000
  was posted on the "Timer finished" channel, «انتهت الراحة — حان وقت
  المجموعة التالية.», and the phone vibrated once (notification
  vibration; no app buzz on top). **Unlocked after the end:** the bar read
  «انتهت الراحة», the shown notification was gone, no second vibration.
  **Back 6 s before the end:** the alarm was cancelled at that moment
  (`alarm_cancelled`), and the end vibrated in the app instead.
  Then the test workout was discarded: 13 workouts before and after.
  **Not seen on a device:** the "notifications are off" line (the
  reinstalled debug copy has them on by default; the tests cover it),
  Android 13+ with its permission prompt, iOS, a locked phone with sound.
- **The PC's `~/.android` folder was reset on 2026-12-20** (new adb key at
  12:32, new debug keystore at 14:39; not by anything run in this
  session), so the old debug copy could not be updated. With the owner's
  choice ("Replace the debug copy"), its data was copied off first with
  `run-as` (database, snapshots, settings; checksums matched; integrity
  ok; 13 workouts, 290 sets, 3 programs, 4 body measurements), the copy
  uninstalled, the new build installed, the files put back before the
  first launch (checksums matched; permissions back to app-only), and the
  app opened with all 13 workouts and still signed in. The copy is in
  `ironyx-phone-audit/2026-12-20-debug-copy-backup`. Binary files must go
  by `adb push` to `/data/local/tmp` and `run-as cp`: piping them through
  `adb shell` corrupts them (seen with the database; caught by checksum).
- Gates on this branch: format clean, analyze clean, asset licences OK,
  `flutter test` **1,435 passed, 2 skipped**.

**Custom SMTP, the Play tracks as they really are, a phone pass and
1.0.12+13, 2026-12-20.** Branch `release/1.0.12-2026-12-20`, from `main`
at `fcb3fba` (PR 25 merged 2026-12-19).

- **What Play Console shows** (owner's screenshots, 2026-12-20): 1.0.10
  (11) on internal testing since 2026-12-17 15:31 and on open testing
  since 2026-12-19 20:12, install base 0%; 1.0.9 (10) on closed testing
  (Alpha), 70% of installs; an empty draft on Alpha. The entries below
  and `CHANGELOG.md` said 1.0.10 was never uploaded; that was written
  without the Console and is corrected. The bundle on Play is the one
  from `206e497` (**Reasoned** from times: it was archived at 14:16, the
  only other code-11 file is an APK made at 16:45; its checksum was not
  compared with Play's). So open testers do not have the Workouts fixes
  of PR 24.
- **Custom SMTP is set (C3, item 3): closed.** The owner's domain
  `enkivara.com` (DNS and inbound mail on Cloudflare) sends through
  Resend: DKIM `resend._domainkey`, SPF and bounce on `send.` and
  `rsend.`, region ap-northeast-1. Supabase sends as `Liftanium
  <no-reply@enkivara.com>` over `smtp.resend.com:465` with a sending-only
  key that is stored only in Supabase. The domain had two DMARC records,
  which makes receivers ignore both; the owner merged them into one
  (`p=none`, reports to Cloudflare and `support@`). **Verified** by public
  DNS and by a second run of the C4 server test with a new `+` alias:
  both mails arrived in the Gmail inbox within seconds, headers show
  `dkim=pass header.i=@enkivara.com`, `spf=pass`, `dmarc=pass`; the links
  worked, the new password worked, the account was deleted (204) and its
  password refused afterwards. **Not tested:** a non-Gmail inbox, and the
  link opening the app on a phone. Later: raise DMARC to `p=quarantine`
  once the reports are clean.
- **Contact address** is `support@enkivara.com` (was the owner's personal
  Gmail) in `SupportLinks.email`, the privacy policy (dated December 20),
  the deletion page, the site index and the store listing text.
  `support@` forwards to the owner: two mails to it were in the inbox on
  2026-12-20. The Play Console contact field is the owner's to change.
- **Version** 1.0.11+12 -> 1.0.12+13. 1.0.11+12 was never uploaded; its
  tag `v1.0.11+12` stays as the record of that build.
- **Phone pass** (owner's SM-N970F, Android 12, debug copy 1.0.11, the
  owner's data, Arabic; evidence in
  `ironyx-phone-audit/2026-12-20-phone-pass`, 01 to 20; 01 to 03 show an
  email address, keep them out of the repo). Play copy is 1.0.8 (9),
  last updated from Play on 2026-11-18, so this phone's account is not
  getting the test tracks. **Dark theme:** Home, Workouts, Library, Timer,
  Progress and an open workout read correctly; theme put back to light.
  **Open workout:** started, bench press added (last time's sets shown),
  45 kg x 6 typed, set ticked, volume 270 kg; the draft survived the app
  being closed and reopened ("workout in progress" on Home). Discarded:
  13 workouts before and after. **Rest with the screen off:** the 1:00
  rest ended while the screen was off and nothing told the user: no
  vibration in the system's record, no alarm, no notification. That is
  the documented design of `RestCountdownController` ("counts only while
  the app runs"), now seen on a device; `CHANGELOG.md` says "the phone
  vibrates when it ends", which holds only with the screen on. A scheduled
  alert for the rest is a candidate for the next version, not in this one.
  Notifications are switched off for both copies on this phone, so the
  Timer tab's alerts could not be judged either.
- **Build record.** Built from `9d4149a` with `scripts/build_android.sh
  bundle` and `apk` (Flutter 3.47.5); archived with symbols in
  `ironyx-releases/1.0.12+13`, tag `v1.0.12+13`. Bundle SHA-256
  `f15c5cee…ab46f8`, APK `3aee0a9a…2644a0` (full values in `SHA256SUMS`).
  **Verified on the files:** versionCode 13, versionName 1.0.12, target
  36, the same nine permissions, signed with the upload key
  (`57:08:11:C8…`), native libraries stripped, the new contact address
  and the Supabase address compiled in and the old Gmail address absent.
- **Not checked:** the 1.0.12 release build on a device (it has to come
  from Play), timer sound (phone on silent), TalkBack.
- Gates on this branch: format clean, analyze clean, asset licences OK,
  `flutter test` **1,427 passed, 2 skipped**.
- **Still the owner's:** upload 1.0.12 (13) to internal testing and add the
  phone's account to its testers; Data safety answers; the Console's
  contact address; a sign-up from a non-Gmail address; discard the Alpha
  draft; screenshots; Google's answer on production access.

**Accounts run end to end on the live server, and 1.0.11 seen on the phone,
2026-12-19.** With the owner's go-ahead for both. Same branch; no code
changed.

- **C4, server half: passed.** By API against the live project, as the app
  does it (PKCE), with a throwaway `+` alias of the owner's Gmail, read
  through the Gmail connector; script in `ironyx-audit-tools/c4.py`.
  Sign-up: no session before confirming, and sign-in refused
  (`email_not_confirmed`). The confirmation mail came within a minute; its
  link redirected to `com.soshe90.ironyx://login-callback` with a code, and
  the code gave a session (so the redirect address is on the allow-list).
  A backup written and read back as that user; a row under another user id
  refused on insert and on update (42501); a payload over 5 MiB refused
  (23514). Reset mail came, its link gave a recovery session, the new
  password worked and the old one did not. `delete_my_account()` answered
  204: the old token then names no user, and neither password signs in.
- **Found: the mails come from Supabase's own sender**
  (`noreply@mail.app.supabase.io`, "Supabase Auth", English only, "an
  application powered by Supabase"), so custom SMTP (C3, item 3) is not
  set. Supabase documents that sender as for testing: a few mails an hour,
  and only to the project's own members. Both mails reached the owner's
  address; delivery to an outside address was **not tested**. Until it is,
  treat public sign-up and password reset as unproven. This is the open
  blocker. (Closed 2026-12-20: custom SMTP is set, see the entry above.)
- **The `revoke ... from anon` is applied now.** A signed-out read of
  `backups` answered 200 with no rows at about 16:10 UTC (the review entry
  below) and 401 "permission denied" at 17:39 UTC. I did not change the
  server; the SQL was presumably re-run in between.
- **Not covered by this:** the app half of C4 (the link reopening the app
  signed in, the reset screen, Restore after clearing data), and the
  dashboard (that the deleted user is gone there, rate limits).
- **Seen on the phone** (owner's SM-N970F, debug build of `9b299a5`
  installed over the debug copy with its data kept, light, the owner's
  data; evidence in `ironyx-phone-audit/2026-12-19-release-1.0.11`, 01 to
  27; 08, 15, 16, 25 and 26 show an email address, keep them out of the
  repo). All five tabs, the Full Body program and Settings in Arabic;
  About reads 1.0.11 with the policy and contact rows; the Library says
  339 exercises. **Offline cold start:** app stopped, airplane mode on (no
  network, ping unreachable), launched: Home and Progress with all data,
  first screen in 4.4 s, signed in; airplane mode off again. Then the same
  screens in English (17 to 24), and the language put back to Arabic.
  Nothing else was changed: 13 workouts before and after.
- **Not checked on the phone:** an open workout (not asked this pass), a
  timer with sound, dark mode, and the release build itself: the Play copy
  on this phone is 1.0.8 and a release file signed with the upload key
  cannot replace it, so that waits for the closed track.
- **Store screenshots:** 17 to 24 (English) and 02 to 07 (Arabic) are
  candidates. They show the owner's real training figures and a status
  bar with other apps' icons, so none was copied into
  `assets/branding/store-screenshots`: the owner chooses. The open-workout
  picture, first in the listing's order, is still missing.

**Release 1.0.11+12 and the review's fixes, 2026-12-19.** Branch
`release/1.0.11-2026-12-19`, from `main` at `5c3d98a`. What the review
below asked for and a developer can do; the rest is the owner's (end of
this entry).

- **Version** 1.0.10+11 -> 1.0.11+12 (`pubspec.yaml`, `kAppVersion`).
  `CHANGELOG.md`: the "Next build" section is 1.0.11 (12), with release
  notes in both languages written against 1.0.9, the version testers have
  (353 and 370 characters). 1.0.10 (11) is marked never uploaded.
  (Wrong, corrected 2026-12-20: Play Console shows it on internal testing
  since 2026-12-17. That line was written without looking at the Console.)
- **Privacy policy** names the network-state permission, which the audio
  library (`androidx.media3`, through `just_audio`) adds to the build; the
  list said nothing else was requested. Dated December 19. Live once this
  is on `main`. Removing the permission instead was not tried: it changes
  the shrunk release build and would need its own device test.
- **Data safety draft** (`docs/STORE_LISTING.md`): name, user ids and
  other info (date of birth, sex) added as personal info, checked against
  `profiles_table`. README and STORE_LISTING status brought up to date.
- **Checked:** format, analyze and the licence check clean; `flutter test`
  1,427 passed, 2 skipped.
- **Built the same day** from `7c2a035`, tagged `v1.0.11+12`: signed AAB
  and APK, checksums and symbols in `ironyx-releases/1.0.11+12`. Checked on
  the files: upload key 57:08:11:C8 on both, 1.0.11 (12), target SDK 36,
  seed 30 with 339 exercises, the same nine permissions as 1.0.10, every
  native library stripped and aligned for 16 KB pages, the Supabase
  address compiled in. **Not uploaded, and not run on a device.** Built
  with Flutter 3.47.5.
- **`main` now requires the CI `verify` check** before a merge (GitHub
  branch protection; the owner, as admin, can still override it).
- **Not done, on purpose:** a "copy error details" button (a 1.0.12
  idea, not a launch need); matching this machine's Flutter 3.47.5 to CI's
  3.47.9 (not the day before a release build).
- **Still open, owner:** custom SMTP, and a sign-up from an address outside
  the project (*the SQL re-run and the server half of C4 were done the same
  day, entry above*); upload 1.0.11 (12) to the closed track;
  correct the Data safety answers in Play Console; new screenshots (needs
  the phone).

**Release-readiness review, 2026-12-19: apply for production access now; no
production release until the three items below are done.** Review only, no
code changed; this entry was uncommitted when written. PR 24 (the Workouts
review, entry below) was merged on 2026-12-17: `main` is `5c3d98a`, with the
same files as `faaf4ae`. The owner reported the second 14-day closed test
passed.

1. **No bundle of `main` exists.** The 1.0.10 (11) AAB is from `206e497`,
   without the Workouts fixes; an APK from `faaf4ae` carries the same
   1.0.10 (11). Two different builds share one version. Next: 1.0.11+12
   from `main`, the changelog's "Next build" section under it, a git tag.
2. **No 1.0.10 release build has run on a device,** and testers have 1.0.9
   (10) at most. Put the new bundle on the closed track and walk through it
   before promoting that same bundle.
3. **C4 is still open** for sign-up mail, the reset link and account
   deletion on the live server; custom SMTP is not confirmed.

- **Checked today:** `flutter test` 1,427 passed, 2 skipped; CI on `5c3d98a`
  green (verify and ios). Archive checksums match; both AABs and the APK
  carry the upload key 57:08:11:C8. The APK: target SDK 36, min 24, the
  manifest's permissions plus `ACCESS_NETWORK_STATE` (a plugin's; the privacy
  policy's list does not name it); 64-bit libraries aligned for 16 KB pages.
  Policy and deletion pages answer 200, dated December 17. No Supabase
  address or key in git or its history. Schema is 13 in 1.0.9 and on `main`,
  and the open-workout draft only gained optional fields.
- **The live Supabase project, asked without signing in:** sign-ups on,
  email confirmation required; `delete_my_account()` exists and refuses a
  signed-out caller (42501; a made-up name gives "not found"). A signed-out
  read of `backups` answers 200 with no rows, not "permission denied", so
  the 2026-11-30 `revoke ... from anon` had not been applied then (*applied
  later the same day, entry above*). Row-level security hid every row.
- **Also found:** the Data safety draft in `docs/STORE_LISTING.md` leaves out
  name, user id, date of birth and sex as personal info; the store
  screenshots are the October screens (301 exercises, a status bar with
  other apps' icons), no Arabic set; README's status paragraph and "still
  open" list are out of date; `main` is unprotected and the CI run for PR
  23's merge failed on a Maven 429 and was not re-run; still no tags, no
  crash reporting (D2), no remote switch.
- **Not checked:** Play Console, the Supabase dashboard, format and analyze
  locally (CI ran them), a phone, airplane mode, iOS.

**Workouts tab review fixed, 2026-12-17.** Branch
`fix/workouts-review-2026-12-17`, from `main` after PR 23 was merged;
**Not in the 1.0.10+11 bundle**, which was
built earlier that day: shipping this needs a new build.

- **Logging.** A cleared weight, reps or seconds field kept the old value,
  unseen, and saved it; it clears now. A number past the limit cannot be
  typed (150 reps showed, 15 was stored). An empty set is not ticked: the
  reps are asked for. A set whose reps are cleared is unticked on leaving
  its row.
- **Finish** asks when sets are filled in but not ticked, and saves nothing
  when nothing was done. It saved "0 sets" and counted a workout.
- **The workout page** follows the database (`WorkoutDao.watchWithDetails`):
  after an edit that saved itself it mixed new and old sets. A timed set
  shows its time and a bodyweight one its reps, not "0 kg × 0"
  (`UnitFormatters.setWork`); RPE and rest are shown; sets stand in for a
  volume of zero, also in the history's month headings.
- **Editing a workout:** a removed exercise can be undone for ten seconds
  (the live workout too), the button says Done, since changes save as they
  are made, and the start and duration can be corrected (not into the
  future, at most 6 hours). A failed auto-save is reported and tried again.
- **Programs.** A taken name says so; Save threw and did nothing. Leaving
  with something that cannot be saved asks first, naming what is missing; an
  empty day dropped every change. Writes are queued, so one save cannot
  insert a new program twice.
- **Arabic programs:** a built-in is translated while its text is the seeded
  one, so a rename shows and an edit no longer turns its days English. The
  editor shows the Arabic text and stores the English behind it.
- **Rest countdown:** one for the workout, in a bar above the list
  (`RestTimerBar`, `RestCountdownController`), so it survives scrolling and
  minimising; ±15 s, remembered, 15 s to 10 min; vibrates at the end unless
  haptics are off. Still no sound and no notification: it counts only while
  the app runs. `InlineRestTimer` is gone.
- **New in a workout:** "Mark as warm-up" in a set's menu (nothing could set
  the flag the volume and record rules already read), and the program's rep
  target on each exercise.
- **Imported workouts** show "Imported" in place of 12:00 UTC and one hour,
  which the file never held. New imports store no duration; older ones are
  recognised by their note, so nothing was migrated. Giving one a start time
  makes it an ordinary workout.
- **Also:** "SUPERSET" is not shown on an exercise left alone; the calendar,
  the superset letters and the Arabic weekday names fit at large text; "+2"
  no longer reads "2+" in Arabic; a calendar day is read once, with its
  month; a failed delete says so.
- **Checked:** gates clean; `flutter test` 1,427 passed, 2 skipped (58 new);
  `check_ar.py` OK; the tab, a workout, its editor and an open workout
  rendered in both languages, Arabic also at 180% text (substitute font).
- **Tests changed because the behaviour did:** ticking and finishing now need
  reps in the set (three in `draft_editor_widgets_test`, two in
  `draft_save_test`), and "Save changes" is "Done".
- **Seen on a phone the same day** (owner's SM-N970F, debug build, Arabic,
  light, real data, nothing changed; evidence in
  `ironyx-phone-audit/2026-12-17-workouts-review`, 01 to 25): the tab and its
  calendar, a workout with its effort and rest times, its editor, a set's
  menu, the date, time and duration editors (all cancelled), and Full Body,
  which the owner had edited: its days read in Arabic again, in the editor
  too. Two things fixed and seen again: Flutter's date picker wrote its
  heading in Arabic-Indic digits ("٣ ديسمبر") over a grid of Western ones
  (`DateFormat.useNativeDigitsByDefaultFor` in `app.dart`; the birth-date
  picker had it too), and the chosen AM/PM was a blue no other screen uses.
- **An open workout on the same phone** (one started from Full Body with the
  owner's yes, then discarded; history unchanged; 26 to 48): rep targets, an
  empty set refused, 150 reps stopping at 15, a warm-up left out of the
  volume, the rest bar while scrolling and when over, both Finish questions,
  Undo after removing an exercise, the workout kept across a reinstall. Two
  things fixed: after a set's menu closed the keyboard came back by itself,
  and the next digits went into that set's weight (`dropFocus`, before every
  menu, dialog and sheet over these fields); and the rest ended with one beat
  the length of a key press, now three. Android ran all three (its vibrator
  log); whether they are felt is for the owner, since they follow the phone's
  touch-vibration strength.
- **Not checked:** planks and imports on a phone, which the owner's data does
  not have; English or dark on a phone; TalkBack itself; the new Arabic by a
  native reader.
- **Left as it is:** a lift's first session counts as a record on the history
  row while the workout page says "First time logged" (owner's earlier
  choice); removing one set has no undo.

**Release 1.0.10+11 built, 2026-12-17.** At the owner's request, from commit
`206e497` (PR 23, open and its CI still running at the time). It holds
everything since 1.0.9+10. **Not uploaded to Play.**

- Signed AAB and APK, checksums and symbols are in
  `ironyx-releases/1.0.10+11`, next to the repo.
- **Checked:** both carry the upload key (same SHA-256 as the 1.0.9+10
  bundle); the APK reads 1.0.10 (11), package `com.soshe90.ironyx`, target
  SDK 36, exercise seed 30; every native library is stripped.
- **Not checked:** the release build has not been run on a device (SETUP.md
  asks for that before an upload; the phone checks used debug builds).
- Built with Flutter 3.47.5 on this machine; CI uses 3.47.9.

**Home tab review fixed, 2026-12-17.** Branch
`fix/home-review-2026-12-17`, from `main` after PRs 20, 21 and 22 were merged
the same day (PR 23). In the 1.0.10+11 bundle, not in 1.0.9+10.

- **Dates.** The Recent row and the body-weight tile kept saying "Today"
  after midnight on an open app; they follow `todayProvider` now (Progress's
  body card too). `relativeDay` counted local midnights, so after the clocks
  go forward yesterday read "Today"; it counts calendar days now
  (`DateFormatters.calendarDaysBetween`, moved from the dashboard).
- **"No workouts for N weeks"** counted calendar weeks, the one just begun
  included: "2 weeks" eight days after a workout. It is whole weeks since
  the last workout now (`wholeWeeksSince`).
- **Workouts dated in the future** gave "Last workout: -8 days ago" and a
  tick on this week's strip. The XLSX import leaves them out and says how
  many; every window on Home ends tonight, for data already there.
- **Training without weight** read "0 kg". The week card counts completed
  sets when the week has no weight in it, and the last workout shows its sets.
- **An open workout** says when it was started. One finished more than six
  hours after it was started is saved without a duration
  (`recordedDurationSeconds`); the time it lay open was saved as training.
- **Small chart:** captioned "Last 8 weeks", and its line no longer swings
  past its points. **Tiles:** same height in a row, titles wrap at large
  text, and a Recent figure no longer runs off the card at 200% text.
- **Words:** the Est. 1RM tile asks for "a weighted set of 1 to 12 reps"
  instead of "a lift"; "workout" for "session" on Home and in the goal sheet.
  Arabic: "2 من 3" for the goal ("2 / 3" showed as "3 / 2"), "مساء الخير"
  from noon, جلسة for a workout throughout, built-in timer names
  translated, and no line break between a number and "kg" anywhere.
- **Screen reader:** Home's tiles, rows and week figures are read once, the
  change with its direction, and days to come as such.
- **Checked:** gates clean; `flutter test` 1,369 passed, 2 skipped; Home
  rendered in English and Arabic (dark, substitute font), at normal and 180%
  text. The clock-change test only bites in a zone that has one: CI runs
  that file in such zones, this machine cannot.
- **Seen on a phone the same day** (owner's SM-N970F, debug build, Arabic,
  light, real data; evidence in `ironyx-phone-audit/2026-12-17-home-review`,
  01 to 08): the whole tab, the goal sheet (closed without a choice), the
  labels a screen reader gets, and the last-workout and body-weight taps.
  Nothing cut off. It showed one thing, fixed and seen again: the date on the
  start card used a Latin comma in Arabic ("الخميس, 17").
- **Not checked:** the states the owner's data does not have (a break, an
  open workout, training without weight, a saved timer, a workout dated in
  the future) on a phone, tests cover them; English or dark on a phone;
  TalkBack itself; a real planned-ahead workbook; a native reader other than
  the owner.
- **Left as it is:** "↓100%" early in a week (the owner's choice), and a
  workout's own page, which still shows "0 kg" for one without weight (fixed
  in the Workouts review above).

**Progress tab review fixed, 2026-12-17.** Branch
`fix/progress-review-2026-12-17`, on top of PR 21's branch, uncommitted when
written; merged to `main` the same day as PR 22 (PRs 20 and 21 before it). **Not in the 1.0.9+10 bundle.**

- **The whole tab was hidden from some people.** "Nothing logged" was asked
  of `loggedExercisesProvider`, which lists only lifts with a weighted set of
  1 to 12 reps. Twelve weeks of push-ups, or of 15-rep sets, read "Log your
  first workout". It now asks `firstWorkoutAtProvider`.
- **A muscle group could vanish** from "Volume by muscle group":
  `HAVING total_volume_kg > 0` read `workouts_table`'s column of that name,
  from one workout SQLite picked, not the sum. A bodyweight-only workout
  there dropped the group, and could set off a false "far less volume" insight.
- **Text that was untrue:** the empty insights card (three messages now: no
  workouts, short history, nothing to flag), the empty 1RM chart, the lift
  picker's rule, "PRs" (now "PR workouts"), "Most trained" (it ranks by
  kilograms; the share is shown), body fat "over time", and "No measurements
  yet" when there are older ones (now linked).
- **Behaviour:** an insight about a muscle opens the muscle card; the balance
  card says which side is ahead and does not judge under 20 sets, as the
  insight already did; weekly volume's headline is a weekly average, over the
  same weeks as sessions per week; relative strength says when the weigh-in
  is over 30 days old; BMI's category follows the printed figure, with a note
  about muscle; a rate that prints as 0.0 is "No change".
- **Arabic:** one name for each form of the estimated 1RM, "الفترة" for the
  date range, "الجهد والراحة", and "+5.5 kg" no longer shows as "5.5 kg+".
- **Checked:** gates clean; `flutter test` 1,348 passed, 2 skipped; the page
  rendered in English and Arabic (dark, substitute font) and read through.
- **Seen on a phone the same day** (owner's SM-N970F, debug build, Arabic,
  light, real data of 13 workouts; evidence in
  `ironyx-phone-audit/2026-12-17-progress-review`, 01 to 21): the whole tab
  under 3 months, the top and the body card under 2 weeks, the balance
  insight's tap, and the volume and balance help. Nothing cut off. It showed
  one thing to explain: 12,614 kg a week beside "7 of 14 weeks", because the
  average starts at the first workout; the volume help now says so.
- **Not checked:** the two bugs on a phone (the owner's data does not set
  them off; tests cover both); English or dark on a phone; a native reader
  other than the owner.
- **Left as it is:** a lift's first session still counts as a record, as in
  history (the 1RM explainer says so now); weighted pull-ups count only the
  added weight in relative strength (explained, not changed).

**Every finding of the exercise review fixed, 2026-12-17.** Branch
`fix/exercise-review-2026-12-17`, on top of the branch of PR 20, uncommitted
when written. **Not in the 1.0.9+10 bundle.** All 339 exercises were read in
both languages; seed 28 -> 30 (29 was only on the owner's debug copy), same ids, names, step counts and pictures.

- **Wrong or unsafe steps rewritten in English and Arabic:** Single-Leg
  Dumbbell Calf Raise (it asked for a dumbbell that rolls), Cable Crunch,
  Hang Clean (no catch), Power Clean (breathing in mid-pull), Turkish Get-Up
  (order), Handstand Push-Ups, Suspended Row, Seated Barbell Wrist Curl,
  Chair Squat (never named the Smith machine), Rowing, One Leg Barbell Squat,
  Tire Flip, Box Jump, Rope Climb and others. Breathing corrected in six.
  "Switch sides" added where it was missing.
- **Arabic:** racking "أنزله عن الحامل" is now "ارفعه"; "أحزمة الرفع" for
  lifting straps; glutes are "الأرداف" in names, steps and the filter; about
  30 Arabic names reworded; breathing cues back in the newest exercises.
- **How the English edits are kept:** `scripts/exercise_text_en.py` gained
  `EDITS` (a correction inside a step; the build stops if the wrong text is
  no longer there) and `ADDED` (a sentence at the end of a step).
- **Tags** (tables in `build_exercise_seed.py`): difficulty of 13 exercises,
  equipment of 13, the one-sided flag, glutes on two squats. Eight arm
  exercises now count as push or pull like the rest of the arm work, so the
  push/pull balance of someone who logged them can move a little.
- **Full Body C** has the Goblet Squat (3 x 8-12) in place of the Front Squat,
  which the app marks advanced. `ProgramSeeder` version 2 swaps that one row
  in place. Deleting and re-inserting the programs, as before, would have
  brought back one the user deleted and failed at startup on the id of one
  they edited and renamed.
- **Tests:** `exercise_text_test.dart` (the corrected points, so a rebuild
  cannot lose them) and three for the program swap.
- **Checked:** gates clean; `flutter test` 1,336 passed, 2 skipped;
  `check_ar.py` OK; 47 exercises, most of the rewritten ones, compared with their
  pictures. That comparison showed Incline Bench Pull does use a barbell, so
  its steps were changed and its name and tag kept.
- **Seen on a phone the same day** (owner's SM-N970F, debug build, Arabic,
  light; evidence in `ironyx-phone-audit/2026-12-17-exercise-review`, 01 to
  21): the new glute names in search, seven changed exercises, and the owner's
  own edited Full Body, which the program swap left alone. It showed three
  things, fixed and seen again: steps 3 and 4 of the Single-Leg Dumbbell Calf
  Raise still rolled the dumbbell; ranges in Arabic steps read "90–60"
  (now through `ltrRanges`); "bodyweight" was shown twice on an exercise.
  Re-reading also fixed One Arm Dumbbell Bench Press (it never lay back) and
  Split Squat (no switch of legs).
- **Not checked:** the Goblet Squat swap on a phone (the owner's Full Body is
  their own version; tests cover the swap); English or dark; by a coach; by a
  native reader other than the owner.
- **Left as it is:** English names, because a user's history carries them.
  Cable Lateral Raise, Rear Delt Fly and Bulgarian Split Squat say in step 1
  which version they show. Stomach Vacuum and Plate Pinch still log reps, not
  time: the flag would hide reps already logged. Much of the English is still
  wordier than the Arabic. An old backup restores the old Full Body C.

**Fixes from the release-readiness review, version 1.0.10+11, 2026-12-17.**
Same branch, uncommitted when written. No bundle had been built then; 1.0.10+11
was built later the same day (entry above).

- **Privacy policy and contact** rows in Settings → About
  (`core/config/support_links.dart`). Play asks for the policy in the app as
  well as in the console. The address is shown, so it works with no mail app.
- **A server fault (HTTP 5xx) has its own message** in sign-in, account
  deletion and backup (`serverUnavailable`). Before, a token refresh the
  server failed read "Sign in first" in backup and "check your connection" in
  sign-in. The last-backup line now says what is wrong while it retries; it
  said "Checking…" for over a minute on the phone.
- **Version** 1.0.9+10 -> 1.0.10+11 (`pubspec.yaml`, `kAppVersion`), and
  `CHANGELOG.md`, with release notes in both languages. A test fails if the
  version being built has no entry.
- **1.0.9+10 archived** in `ironyx-releases/1.0.9+10` (bundle, checksum,
  symbols); it was only under `build/`.
- **Checked:** gates clean; `flutter test` 1,323 passed, 2 skipped; the real
  backup and auth services against a local server answering 526 and 500.
- **Seen on a phone the same day** (owner's SM-N970F, debug build 1.0.10,
  Arabic, light; evidence in `ironyx-phone-audit/2026-12-17-release-fixes`,
  01 to 06): version 1.0.10, the policy and contact rows with nothing cut
  off; the policy row opened the hosted page's address in Chrome; the
  last-backup line read normally. Data unchanged.
- **Not checked:** tapping "Contact us" (it opens a mail draft; the phone
  lists Gmail and Outlook for it), a real Supabase outage, English or dark.
  The Arabic is ours.
- **Left as it is:** no crash reporting (decision D2, the owner's); CI builds
  with Flutter 3.47.9 and this machine has 3.47.5; the lift chart's arrow
  follows the trend over the range, so it can point up beside a lower latest
  value.

**Release-readiness review, 2026-12-17: No-Go for production yet.** Review
only, no code changed. Blockers, in order:

1. *(Fixed the same day, entry above.)* No privacy policy link inside the app (Play's User Data policy asks for
   one in the app as well as in the console), and no support contact.
2. C4 is still open: sign-up, reset, restore and account deletion have not
   been run end to end against the live server.
3. The owner's phone still has 1.0.8 (9) from Play, though 1.0.9 (10) was
   uploaded on 2026-12-01. Check in Play Console that it is rolled out.
4. Everything since PR #19 is unreleased, most of it uncommitted, and still
   numbered 1.0.9+10 (now 1.0.10+11). It needs a commit, CI, a new version and a closed-test
   run. The live policy pages keep the old menu path until `main` has it.
5. `assets/branding/store-screenshots`: the welcome picture says "Ironyx",
   and the others show the October screens. No Arabic set.

Also found: 1.0.9+10's bundle and symbols exist only under `build/`, which
`flutter clean` deletes; no git tags; no crash reporting, and uncaught Dart
errors are marked handled, so Android vitals will not show them; a server
fault during backup reads as "Sign in first" (`AuthException` maps to
`notSignedIn`); a first production release cannot be staged.

- **Seen on the phone** (debug build of today's work, Arabic, light; evidence
  in `ironyx-phone-audit/2026-12-17-release-review`): the trend icon on a
  strength gain now slopes up, "40" is clear of the dot, and the credits row
  has its new wording.
- **Not checked:** Play Console, the Supabase dashboard, airplane mode, a
  release build of this code.

**Trend icons no longer flip in Arabic; chart labels clear of the dots,
2026-12-17.** Same branch, uncommitted when written. **Not in the 1.0.9+10
bundle.** Both were noticed on the phone the same day.

- Material flips `show_chart` and the `trending_*` icons in a right-to-left
  locale, but the app's charts run left to right in Arabic, so the icon on a
  strength gain sloped down and the one on a drop sloped up.
  `trendIconDirection` (`core/widgets/trend_icons.dart`) keeps them still in
  the five widgets that draw an icon given to them; other icons still flip.
- The first point of a line sits on the plot's edge, and in Arabic the axis
  labels end there too, so a record's dot covered "40". Value labels now end
  7 dp before the plot, on the line and the bar charts.
- **Checked:** gates clean; `flutter test` 1,315 passed, 2 skipped; new tests in
  `trend_icons_test.dart` (the label one seen failing without the gap); the
  Progress page looked at in rendered pictures, English and Arabic.
- **Not checked:** on a phone.

**The goal and the new wording seen on the owner's phone, 2026-12-17**
(Samsung SM-N970F, debug build of the uncommitted work installed with
`install -r`, Arabic, light, the owner's own data; evidence in
`ironyx-phone-audit/2026-12-17-goal-and-wording`, 01 to 18; those pictures
show the owner's email and personal details, so keep them out of the repo).

- **Seen and right:** the goal with its pencil on Home, its own labelled
  button in the accessibility tree; the sheet with seven choices and 3
  selected, closed with Back and nothing changed; "التدريب" and "جلسة" on
  Home, the Training tab and Progress; "أقصى وزن تقديري" on the lift chart;
  the consistency explainer; Push Press with its five new steps (seed 28 ran
  on real data); the welcome screen, personal details and its weight note,
  the backup card, the storage note and the exercise credits. No clipped
  text.
- **Changed after looking:** "مُتاحة للملكية العامة" in the credits row is now
  "ضمن الملكية العامة". Not reinstalled, so not seen.
- **Noticed (both fixed the same day, entry above):** in Arabic the chart icons mirror, so the one
  beside "رسوم بيانية تُظهر تقدّمك" and the one on a strength gain slope
  down; a chart's first dot can cover the axis label beside it ("40").
- **Noticed, the server:** sign-in refresh failed with error 526 (the
  server's certificate, as Cloudflare reports it) from 09:51 to about 09:55.
  Settings said "checking" for over a minute, then recovered.
- **Data changed during the pass, not by it:** Settings showed a cloud
  backup stamped 09:54, made elsewhere (every touch this phone logged that
  minute was the check's own scrolls and taps, and its server requests were
  failing). At 09:56:28 to 09:56:46 five touches by hand were logged, and
  Home then showed newer workouts: the owner's own restore (confirmed).
- **Not checked:** choosing a goal on the phone (it would change the owner's
  data), English, dark mode, TalkBack, the import dialogs, a notification
  with the renamed channels.

**The weekly session goal can be changed, 2026-12-17.** Same branch,
uncommitted when written. **Not in the 1.0.9+10 bundle.** The goal has been
stored since schema 9 and both Home and Progress read it, but no screen ever
set it (checked in the git history: never built, not removed), so it was 3
for everyone. Tapping the goal on Home's "This week" card now opens a sheet
with 1 to 7 sessions (`showSessionGoalSheet`). It is on Home, not in
Settings, because that is where the number is. Home and the adherence figure
follow at once; past weeks are measured against the new goal too, and the
sheet says so (no history of old goals is kept). There is no separate
"default" choice: 3 is one of the seven.

- **Also fixed:** a stored goal outside 1 to 7 (only an imported backup can
  hold one) was clamped on Home but not on Progress, where 0 made every week
  a hit. Both use `effectiveWeeklySessionTarget` now.
- **Checked:** gates clean; `flutter test` 1,310 passed, 2 skipped. New tests:
  saved and shown at once, personal details untouched, dismissing, a failed
  save, the 48 dp target and its own screen-reader button, Arabic on a
  sideways phone, the bounds. Both languages' layout looked at in rendered
  test pictures (light English, dark Arabic; the test font has no Arabic
  letters).
- **Not checked:** on a phone, or with TalkBack. The Arabic is ours.

**Every wording finding fixed, 2026-12-17.** Same branch
`fix/release-walk-2026-12-01`, uncommitted when written. **Not in the
1.0.9+10 bundle.** The owner asked for a review of all the app's text, then
"fix everything".

1. **Lines that were not true.** The XLSX import said every file "looks
   like it uses pounds" before opening it; it now asks and recommends
   neither unit. The welcome screen promised a rest timer with sound in the
   background: that is the Timer tab, and the line now describes it (the
   rest countdown inside a workout is a silent 60 seconds; **behaviour
   unchanged**). Three lines said an account keeps your details; it only
   allows an online backup. Personal details no longer claim to tailor the
   program. The exercise credit names the app's own exercises. "Training
   consistency is slipping" is now "You're training less than once a week",
   which is what the rule measures (its average is rounded down, so it
   cannot print 1.0). "X has been neglected" is now "X: far less volume than
   before". The consistency explainer said the weekly target comes from your
   profile; it points to Home's goal instead.
2. **Developer text off the screen:** the SQL instruction, the raw route
   and the raw profile-save error (that one now goes to `reportError`).
3. **Paths and counts:** "Data management" is "Settings → Data"; the import
   previews no longer say "1 workouts"; load errors all say "Couldn't";
   "Temporary, while the app is in testing" is gone from the backup card
   (ADR-8 still calls the feature a temporary exception).
4. **Arabic:** the program-import error gave Arabic column names the
   importer refuses; two ungrammatical sentences; est. 1RM is "أقصى وزن
   تقديري" in short labels; a workout is "جلسة" wherever it could be read
   as an exercise, and the tab is "التدريب"; the explainers that still read
   as translations.
5. **Android notification channels** are named in the app's language, and
   phones that already have the English names get renamed at the next timer
   alert. `channelAction: update` was not used: in plugin 17.2.4 it skips
   creating a missing channel, which would drop the alert.
6. **English exercise steps** (seed 27 -> 28, text only, every id kept):
   558 steps edited through the new `scripts/exercise_text_en.py`, which the
   seed builder imports. The stock closers became the cue the Arabic step
   already had; the squat and lunge steps follow the owner's 2026-11-30
   knees rule, and the Arabic barbell lunge and dumbbell rear lunge, missed
   then, do too. Push Press, Side Plank and One-Arm Kettlebell Swings had no
   steps; ours are in both languages.
7. **Privacy policy, deletion page, store listing:** menu paths, the Arabic
   confirmation word, the Arabic backup button's name, and the rest-timer
   claim.

- **Checked:** gates clean; `flutter test` 1,303 passed, 2 skipped; licence
  check 339 exercises, 678 images; `check_ar.py --arb` OK; the seed diff is
  step text and the version only. New tests: the English step text, the
  column names in the import error, no SQL on screen, "Est." on both short
  1RM labels, plurals, the unit question, the channel names (and that a
  failure to name one never drops the alert), a failed profile save, an
  unknown route, no empty "Instructions" heading.
- **Not checked:** nothing seen on a phone, in either language or theme.
  The new Arabic and the three new exercises' steps are ours, from general
  coaching knowledge with no source, and no native speaker or coach has
  read them. The English steps are edited, not rewritten: wordy passages
  from the source remain. Play Console may still hold the old listing text.
- **Was open here:** the weekly session goal was always 3, with no screen to
  set it. Built the same day; see the entry above.

**Single-Leg Hack Squat pictures, 2026-12-02.** Same branch. **Not in
the 1.0.9+10 bundle.** The owner supplied a ChatGPT infographic (two
frames, start and bottom, with a title, captions, muscle callouts, a
green arrow, form cues and a legend). Kept unmodified as
`docs/asset-sources/single-leg-hack-squat.png` (SHA-256 and the tool, by
the owner's statement since the pasted copy has no metadata, in
`ASSETS-LICENSE.md`). `scripts/prepare_owner_images.py` gains what this
kind of image needs: per-frame crops, erasing by measured shape, erasing
the arrow by colour, refilling the two callouts that sat on the machine
rails along the rails (plain inpainting left the rails ending in a square
smudge), and padding with the frame's smoothed edge colour (repeating the
edge pixels drew streaks). The six existing pictures come out byte for
byte the same. The colour shading on the muscles stays, as on the other
originals. Step 4 now says to press through the middle of the foot with
the heel down, matching the picture's cue (owner's choice; English and
Arabic). Seed 26 -> 27; the test of the originals' pictures now covers it.

- **Checked:** gates clean; `flutter test` 1,284 passed, 2 skipped;
  licence check 339 exercises, 678 images; `check_ar.py` OK. Both frames
  looked at at the size and 16:9 crop the app uses: no text, callout or
  arrow left; head and feet inside the box.
- **Seen on a phone the same day** (owner's Samsung SM-N970F, debug copy
  of 6bad95c installed with `install -r`, Arabic, light, the owner's own
  data; same evidence folder, 05 to 10): seed 27 ran on real data; the
  Library row shows the picture as its thumbnail; the sheet shows the
  start and the end picture, whole figure inside the box, no text left,
  announced as "وضعية البداية" and "وضعية النهاية"; step 4 reads the new
  mid-foot cue. Read only: nothing logged or changed.
- **Not checked:** English and dark mode on the phone, the zoomed
  picture view. The shoes carry a brand
  logo as the tool drew them; left as is (owner's decision, 2026-12-02). The muscle shading marks the
  glutes as primary, where the catalogue has them secondary (the legend
  that said so is cropped out). ChatGPT's terms remain open, as for the
  other originals.

**Single-Leg Hack Squat added, 2026-12-02.** Owner's request; same
branch `fix/release-walk-2026-12-01`. **Not in the 1.0.9+10 bundle.**
free-exercise-db has no single-leg hack squat, so it is the fourth
exercise written for the app (`ORIGINALS` in the seed builder): machine,
knee-dominant, legs primary, glutes and calves secondary, one-sided, five
steps of our own English and Arabic ("سكوات هاك بساق واحدة"), aliases
"One-Leg Hack Squat" and "Unilateral Hack Squat". **No pictures** at
first: it showed the no-picture fallback. (Pictures added later the same
day, seed 27; see the entry above.) It is a separate exercise, not an
alias of Hack Squat, because one leg moves far less weight and sharing a
row would drag down the two-leg PRs and 1RM trend. Seed 25 -> 26, ex_349,
every existing id kept (builder run with `--reuse-images`; the seed diff
is the one new entry and the version).

- **Checked:** gates clean; `flutter test` 1,284 passed, 2 skipped; a new
  catalogue test: the name and both aliases resolve to the new exercise,
  "Hack Squat" still resolves to the two-leg one, it is one-sided, and
  Library search for "hack squat" finds both. Licence check: 339
  exercises, 676 images. `check_ar.py` flags the slug list of
  `exercise_instructions_ar_10.dart` against HEAD, which is the intended
  addition; the test comparing the Arabic files with the seed passes.
- **Seen on a phone the same day** (owner's Samsung SM-N970F, debug copy
  of 54d26dd installed over the old one with `install -r`, Arabic, light,
  the owner's own data; evidence in
  `ironyx-phone-audit/2026-12-02-single-leg-hack-squat`, 01 to 04): seed
  26 ran on real data; Library search "hack" shows three exercises, the
  new "سكوات هاك بساق واحدة" with the machine placeholder; its sheet shows
  the legs, glutes/calves and machine tags, knee-dominant, and all five
  Arabic steps without clipping. Read only: nothing logged or changed.
- **Not checked:** English on the phone, logging a set on it; the Arabic
  has not been read by a native speaker. The last step's cue (lock the safety handles before
  switching legs) and "use a much lighter load" are our own coaching
  advice, not from a source.

**Fixes from the release walk, 2026-12-01.** Branch
`fix/release-walk-2026-12-01`, on top of the docs for the 1.0.9 upload.
The owner said "fix all one by one" for the five things the walk found
(entry below). Four fixed, one was not a bug. **Not in the 1.0.9+10
bundle**; they need a new release.

1. **Settings storage note** (`settingsStorageNote`, en and ar): "never
   leaves this device unless you export it yourself" sat under a cloud
   backup card that uploads it. Now "stays on this device. It leaves only
   when you export it or back it up to your account yourself". (The
   Arabic already named the backup but not the export; both now name
   both.)
2. **About shows the version**: a Version row with `kAppVersion` (new
   string `settingsVersionTitle`, en/ar). It was only inside the licences
   page.
3. **Keyboard came back** after closing an exercise sheet opened from the
   Library search: the modal route handed focus back to the field.
   `showExerciseDetailSheet` now drops focus first, for every screen that
   opens it. Test written first and seen failing.
4. **A balance insight** (`InsightKind.balanceOff`): when push/pull or
   upper/lower is outside its band, an actionable insight names the side
   ahead and the sets ("More pushing than pulling · 82 sets to 58"), and
   opens the balance card. Needs 20 sets across the ratio (about one
   session; reasoned, not measured) and a side to divide by, as the card
   does. The bands moved to `progress/domain/balance_bands.dart` so card
   and insight share them. **Found on the way:** 4 sets to 3 is 1.333,
   which the card printed as "1.33" beside "outside reference band" for
   a band ending at 1.33. Both now judge the ratio as printed (two
   decimals). Strings en/ar; the Arabic ("تدفع أكثر مما تسحب") is mine,
   not read by a native speaker.
5. **Catalogue tags.** "Ab Wheel Rollout" (ex_040) was upstream's
   "Barbell Ab Rollout - On Knees": photos, steps and equipment all a
   barbell, only the name said wheel. Renamed **Kneeling Barbell
   Rollout** (Arabic "دحرجة البار على الركبتين"), same id, photos and
   video link, so logged sets stay on it; "Ab Wheel Rollout" and "Ab
   Wheel" are now aliases of "Ab Roller", the real wheel. The seed builder
   gained `RENAMED` (new name -> old) because it keeps ids by display name
   and a plain rename would have minted a new id. Seed 24 -> 25. The
   video link was chosen for the old name and is not re-checked.
   **"Alternate Hammer Curl" as horizontal pull is not a bug:** every
   biceps curl is filed as horizontal pull on purpose, so curls count as
   pull sets in the balance. **Left for the owner:** batch 3 (2026-08-26)
   filed its curls, dips, raises and triceps work as "other", so those 12
   or so count on neither side, unlike the same movements elsewhere; the
   entry of 2026-11-30 already lists "other" as a known limit.

- **Checked:** gates clean; `flutter test` 1,283 passed, 2 skipped; new
  tests for each fix (Settings, Library focus, seven balance-insight unit
  cases and a tap-through widget test, the rename). `check_ar.py` flags
  ex_040's slug change against HEAD, which is the intended rename; the
  catalogue test that compares the Arabic files with the seed passes.
  **Seen on a phone the same day** (owner's Samsung SM-N970F, debug copy
  of e5d634a installed over the old one with `install -r`, Arabic, light,
  signed in, the owner's own data; evidence in
  `ironyx-phone-audit/2026-12-01-fixes`, 01 to 08): (1) the new storage
  note and (2) the Version row reading 1.0.9 in Settings; (3) after
  searching, opening a result and closing it with Back, the keyboard
  stayed down and the search was kept; (5) seed 25 ran on real data:
  "ab wheel" finds only the Ab Roller, "kneeling barbell" finds "دحرجة
  البار على الركبتين" with the barbell tag and kneeling photos; (4) the
  owner's data fires the new insight, "تدفع أكثر مما تسحب · 82 مجموعة
  مقابل 58", and a tap lands on the balance card showing 1.41, 82 / 58.
  Read only: nothing logged, edited or deleted. **Not checked:** English
  on the phone; the Arabic of the new strings by a native speaker beyond
  the owner seeing this pass; iOS.
- Commits: one per fix, the docs here in the last one (fixes 1 to 4 went
  in without their docs; this entry covers them).

**Release 1.0.9+10 uploaded to Play, 2026-12-01.** The owner reported
that the new release is uploaded in Play Console, after merging PR #18
(`main` 7b0f6e3). The bundle is the one built on 2026-11-30
(`build/release/ironyx-1.0.9+10.aab`, SHA-256 `459e93d7 … 1e83732b`, entry
below); release notes in English and Arabic were drafted for it the same
day (four lines: Progress taps, balance in sets and the trend threshold,
34 barbell exercises, the rewritten Arabic). No code changed; docs only.

- **Reported by the owner, not seen by me:** the upload itself, which
  track it went to (expected: "Closed testing - Alpha"), whether it is
  rolled out or still in Google's review, and which release notes were
  pasted.
- **Still open, owner:** re-run `docs/cloud_backup_setup.sql` in the
  Supabase SQL editor and run its check queries; check the Auth settings
  in the dashboard; keep at least 12 testers opted in and using the app
  until the "Apply for production" button returns (about 2026-12-06).
- **Still open, dev (each needs the owner's go-ahead):** a walk through
  the release build once Play delivers 1.0.9 to the phone; store
  screenshots and feature graphic (S1, S2); an end-to-end accounts test
  against the real Supabase project.

**Release build 1.0.9 (10) walked through on a second phone, 2026-12-01.**
The owner connected a Huawei LMR-LX9 (Android 12 base, 1276x2848,
English, dark, week starting Saturday) with "latest version installed, go
through it". It has only the release copy `com.soshe90.ironyx` 1.0.9 (10)
(installer `com.gbox.android`), signed in, with 11 real workouts. Read-only
pass through `adb`: nothing was started, logged, edited or deleted, and
nothing in Settings was tapped. Evidence: 30 screenshots in
`ironyx-phone-audit/2026-12-01-huawei-release`.

- **Seen working in the release build:** all five tabs; a workout's detail
  page; Library shows 338 exercises, the new Clean-Grip Front Squat opens
  with photos and steps; the Progress insight tap scrolls to Strength and
  a tap on a lift selects it in the chart (PR #14); the balance card shows
  sets and its own bands; accounts are compiled in (signed in, last cloud
  backup 30 Nov 2026 at 3:35 PM, 261 KB).
- **Figures re-added by hand from the screen, all agree:** est. 1RM of two
  top sets (50 kg x 8 = 63, 27.5 kg x 10 = 37, +16% on 32); the five
  strength changes; push/pull 82/58 = 1.41 and upper/lower 140/87 = 1.61;
  muscle shares sum to the 76,646 kg total and to 100%; training days sum
  to 11; 14 weeks in the 3-month range.
- **Found** (fixed the same day, see the next entry): (1) the Settings footer, "Your
  training data never leaves this device unless you export it yourself"
  (`settingsStorageNote`), is shown unconditionally, also to a signed-in
  user who has uploaded a cloud backup; the Data heading says "stores
  everything on this device" likewise. (2) The About heading promises
  "Version", but the version number only appears inside the licences
  page. (3) Closing an exercise sheet opened from a search puts the
  keyboard back up. (4) Push/pull reads "outside reference band" (1.41)
  but no insight says so: the only balance insight is the neglected-muscle
  one. (5) Catalogue data: "Ab Wheel Rollout" is tagged Barbell and
  "Alternate Hammer Curl" has the pattern Horizontal pull.
- **Not checked:** Arabic and light mode on this phone; starting a
  workout or a timer (sound, notifications, lock screen); backup and
  restore; TalkBack gestures (labels were read from the accessibility
  tree only). One slip of mine: an extra Back press closed the app to the
  launcher; I reopened it, no data involved.

**Project skills, a Supabase review, and release 1.0.9+10, 2026-11-30.**
Branch `chore/skills-security-release-2026-11-30`, on `main` after PRs
#14 to #17. The owner asked to "apply all recommendations" from a look at
the skills catalogue at collectivebrain.de.

- **Two project skills, now in git** (`.claude/skills/`; `.gitignore` now
  ignores `.claude/*` except `skills/`, so `settings.local.json` stays
  local): `arabic-writing` (the style, the phrases to avoid, the glossary,
  the constraints the tests enforce, and `scripts/check_ar.py`, which
  checks every exercise file's slugs and step counts and counts the
  phrases) and `phone-check` (approval per pass, build and install of the
  debug copy only, what never to touch, tap coordinates, and
  `scripts/ph.sh`, which refuses to act unless the debug app is in front
  and refuses taps while the keyboard is up). Both pass skill-creator's
  validator. Not tested with evaluation runs: one needs the phone, the
  other is judged by ear.
- **Supabase security review** of the cloud backup, done by reading, not
  by installing a third-party skill. `docs/cloud_backup_setup.sql`: RLS on,
  one policy for `authenticated` with both `using` and `with check` on
  `auth.uid() = user_id`, a 5 MiB size cap, and `delete_my_account()`
  as security definer with an empty search path and execute revoked from
  anon. The client (`supabase_cloud_backup_service.dart`): writes and
  reads under the expected user id only (`ensureSameAccount`), unpacks off
  the UI isolate with a cap against gzip bombs, has timeouts, and maps
  every error. **No vulnerability found.** Added, as defence in depth:
  `revoke all on table public.backups from anon;` plus a query to confirm
  it. **Owner:** re-run `docs/cloud_backup_setup.sql` in the Supabase SQL
  editor (idempotent) and run the three check queries at its end.
  **Not checked:** the live database (I cannot see the Supabase project),
  and the Auth settings in the dashboard (email confirmation, leaked
  password protection, rate limits).
- **The other recommended skills** (Anthropic's Design Critique,
  Accessibility Review and UX Copy) are not installed: the `claude` CLI is
  not on this machine's PATH, so plugins can only be added from inside
  Claude Code (`/plugin`).
- **Release 1.0.9+10:** `pubspec.yaml` and `kAppVersion` bumped. Signed
  AAB built with `scripts/build_android.sh bundle`:
  `build/release/ironyx-1.0.9+10.aab`, 95,680,704 bytes, SHA-256
  `459e93d7f4fff66c41ddd0030bc7e9608a31d5578e460865bf433e2a1e83732b`,
  signed by the upload key (CN=FitTrack, SHA-256 57:08:11:C8 … 7D:90, the
  same as earlier releases), every native library stripped, symbols in
  `build/symbols/1.0.9+10`. It contains everything merged on 2026-11-30:
  the Progress review, the Arabic range and formula fixes, 34 barbell
  exercises, and the rewritten Arabic catalogue. **Owner:** upload it to
  the closed track with release notes, which is also the "update
  mid-window" Google's refusal asks for (entry of 2026-11-22).
  (Done 2026-12-01, see the entry above.)
- **Checked:** gates clean; `flutter test` 1,272 passed, 2 skipped; the
  release build's own stripped-library check passed. **Not checked:** the
  release build on a phone (the debug build of the same code was walked
  through on 2026-11-30); iOS.

**Arabic exercise catalogue rewritten as plain coaching Arabic,
2026-11-30.** Branch `l10n/arabic-catalogue-2026-11-30` (on top of PR
#16). The owner approved the style of the 34 new exercises on the phone
and asked for the older 304 to be done the same way.

- **What:** every instruction step of the older catalogue (files
  `exercise_instructions_ar_1` to `_10`, 304 exercises, 1,382 steps)
  rewritten in the style of `_ar_11`: short imperative steps, the words
  lifters use, breathing mentioned once per exercise. Across all eleven
  files the stock phrases of the old version went: "هذه هي وضعية
  البداية" 91 -> 0, "وضعية البداية" 401 -> 0, "نصيحة:" 152 -> 0, "يجب
  أن" 186 -> 0, "اعصر" 31 -> 0, "مع/أثناء الزفير والشهيق" 192 -> 0,
  "بالعدد الموصى به / المحدد" 58 -> 0, "العضلة ذات الرأسين / ثلاثية
  الرؤوس" 25 -> 0 (now البايسبس / الترايسبس), "قدر الإمكان" 20 -> 0. (The
  one or two left are in the files' doc comments, which quote them.)
  Imperial units are metric now (inches, feet, pounds, mph).
- **Forced last steps:** where the English ends with "repeat for the
  recommended reps" the step must stay (the tests match step counts to
  the English), so each now carries a short form cue for that exercise,
  or "switch sides, same reps" on one-sided ones. **These cues are not
  in the English source**; they are conservative (no swinging, lighten
  the weight, keep the back on the pad, re-rack before stepping out).
- **Knees past the toes, softened (owner's decision, 2026-11-30):** the
  English's "knees must not pass the toes" was in eleven squat and lunge
  steps. Each now says to point the knees the same way as the toes, and
  that going a little past them is fine while the heels stay down and
  nothing hurts; the lunge says to take a step long enough to keep the
  front heel down.
- **Source oddities kept as the English has them:** a 90 cm hand spacing on two push-ups; an
  inhale while lifting on the reverse crunch; the cross-body crunch's
  left knee to left shoulder. A few contradictions in the English were
  resolved by reading the move (Russian twist starts seated; the Cuban
  press's 180 degrees became a half circle; the narrow-stance squat's
  note pointing to a missing "stances section" was dropped, elsewhere it
  became "you can choose a narrower or wider stance").
- **17 older names fixed** in `exercise_catalogue_ar.dart` (literal or
  inconsistent): trap bar deadlift "بار شبه المنحرف" -> "البار السداسي",
  weighted pull-up "سحب عالٍ" -> "العقلة", jackknife sit-up, good morning
  off pins, two deficit/stiff-leg deadlifts, six squats "قرفصاء" ->
  "سكوات", wide-grip bench press, dumbbell floor press, two dips, incline
  bench pull. Terms aligned: dips are "المتوازي" (not "الغطس"), the
  preacher bench "مقعد البايسبس" (not "مقعد الواعظ").
- **How:** seven agents in parallel, one or two files each, from one
  written brief, glossary and checker (keys, order, step counts, blank
  steps, stock-phrase counts); file 10 and the names by me; then my own
  read of samples from every file and the term fixes above. One test
  pins the lean-in raise's "أمِل جسمك بعيدًا عنه" (a past bug said to
  lean toward the post); the rewrite keeps that phrase.
- **Checked:** gates clean; `flutter test` 1,272 passed, 2 skipped.
- **Phone walk (owner approved; debug copy, signed in, Arabic, light):**
  Home, Workouts (list and a workout's detail), Library (338 exercises),
  Timer and Progress all read correctly, and the owner's data is intact.
  The bench press sheet (opened from inside a workout) and the back
  squat sheet show the new text, the squat with the softened knees line.
  Found and fixed: Home's Est. 1RM tile title was cut off in Arabic
  ("الوزن التقديري لأقصى تكرار…"); it is now "أقصى تكرار تقديري" and
  fits (seen). Evidence:
  `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-30-progress`
  (90 to 107).
- **Not checked:** read by a native speaker (beyond the owner's look at
  the first 34); every exercise one by one on the phone; Settings and
  the active-workout screen on this pass.
- **Bundle:** not in a release.

**34 barbell exercises added, 2026-11-30.** Same branch
(`progress/review-2026-11-30`), owner's choice of a curated set from the
115 barbell exercises in free-exercise-db that the app did not ship.

- **What:** the catalogue is 338 exercises (seed version 23 -> 24, ids
  `ex_315` to `ex_348`; all 304 existing ids kept). Olympic lifts (power
  clean, hang clean, clean, clean pull, power snatch, snatch, clean and
  jerk, clean and press, split jerk), powerlifting accessories (floor,
  pin and board press, guillotine press, deficit deadlift, seated good
  morning, speed box squat), barbell hack squat, side split squat,
  clean-grip front squat, two long-bar rows, bench mid row, bent-arm
  pullover, behind-the-neck press, front raise, behind-the-back shrug,
  two curls, reverse preacher curl, three triceps extensions, side bend,
  rollout from bench. Band and chain variants and near-duplicates were
  left out. Picks are in `CURATION` in `scripts/build_exercise_seed.py`
  (run with `--reuse-images`, so only the 68 new images were fetched;
  2.6 MB). The seed version was set back to 24 by hand after a second
  run of the builder bumped it to 25.
- **Movement patterns** follow the nearest exercise already in the
  catalogue, so the balance card counts them like their relatives. The
  clean and jerk and the clean and press are "other" (whole body, on
  neither side); the cleans and snatches are hip-dominant.
- **Builder fix:** blank upstream instruction steps are dropped (the
  Clean had an empty step 2, which would show as a blank line).
- **Arabic:** names in `exercise_catalogue_ar.dart` and instructions in
  the new `exercise_instructions_ar_11.dart`, written by me and **not
  reviewed by a native speaker**. Olympic lift names are transliterated
  ("باور كلين", "الخطف (سناتش)", "الكلين والنتر"), as existing names
  like "سكوات هاك" are. Two departures from the English, both mine: the
  two-arm long-bar row's step 3 drops upstream's "put your other hand
  on your knee" (both hands hold the bar), and its plate sizes are given
  in kilograms.
- **Arabic rewritten the same day, at the owner's request ("looks like
  an AI translator").** The first version followed the English line by
  line. The rewrite uses short imperative steps and the words lifters
  use, and drops the stock phrases of a literal translation: in the 34
  exercises "هذه هي وضعية البداية" went from 27 to 0, "نصيحة:" from 18
  to 0, "يجب أن" from 33 to 0, "مع الزفير / الشهيق" from 27 to 0, and
  "كرّر ... بالعدد الموصى به من التكرارات" became "كرّر للعدد المطلوب".
  Names now use the Arabic weightlifting terms: الخطف for the snatch,
  النتر for the clean and jerk ("النتر (كلين وجيرك)"), الجيرك for the
  jerk. Today's balance explainer was rewritten in the same style.
  **Still not reviewed by a native speaker.** **Not changed:** the
  older 304 exercises, which have the same patterns ("هذه هي وضعية
  البداية" 91 times, "نصيحة:" 151, "يجب أن" 185); that is a separate
  pass if the owner wants it.
- **Second pass, the same day, after the owner pointed to the humanizer
  skill (github.com/blader/humanizer).** It is written for English; its
  one rule stated for every language is the "not X but Y" formula, and
  the rest were mapped to Arabic. Changed: the stock last step "كرّر
  للعدد المطلوب" (15 exercises, a repeated closer) became a cue proper
  to each exercise (a safety note on the guillotine press, "if you have
  to swing, lighten the weight" on the curls, and so on), because the
  tests need the step count to match the English; breathing kept once
  per exercise instead of on 37 steps; "تمامًا" 10 -> 3; the "(شرَغ)"
  gloss removed; in the balance explainer, the "X, not Y" sentence and
  the staged "المهم أن" line rewritten as plain statements. **The new
  last-step cues are mine, not in the English source.** Still not read
  by a native speaker.
- **Known upstream gaps, left as they are:** the Hang Clean's three
  steps skip the catch; the Speed Box Squat's steps assume bands on the
  bar.
- **Checked:** gates clean; `flutter test` 1,272 passed, 2 skipped; the
  licence check counts 338 exercises and 676 images; the Arabic
  catalogue tests check every new name and step count.
- **Phone (owner approved; debug copy, signed in, Arabic, light):** the
  build installed over the existing copy and the reseed kept the
  owner's data (the week card read the same 10,544 kg as before).
  Searching the Library for "clean" lists seven exercises, the new ones
  with their Arabic names and both pictures; the Clean's detail sheet
  shows five Arabic steps, no blank one. Evidence:
  `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-30-progress`
  (70 to 77).
- **Not checked:** the other 33 detail sheets one by one on the device
  (the catalogue tests check every name and step count); a fresh
  install.
- **Merge:** PR #14 was merged into `main` at 06:48 UTC on 2026-11-30,
  before this and the two Arabic commits were pushed, so it holds the
  Progress work only up to `bf7a55a`. These commits go to `main` in a
  follow-up pull request.
- **Bundle:** not in a release.

**Progress tab: figures re-checked, taps added, balance by sets,
2026-11-30.** Branch `progress/review-2026-11-30`, one commit after the
Play-refusal docs (`35fa586`), pull request to `main`. Every figure on
the Progress tab was read from the query to the text on the card.

- **Four things were wrong and are fixed, each with a test that failed
  first:**
  - *Volume trend insight.* It compared the sum of the earlier half of
    the weeks with the sum of the later half. With an odd number of
    weeks the later half has one more, so 100 a week falling to 70 a
    week over five weeks (200 against 210) was no drop at all. It now
    compares averages per week (`buildProgressInsights`).
  - *Neglected muscle insight.* With nothing trained in the range every
    group is under a tenth of what it was, and the largest was named: a
    month off read "Legs has been neglected". It now needs something
    trained in the range; a break is the consistency and volume rules'
    to report.
  - *"kg/month" on the lift chart.* It was quoted from any two sessions,
    so 2.5 kg more three days later read as about +25 kg/month, and the
    arrow beside it came from the first and latest session alone, so it
    could point down next to a rising rate. The rate now needs 4
    sessions over 14 days (`LinearTrend.isReliable`, `minTrendSessions`,
    `minTrendSpanDays`; reasoned, not measured), otherwise the caption
    says where the estimate started; the arrow follows the rate as
    printed.
  - *Where a weekly series ends.* `WorkoutDao._fillWeekGaps` read the
    device clock while every figure built on the series read the app's
    clock. On a phone the two agree, so no user saw a wrong number, but
    `progress_live_providers_test.dart` ("adherence after a break") has
    a fixed clock of 2026-11-10 and **has been failing on every run
    since the week of 2026-11-16** (4 weeks expected, 7 counted today).
    `watchWeeklyVolume` and `watchWorkoutFrequency` now take `now` from
    the caller (Progress and Home pass the app's clock).
- **Checked and found right (read, and the existing tests pass):**
  strength change, PR dots and the PR count, weekly volume and the hero
  total (stored totals and the per-set sums use the same
  `setVolumeKg` rule), muscle shares (all 304 seeded exercises have
  exactly one primary muscle, so nothing is counted twice), rep ranges,
  training days, streaks and adherence, sessions per week, effort and
  rest averages, relative strength, BMI.
- **Balance now counts working sets, not kilograms (owner's decision,
  2026-11-30).** As kilograms a set without external load weighed
  nothing, so pull-ups, dips and assisted work added nothing to their
  side. `watchBalanceRatios` counts completed working sets with reps;
  `BalanceRatios` holds `pushSets`, `pullSets`, `lowerSets` (upper is
  push plus pull). Each line shows the sets it divides ("12 sets / 9
  sets") and its own reference band. Push/pull keeps 0.75 to 1.33.
  **Upper/lower has a new band, 1.00 to 2.00, which I chose:** the upper
  body is two kinds of movement against one, so an upper/lower split
  gives 1.0 and push/pull/legs gives 2.0, and under the old band the
  most common split would have read "outside reference band". Reasoned
  from how those splits divide their sets, not measured; the owner has
  not confirmed it. The explainer says all this in English and Arabic
  (the Arabic is mine and has not been read by a native speaker).
- **Known limits, left as they are (owner's call if they matter):** the
  63 seeded exercises with pattern "other" (mostly core, plus some
  isolation work), rotation and carries are on neither side of the
  balance; "PRs" in the hero counts workouts that set a record, and a
  lift's first session is a record; the strength insight picks the
  biggest mover, which is usually a "since your first session"
  comparison.
- **Taps:** an insight is now a button that scrolls to the section it is
  about (its caption already said "See Strength"; a neglected group goes
  to the balance card). A strength-change row is a button that shows
  that lift in the chart below and scrolls to it. Both carry a chevron
  and reach a screen reader as buttons. No new strings for the taps.
- **Tests:** `flutter test` 1,257 passed, 2 skipped, 0 failed at the
  first commit and 1,272 after the Arabic changes below (was 1,229
  on 2026-11-15); `dart format`, `flutter analyze --fatal-infos
  --fatal-warnings` and the asset-licence check clean. New:
  `test/widget/progress_interaction_test.dart` (9), and cases in
  `progress_insights_test.dart`, `strength_analytics_test.dart`,
  `progress_week_start_test.dart` and `progress_analytics_dao_test.dart`.
- **Phone, 2026-11-30 (owner approved; SM-N970F, debug copy, English,
  dark):** the debug copy had no data, so one test workout was logged in
  it through the app (pull-up 0 kg x 8, bench 60 kg x 5). It is gone
  again: the owner then signed in and the restore replaced it (the
  Workouts list ends at 29 Nov). Seen: the strength row has its chevron, and tapping it
  scrolled the lift chart to the top, switched it back from Volume to
  Est. 1RM and lit the Strength tab; the balance card reads push/pull
  1.00, "balanced · 1 set / 1 set" (the bodyweight set counts), and
  upper/lower "Insufficient data · 2 sets / 0 sets" with its 1.00–2.00
  band. Evidence:
  `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-30-progress`.
- **Phone, second pass on the owner's real data (signed in; 17 workouts
  in the last 90 days; owner approved):** the insight ("Barbell Bench
  Press is up 485%") has its chevron and tapping it went to the
  Strength chapter. Tapping the Deadlift row put Deadlift in the chart:
  2 sessions in the period, so the caption reads "From 108 kg over 2
  sessions in this period" with a flat badge and no rate. The bench
  chart, 8 sessions from 2 Sep to 29 Nov, reads "+17.2 kg/month" with
  an up arrow, which fits its rise from about 28 kg to 78 kg. Balance:
  push/pull 1.42 (139 sets / 98 sets), outside its band; upper/lower
  1.84 (237 sets / 129 sets), balanced; both divisions checked by hand.
  The balance explainer shows the new English text.
- **Seen and left alone:** "up 485%" is the bench's best in the range
  (78 kg) against its best before it (about 13 kg, one early light
  session). The figure is what the rule gives, but it reads oddly; a cap
  or a different comparison is the owner's call.
- **Phone, third pass (owner approved; the owner had switched the debug
  copy to Arabic and light):**
  - *Arabic and light:* the insight and the strength rows show their
    chevrons mirrored, nothing overflows, tapping the insight went to
    the Strength chapter, and the balance card reads right to left with
    its gauge mirrored (push/pull 1.41, 82 sets / 58 sets, outside its
    band; upper/lower 1.94, 140 sets / 72 sets, balanced; both divisions
    checked by hand).
  - *Screen reader, from the accessibility tree
    (`uiautomator dump`), not TalkBack:* each strength row and each
    insight is a Button with a tap action and its whole sentence as the
    label; each balance line is one label with the ratio, the status,
    the sets and the band.
  - *Balance insight:* **not checked on the device.** No "neglected"
    insight fires on the owner's data under 2 weeks, 1 month, 3 months
    or 1 year, and making one fire would mean writing invented workouts
    into a signed-in copy. It stays covered by the widget test; its
    scroll is the same code path as the strength row's, which was seen.
  - *My mistake:* this pass began with two taps at remembered
    coordinates without a screenshot first. The app was on its Settings
    screen, and the taps landed on the units caption and the "last
    backup" line, between "Create backup now" and "Restore from my
    account". No dialog opened and the last backup is still dated
    29 Nov 2:06 PM.
  - *Explained:* the data in the debug copy changed between the second
    pass (09:42: 17 workouts in 3 months, weeks from Monday) and this
    one (09:47: 10 workouts in 3 months, weeks from Saturday). The owner
    confirmed it was their own doing: a restore from their account,
    then a change of week start, and they deleted the entries they had
    made only to try the app. Not the two taps.
- **Numeric ranges in Arabic now read left to right (owner's decision,
  2026-11-30).** In Arabic a range printed with its ends swapped to the
  eye ("1.33–0.75" on the balance card, and "5–1" on the rep-range
  card, which was already so). `UnitFormatters.ltrRanges` wraps each
  range in a left-to-right isolate when the locale is right to left,
  and is applied where the six Arabic strings that hold a range are
  shown: the balance band, the two rep-range labels, the RPE field's
  "(1–10)", and every text of the explainer sheet (so the rep-range and
  balance explainers). English is unchanged, byte for byte. It is done
  in Dart and not in `app_ar.arb`: `gen-l10n` writes the isolates into
  the generated Dart as raw characters, which the analyzer refuses
  (tried first; 22 warnings). **Limit:** a new Arabic string with a
  range has to be passed through `ltrRanges` by whoever shows it;
  nothing enforces that.
  **Seen on the phone (owner approved, Arabic, light):** the balance
  bands read "0.75–1.33" and "1.00–2.00", and the rep-range labels
  "1–5" and "6–12".
- **The explainer's formula card now reads right to left in Arabic
  (found on that pass).** Since August it was laid out strictly left to
  right, one word at a time, so that `1RM = الوزن × …` kept its order.
  On the phone that read every Arabic formula wrongly: two-word phrases
  came out with their words swapped ("مجموعات ÷ الدفع مجموعات"), the
  rep-range list read from its last item, and each "←" in the Arabic
  examples (written for right-to-left reading) pointed away from the
  result. Each line is now one right-to-left paragraph in a
  right-to-left locale, with its Latin and number runs ("80 kg × 8",
  "1RM", "101 kg") held left to right and the arrows left outside them
  (`rtlFormulaLine` in `metric_explainer.dart`). English is unchanged.
  The August test that asserted left-to-right order under Arabic was
  rewritten to assert right-to-left reading order, by where each piece
  lands on screen; new unit tests cover every Arabic formula and
  example the app ships. Seen on the phone: the 1RM, balance and
  rep-range explainers. **Not seen:** the relative-strength, volume and
  RPE explainers (covered by the unit tests only). `flutter test`:
  1,272 passed, 2 skipped.
- **Not checked:** real TalkBack gestures and focus order; a balance
  insight on the device. The golden review pictures were not refreshed.
  The widget tests for the caption were not run against the old code;
  the unit tests under them were, and failed.
- **Bundle:** not in a release. The last bundle is still 1.0.8+9.

**Production access refused, 2026-11-22.** Docs only, no code changed;
branch `docs/play-refusal-2026-11-22`. Everything here is from the
owner's Play Console message and three screenshots of today; I cannot
see Play Console myself.

- **What happened:** the owner applied for production access after the
  first 14 days. Google reviewed it today at 18:21 and answered "More
  testing required to access Google Play production". The reasons it
  lists are generic: testers were not engaged with the app during the
  closed test, or testing best practices were not followed (gathering
  feedback and acting on it through updates).
- **What Google now requires:** "Run your closed test with at least 12
  testers for 14 more days starting from the review date." The steps
  "Publish a closed testing release" and "Have at least 12 testers
  opted-in" stay ticked, so no new test or new invitations are needed.
  **The earliest re-application is about 2026-12-06** (reasoned: 14 days
  from 2026-11-22; the console will show the exact day when the button
  unlocks).
- **1.0.8 (9) is on the closed track** ("Closed testing - Alpha", full
  roll-out, 178 of 178 countries, last updated 2026-11-18 14:54). So
  the upload of 1.0.8+9 left open on 2026-11-15 is done. The internal
  track still holds 1 (1.0.0) from 2026-10-01. **Not known:** which
  versions were on the closed track before 2026-11-18 and when (the
  owner's phone had 1.0.5 from Play on 2026-11-13), and whether the
  Play listing name, descriptions and feature graphic were changed to
  Liftanium.
- **Likely cause (reasoned, not stated by Google):** too few testers
  installed and used the app. The release's install base is 55.56%,
  which is the share of active installs on version 9 and fits 5 of 9
  devices (or 10 of 18). The installed-audience change chart shows Iraq
  +5 (100%) and the United States about +1 over the selected period,
  which puts the installed audience at roughly 6 to 11. Both readings
  are under 12. The update also reached testers only on about the last
  day of the first run, so Google saw little acting on feedback.
  **Not checked:** what the owner answered on the application form.
- **Installed audience, from the Statistics time series (daily, 25 Oct
  to 20 Nov; fourth screenshot):** 5 to 7 devices until 2 Nov, then 7
  to 11 from 3 Nov to 19 Nov (10 on 19 Nov: Iraq 9, United States 1),
  and 12 for the first time on 20 Nov (Iraq 10, United States 2). The
  first 14 days ran from about 5 Nov (day 10 was 14 Nov), so the app
  was on fewer than 12 devices for the whole of that run. This
  replaces the "roughly 6 to 11" estimate above with read figures and
  supports the likely cause; it is still not Google's stated reason.
  The count also moves down as well as up from day to day, so 12 is
  not a safe margin.
- **Owner, for the 14 days to 2026-12-06:** (1) get at least 12 testers,
  better 15 or more, to install the app and open it several times a
  week, not only opt in; (2) collect what they report in writing; (3)
  upload at least one update mid-window that fixes something a tester
  reported, with release notes saying so; (4) read "Preview questions"
  on the production-access page and answer with numbers and real
  feedback when re-applying.
- **Bundle:** nothing was built for this. The last release bundle is
  still 1.0.8+9.
- **Not run:** the CI gates (only Markdown changed), so the "latest
  check" lines in `README.md` and `SETUP.md` are unchanged.

**New icon, 2026-11-15, branch `brand/liftanium-icon-2026-11-15`.** The
owner chose concept C of three (a faceted teal hexagon, for titanium,
with an L cut through it, on the existing navy) over an L-with-arrow and
an L-with-barbell. Commits `75a196a` (icon) and `04ec7da` (1.0.8+9).

- **What changed:** new `scripts/build_app_icons.py` holds the mark's
  geometry and colours and writes every icon file: the brand masters
  (now `assets/branding/liftanium-*`; the `ironyx-*` masters are
  deleted), the Android adaptive foreground (which is also the splash on
  every Android version), the themed-icon monochrome, the notification
  glyph, the legacy mipmaps, the iOS AppIcon set and launch image, and
  the web icons. Facets are flat colours so the Android vector and the
  PNGs match exactly. The web maskable icons are now full-bleed (they had
  transparent corners, which the maskable spec does not want). The feature
  graphic and store overview were redrawn with it. The web build's title
  and manifest now say Liftanium (missed in the rename: its search
  skipped `web/`). `ASSETS-LICENSE.md` records how the mark was made: an
  AI assistant drew the concepts and the script at the owner's request.
- **Test added:** the monochrome and notification vectors must be
  single-colour with the L as a hole, and all three vectors must carry
  the GENERATED header.
- **Gates (tested, on `75a196a`):** format and analyze clean, asset
  licences OK, `flutter test` 1,229 passed, 2 skipped, 0 failed. A debug
  APK builds, so the vectors compile.
- **Release bundle 1.0.8+9, built 2026-11-15** from `04ec7da` with
  `scripts/build_android.sh bundle`; it **supersedes 1.0.7+8** (same
  code plus the icon). **Verified:** upload key (`57:08:11:C8…7D:90`),
  libraries stripped, manifest label "Liftanium", id
  `com.soshe90.ironyx`, version 1.0.8, and the packaged mdpi icon is
  byte-identical to the generated one. Archived with symbols in
  `C:\Users\musta\Projects\ironyx-releases\1.0.8+9` (AAB SHA-256
  `1a78f6e4…862ca0`). Version 1.0.8 rather than a rebuilt 1.0.7, in
  case 1.0.7+8 was already uploaded: Play refuses a reused version code.
- **Phone check (owner-approved), SM N970F, Android 12 (API 31), debug
  copy built from `75a196a`; the Play app, 1.0.5, was not opened or
  changed.**
  - **Launcher: checked.** The new icon shows on the home screen, inside
    the frame the owner's Samsung "Purplenote" theme draws around every
    app.
  - **Splash: checked.** Opened from the home-screen icon, the hexagon
    shows centred on navy. Opened with `adb shell monkey`, the splash is
    plain navy, no icon: Android shows icon-less splashes for launches
    that do not come from the launcher, and Game Launcher showed its icon
    the same way, so this is the system, not the app (**reasoned**).
  - **Notification: checked.** Tabata started, app sent to the
    background: the status bar showed the white hexagon with the L cut
    out, and the shade listed "Work phase" and "Rest phase" with it.
    Ended from the app, the timer left 0 alarms and 0 notifications.
  - **Not checked:** the themed (monochrome) icon, which needs Android 13
    and this phone runs 12; the release bundle on a device. Game Launcher
    was opened once by a mistaken tap and closed. Evidence:
    `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-15-icon`.
- **Owner:** upload 1.0.8+9 instead of 1.0.7+8, and set the Play listing
  icon to `assets/branding/liftanium-icon-512-opaque.png`. (The upload
  was done 2026-11-18, per Play Console; entry of 2026-11-22 above.
  The listing icon is not confirmed.)

**Rename to Liftanium, 2026-11-15, branch `rename/liftanium-2026-11-15`.**
The owner chose the name "Liftanium" (lift + titanium). Their own check on
2026-11-15 found no exact match on Google Play US, in the first five
Apple US results or on DuckDuckGo. **Not checked:** trademark registers,
domains, social handles, similar-sounding brands and other countries'
stores.

- **Changed (what users read):** Android launcher label, iOS
  `CFBundleDisplayName`/`CFBundleName`, `appTitle` and the 7 other
  English and Arabic strings that named the app (Arabic keeps the Latin
  spelling, as it did for Ironyx), import-refusal messages, export file
  names (`liftanium_backup_*.json`, `liftanium_export_*.csv`), the Linux
  window title, the VS Code launch names, the Pages site (`docs/index.md`,
  `delete-account.md`, the privacy policy, now "Last updated November 15,
  2026"), `docs/STORE_LISTING.md` (Play name `Liftanium: Offline Workout
  Log` is exactly 30 characters, the limit), and the feature graphic and
  `09-store-overview.png`, regenerated with `scripts/create_store_overview.py`.
- **Kept on purpose (identifiers, not names):** application/bundle id
  `com.soshe90.ironyx` (Play binds the listing to it permanently; a new id
  would be a new app and restart the closed test), the auth deep-link
  scheme (on the Supabase redirect allow-list), the Dart package
  `ironyx`, the database file `ironyx` (renaming it would strand every
  user's data), the seed source id and licence text in
  `exercises_seed.json` (provenance records the UI does not show; changing
  them needs a seed bump), asset file names, the `ironyx_navy` colour,
  `IronyxApp`, the keystore alias, and the GitHub repo and Pages URLs
  (`soshe90.github.io/Ironyx/...`, already entered in Play Console).
  Old backups import as before: the envelope never held the app name.
- **Test added:** `android_manifest_test.dart` pins the Android label and
  iOS display name to `appTitle`, and the store id and scheme to
  `com.soshe90.ironyx`. Two widget tests now expect "Liftanium".
- **Gates (tested):** format and analyze clean, asset licences OK,
  `flutter test` 1,228 passed, 2 skipped, 0 failed.
- **Release bundle 1.0.7+8, built 2026-11-15** (superseded the same day
  by 1.0.8+9, which adds the new icon; entry above) from commit `89fdd59`
  with `scripts/build_android.sh bundle`. It is 1.0.6+7 (never uploaded)
  plus the rename, so it replaces that bundle as the one to upload.
  **Verified:** signed with the upload key (`keytool -printcert`:
  CN=FitTrack, SHA-256 `57:08:11:C8…7D:90`); all 15 native libraries
  stripped; the bundle's manifest carries the label "Liftanium", the id
  `com.soshe90.ironyx` with no debug suffix, and 1.0.7. Archived with
  its Dart symbols in `C:\Users\musta\Projects\ironyx-releases\1.0.7+8`
  (AAB SHA-256 `ac081f5c…efb15f`, in `SHA256SUMS`). The full gates ran
  on the rename commit `362374f`; after the version bump only the
  version and manifest tests were re-run. **Not checked:** the bundle
  running anywhere.
- **Name checks, 2026-11-15 (verified, by registry lookup):**
  `liftanium` is unregistered as .com, .net, .org, .io, .app and .dev
  (RDAP 404; `ironyx.com` as a control returned 200), there is no
  `github.com/liftanium`, Google Play search returns "No results" in GB,
  DE, SA, AE and IN, and Apple's search API returns no app with the name
  in US, GB, DE, SA, AE or IN. Web search finds no use of the exact
  name. **Similar names found:** Liftium (a workout tracker from 2009,
  listed as shut down; also a lithium supplement), Lifthium Energy
  (lithium refining), Liftomania (US apparel trademark). **Not checked:
  trademark registers** (the USPTO and TMview lookups could not be run
  from here) and Instagram, X, TikTok and Facebook handles. Owner: search
  "Liftanium" and "Liftium" at tmsearch.uspto.gov, tmdn.org/tmview and
  branddb.wipo.int, classes 9 and 41.
- **Still open, owner:** (1) upload 1.0.7+8 (now 1.0.8+9) to the closed-test track;
  (2) in Play Console change the app name to `Liftanium: Offline Workout
  Log`, paste the short and full descriptions (en, ar) from
  `docs/STORE_LISTING.md`, and replace the feature graphic with
  `assets/branding/store-screenshots/feature-graphic.png`, and
  screenshot 08 if it is in the listing. A name change goes through Play
  review like any listing change.
- **Screenshot `08-settings-theme.png` retaken, 2026-11-15**
  (owner-approved phone use; SM N970F, debug copy 1.0.7 built from
  `d963a43`, installed over this morning's debug copy; the Play app,
  1.0.5, was not opened or changed). **Checked on the phone:** Settings
  reads "Liftanium stores everything on this device". The new file is
  1080×2280, where the other captures are 1276×2848 from an earlier
  phone, and it shows today's Settings (it has "Week starts on").
  **Not checked on the phone:** the launcher label, the welcome page,
  the About box and export file names. The debug copy is left installed.
  Evidence: `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-15-rename`.

**Phone check, 2026-11-15, SM N970F, debug copy of `main` at `c4f83e2`**
(owner-approved; the Play app, 1.0.5, was not opened or changed). The
debug copy had been uninstalled since 2026-11-13, so this was a fresh
install with no data. Tabata preset (16 intervals, 4:00), started on screen:

- **On screen: checked.** 0 alarms scheduled and 0 notifications through
  the first two phase changes, as the 2026-11-13 fix intends.
- **Locked with the power button: checked** (the case left open on
  2026-11-13). 14 alarms were scheduled within 4 s of locking (the
  phone went to Dozing). After that a notification was posted at each
  phase change, and the count matched the boundaries elapsed at every
  reading (3 at 83 s, 9 at 169 s). Waking the screen to the lock
  screen kept them scheduled, as it should, since the app is not back on
  screen.
- **Unlocked: checked.** The owner unlocked the phone (it needs a PIN).
  3 s later there were 0 alarms pending and the posted notifications
  were cleared. At 184 s the timer showed interval 13 at 00:17, which is
  the right phase and within the second of tap latency.
- **Finish: checked.** The timer ran to the end on screen and closed,
  with 0 alarms left. The session is in the database (240 of 240 s,
  16 of 16 intervals), and the database passes `integrity_check`.
- **Not checked: the alert sound.** The phone was in vibrate mode, and
  I left the owner's ringer alone. The `timer_boundaries` channel is
  importance 4 with the default notification sound and vibration on, so
  with the ringer on it should sound (**reasoned**). The in-app cue
  was not listened to either.
- **Not checked:** the release bundle (this was the same code as a
  debug build), cloud backup and sign-in. The debug copy is left
  installed, signed out, with this one timer session. Evidence:
  `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-15`.

**Update 2026-11-14.** Status as of today; the detail is in the dated
entries below.

- **The Play closed test is running: day 10 of 14 today** (owner-reported
  2026-11-14; not seen in Play Console by me). The earliest application
  for production access is when day 14 completes, about 2026-11-18,
  provided at least 12 testers have stayed opted in for the whole time.
  **Not recorded here:** the tester count, and which version the testers
  have (the owner's phone had 1.0.5 from Play on 2026-11-13).
  (Superseded 2026-11-22: the owner applied and Google refused, asking
  for 14 more days from 2026-11-22; entry at the top.)
- **PR #10 is merged** (`6008061`, 2026-11-14): assisted sets, the timer
  alert fix and version 1.0.6+7 are on `main`. CI passed on the pull
  request before the merge. **Run today on the merged `main`, this
  machine, Flutter 3.47.5:** format clean, analyze no issues, asset
  licences OK, `flutter test` 1,227 passed, 2 skipped, 0 failed. The
  time-zone runs were not repeated (no code changed).
- **The 1.0.6+7 bundle is still not uploaded.** (Superseded 2026-11-15:
  upload 1.0.7+8 instead, the same code plus the rename to Liftanium;
  entry above.) It was built from
  `2bd9108`; only `TODO.md` changed between that commit and `main`, so it
  does not need rebuilding. **Verified today:** the archived file's
  SHA-256 is the recorded `975ef0bb…9d4065`. Uploading it to the closed
  track is the next owner step (entry below). **Assumed, not checked
  against Play Console Help:** a new build on the same track does not
  restart the 14 days, which count testers staying opted in.
- **The policy pages are live.** `https://soshe90.github.io/Ironyx/privacy/`
  and `…/delete-account/` both answered 200 today (**verified** by
  request; the rendered pages were not read).
- Docs corrected today, no code changed: `README.md` and
  `docs/STORE_LISTING.md` still said the app was unpublished and that no
  developer account existed; A1, C2 and S4 in the plan below are ticked,
  each with what the tick rests on.
- **Still open from the launch plan:** C4 (accounts end to end, including
  `delete_my_account()` and custom SMTP), the rest of C6 on a build
  installed from Play (locked-screen timer alerts, the alert sound, cloud
  backup and restore signed in), and the owner reading the ChatGPT and
  Gemini terms for the three exercise pictures.

**Update 2026-11-03 (after the drive failure).** The older part of this
section is from 2026-09-20; these were the facts on 2026-11-03:

- The original drive failed. Work from Oct 5 to 22 that had never been pushed was rebuilt from
  recovered files as commit `a27f910` on `recovery/2026-10-22`. The audit
  record is `RECOVERY_MERGE_MANIFEST.json`.
- **1.0.3 (versionCode 4) is on a Play track.** The owner's SM N970F installed
  it from Play on 2026-10-24. Its signer `5D:8A:EA:72…` is Google's
  app-signing key, which explains the C6 "different signer" note: Play
  re-signs uploads. A locally signed APK therefore cannot update that
  install; test release builds through a Play testing track. The next upload
  needs versionCode ≥ 5.
- **The reconstruction was verified against that Play build.** Rebuilt from the
  same `F:\Ironyx` path, the Dart machine code is byte-identical, the strings,
  614 bundled assets and the app's own Android resources match, and Library and Timer
  screens are pixel-identical side by side. The Dart data snapshot differs
  by a few bytes in what looks like ordering. That is not fully explained, and the visual check
  found no visible difference.
- Upload keystore and `key.properties`: backed up to the owner's Google Drive
  (owner-reported 2026-11-03).
- `flutter test`: **1,227 passed, 2 skipped, 0 failed** (2026-11-12, on
  `review/production-2026-11-12`; 1,172 earlier that day, 1,041 on
  2026-11-10 and 876 on 2026-11-05). Format, analyze and the asset-licence
  check pass; the calendar and week tests pass under `TZ=PST8PDT`.
- Fixed 2026-11-05: a debug build sometimes showed a full-screen
  `'_dependents.isEmpty': is not true` after pressing Save in a set's "RPE
  and rest time" dialog. The dialog disposed its text controllers while it
  was still animating closed. The body-measurement dialog on Progress had
  the same fault. Each dialog now owns its controllers. Release builds strip
  the assertion, so the Play build never showed the screen. **Not checked on
  a phone.**
- Fixed 2026-11-05, same dialog: an RPE or rest time could not be removed
  once entered, and an out-of-range value made Save do nothing without
  saying why.
- Changed 2026-11-05: the debug error screen now names the first error of a
  burst, the widget blamed and the top stack frames, and the release one is
  translated (`UncaughtErrorView`, `ErrorBurst` in `core/error_reporting.dart`).
- Fixed 2026-11-05: the body-measurement dialog closed and saved nothing,
  without a message, when the weight was empty, zero or not a number, and
  it accepted any positive weight and any body-fat value. It now stays open
  and says what it accepts: 25 to 350 kg (the limits Personal details
  already used, now shared in `core/body_limits.dart`) and 2 to 70 % body
  fat. Rows already stored outside those limits are left alone.
- Fixed 2026-11-05: a measurement's day is stored as UTC midnight and was
  read back as local time, which west of UTC is the evening before.
  Reproduced with `TZ=PST8PDT flutter test`: the entry showed the previous
  day, saving an edit overwrote the previous day's entry, deleting removed
  it, and five edits moved the date back five days. `BodyMetrics.fromDrift`
  now carries the stored day as a local date. East of UTC, which includes
  the owner's phone, none of this was visible. Rows already damaged by an
  edit west of UTC cannot be told apart from correct ones and are not
  repaired.
- Fixed 2026-11-05: Personal details logged the weight under the UTC date,
  so a weight saved between midnight and 03:00 in Baghdad went to
  yesterday. It uses the local day now.
- CI runs the calendar-day and week test files in three more time zones
  (2026-11-05; the step passes). Locally, on Windows, the equivalent is
  `TZ=PST8PDT flutter test` (three-letter zone names only). That gives a
  fixed offset: Windows cannot simulate a zone that changes its clocks, so
  the clock-change tests are only meaningful on CI.
- Added 2026-11-05: **Settings → Week starts on** (Saturday, Sunday or
  Monday; Monday until chosen, so nothing regroups on update). It feeds the
  weekly totals and streaks, the dashboard week card and day strip, the
  history calendar and the Progress weekday chart, through one value
  (`WeekStart`, `weekStartControllerProvider`). Stored on the device like
  the weight unit: not in exports or cloud backups, so a restore on a new
  phone starts at Monday. Nothing is stored by week, so switching only
  regroups what is shown.
- Changed 2026-11-05, with it: weekly totals, streaks and the Progress
  weekday chart were grouped by UTC weeks and days while the dashboard used
  the phone's time. At UTC+3 a workout between midnight and 03:00 on a
  week's first day was counted in the week before. They all use the
  phone's time now, so some past workouts near a week boundary moved to the
  neighbouring week on the charts. The offset is one constant per query: a
  workout within an hour of midnight on a week's first day, in a season
  with the other clock setting, can still land a day off.
- Fixed 2026-11-05: "last week" and the weekly streak stepped
  back 168 hours, which lands on 23:00 the day before across a clock
  change, so the streak broke for that week. They step by calendar week
  now. Iraq has no clock changes, so the owner's phone never showed it.
  The tests for it pass on CI under America/Los_Angeles and
  Pacific/Auckland, which change their clocks. The old code was reasoned to
  fail there, not run there.
- Fixed 2026-11-05: number fields dropped a decimal comma as it was typed,
  so "82,5" in a set row was logged as 825 kg, and dropped Arabic-Indic
  digits entirely. Every number field (set rows, RPE and rest, body
  measurement, Personal details, timer, a program's target sets) now goes
  through `NumberInputFormatter` in `core/formatters/number_input.dart`,
  which reads `,`, `٫` and `،` as a decimal point and Arabic-Indic and
  Persian digits as 0–9. A comma is never a thousands separator. **Not
  checked:** what the owner's Samsung keyboard actually sends in Arabic.
  Not changed: the XLSX importer still reads text cells with
  `double.tryParse`, so a cell holding the text "82,5" is skipped.
  **Checked on the SM N970F, 2026-11-05:** in English (en-GB) Samsung's
  number keyboard shows a comma key that sends nothing in these fields
  (Android's decimal input type accepts only "."); the dot key works.
- Changed 2026-11-05, seed 17 → 18 (304 exercises): the Intermediate 3-,
  4- and 5-day programme workbooks name 40 exercises. 37 were already in
  the catalogue under other names and are now aliases of them; 3 were
  missing from free-exercise-db and were written for the app (Behind-the-
  Body Cable Curl, Lean-In Lateral Raise, Banded Hip Abduction: no images,
  source `ironyx` in ASSETS-LICENSE.md). Both importers now match names and
  aliases (`ExerciseDao.exerciseIdsByLookupName`); the workout importer's
  private name list is gone, and three of its matches were wrong (low-
  incline press to the flat press, chest-supported machine row to the
  cable row, leg-press calf raise to the standing calf raise). Before this,
  importing those workbooks created 19 bare custom duplicates. Upgrade from
  seed 17 checked on the phone (debug build): 304 exercises, data kept.
- Closed 2026-11-05: the owner confirmed those workbooks were never
  imported into the Play app (they were a reference for which exercises to
  add), so no custom duplicates exist to merge.
- Done 2026-11-05, seed 23: pictures for the three exercises written for
  the app, from images the owner generated (two with ChatGPT, the lateral
  raise with Google Gemini). Originals, checksums and what is unverified
  about the tools' terms are in ASSETS-LICENSE.md;
  `scripts/prepare_owner_images.py` makes the bundled frames. The Lean-In
  Lateral Raise's steps now lean away from the post, as its picture does
  (owner's decision). The exercise sheet shows every picture of an exercise
  (start and end), swiped between. **Open:** the owner has to read the
  ChatGPT and Gemini terms before a release ships the images.
- **Phone check, 2026-11-13, SM N970F, debug copy only** (the Play app,
  1.0.5, was not opened or changed). Today's code installed over the
  debug copy from 2026-11-12 (schema 11, 13 workouts, 285 sets); the
  database was copied off before and after each step and compared.
  - **Upgrade 11 → 13: checked.** Integrity OK; every table's row count
    and the total volume identical (this data had no orphaned templates or
    negative sets, so it shows the steps do no harm, not that they clean).
  - **The new SQL runs on the phone: checked.** Progress shows its records
    count and totals with no error, so the bundled SQLite supports
    `EXCLUDE GROUP`.
  - **Timer: checked, and one fault found and fixed.** Stop saved the
    session (Tabata, 82 s, 5 of 16) and left no alarm pending. **Found:**
    with the timer on screen, Android posted the phase-change notification
    at every boundary on top of the in-app cue (two were posted by
    interval 3). **Fixed:** alerts are scheduled when the app leaves the
    screen and cancelled when it returns (ADR-4 amended, 2026-11-13).
    Re-checked on the phone with the fix: 0 alarms through two boundaries
    on screen; 14 scheduled 3 s after Home; 2 delivered 25 s later; 0 after
    coming back, timer still counting correctly. **Tested** in unit tests
    too (three of four fail on the old code). **Not checked:** locking
    with the power button (same lifecycle states as Home; not done because
    the phone could not be unlocked again from here), and the sound
    itself (the phone was muted).
  - **Export → Delete all data → Import (Replace): checked.** The export
    saved through the system screen (schema 13, app 1.0.6, right counts).
    Delete all removed the workouts, sets, body metrics, timer sessions,
    profile and both old snapshots, kept the 304 exercises and brought the
    built-in programs back. The import preview showed the right counts and
    the result matched the original row for row in count and volume; a
    pre-import snapshot was written.
  - **Assisted set from a workbook: checked.** Band Assisted Pull-Up, 8 at
    −20 kg and 6 at 10 kg: both sets kept, the workout's volume 60 kg, the
    month's total up by exactly 60.
  - **Not checked:** cloud backup and restore, sign-in, and the
    account-conflict erase (the debug copy is signed out); Restore
    snapshot; the release bundle itself (not on Play yet).
  - Left as found: the debug copy's database restored from the post-
    upgrade copy, language back to Arabic, test files removed from
    Downloads. Its two old import snapshots are gone (deleted by the
    Delete all test, as intended). Evidence:
    `C:\Users\musta\Projects\ironyx-phone-audit\2026-11-13`.
- **Release bundle 1.0.6+7, rebuilt 2026-11-13** from commit `2bd9108`
  (first built 2026-11-12 from `2156a2d`; rebuilt after the timer alert
  fix, never uploaded in between)
  (branch `assisted-weights/2026-11-12`, PR #10, merged to `main`
  2026-11-14) with
  `scripts/build_android.sh bundle`. It contains everything below dated up
  to 2026-11-12: the Home, Workouts, Library and Timer, Settings and
  production-review series, and assisted sets; the "Not in the 1.0.5+6
  bundle" lines below are in this one. **Verified:** signed with the upload
  key (`keytool -printcert`: CN=FitTrack, SHA-256 `57:08:11:C8…7D:90`, the
  key 1.0.3 went to Play with); all 15 native libraries stripped; built
  with `supabase.json` through the script. Archived outside the repo, with
  its Dart symbols, in `C:\Users\musta\Projects\ironyx-releases\1.0.6+7`
  (AAB SHA-256 `975ef0bb…9d4065`, in `SHA256SUMS`); copy that folder
  somewhere durable. **Not checked:** the bundle running anywhere; the same code was
  checked as a debug build on the phone (entry above).
  **Owner:** upload it to a Play testing track (internal or closed) and
  install from Play on the SM N970F (it updates the 1.0.5 install in
  place, data kept, and runs the schema 11 → 13 upgrade on the real data).
  Then check what the debug copy could not: locking the phone during a
  timer (alerts should arrive, and stop on unlock), the alert sound with
  the phone unmuted, and cloud backup and restore signed in. If PR #10
  changes again before it merges, rebuild.
- Changed 2026-11-12 (evening), assisted sets: **a negative weight is
  assisted work, kept, and adds no volume** (owner chose "apply
  recommended"; branch `assisted-weights/2026-11-12`). **Not in the
  1.0.5+6 bundle.** Earlier the same day the XLSX import was made to leave
  negative-weight sets out and a clean-up of stored ones was approved;
  both were held because a training log's "-20" on an assisted pull-up is
  history, not an error. Now:
  - The XLSX import keeps them again, as it did before today; the preview
    note about left-out sets and its string are gone, and duplicate
    detection compares every set again.
  - Volume treats load below zero as none, everywhere, through one rule:
    `setVolumeKg` and its SQL form `kSqlSetVolume` in
    `core/set_volume.dart` (the progress module's own copy moved there).
    Summed as weight × reps, an assisted set *lowered* the totals it was
    counted in. Covers a saved workout's total, the live session, history,
    the workout detail, and the nine SQL volume queries (balance, muscle
    groups, rep ranges, session load and the rest). Est. 1RM already
    skipped weights at or below zero. ADR "Session volume" amended.
  - Schema 12 → 13 (data only): workouts holding an assisted set have
    their stored total recomputed by the session-volume rule; every other
    stored total is left as written, and no set is changed. The matching
    export step does the same for older backups. As with schema 12, a
    backup from this build is refused by older builds.
  - **Tested:** the rule (assisted set → 0); an assisted set imported from
    a workbook, kept at -20 kg with volume 0; re-importing that workbook
    adds nothing; balance and muscle-group volume count an assisted set as
    0 (fails on the old queries); a real database file stamped v12 gets
    the assisted workout's total recomputed, warm-up excluded, another
    workout's total untouched and every set kept (fails with the step
    disabled); the export step does the same.
  - **Open:** the app has no way to *enter* assisted work: the number
    fields drop "-", so editing an imported assisted set's weight makes it
    a positive load. Logging assisted exercises in the app (a "-" key, or
    an "assisted" toggle) is a product decision for the owner.
- Changed 2026-11-12, production review (an outside review of the whole
  app, ten findings; each re-checked against the code, all ten real, three
  rated lower than the review did; fixed one item at a time on
  `review/production-2026-11-12`). **Not in the 1.0.5+6 bundle.**
  - **Fixed: a backup could land in another account's slot.** The upload
    took its destination from the live session after the export was
    built, and a restore never re-checked before replacing local data, so
    a sign-out or a deep link signing in someone else during the operation
    wrote this device's data over that account's backup, or applied the
    previous account's backup under the new one. Not a row-level-security
    bypass: the write was made as the new account. Now the account checked
    at the start is passed to `upload` and `download` (`forUserId`); the
    Supabase service refuses if the session is no longer that account
    (`ensureSameAccount`) and writes the row under the bound id, so a later
    switch is refused by RLS rather than redirected; and restore checks
    again after the download and decode, just before applying. A new
    failure kind, `accountChanged`, says "the account changed while this
    was running, nothing was changed" (en/ar), since the existing mismatch
    message advises signing out and in, which is wrong here. Signed out,
    Back up now now refuses before building the export (it built it, then
    the service refused). **Tested:** a session switch during the backup
    uploads nothing and the upload was bound to the first account; a
    switch after the download leaves local data and the snapshot folder
    untouched (fails with the re-check removed); signed out refuses
    without uploading; `ensureSameAccount`'s three cases. **Not checked:**
    the Supabase service itself (no test client; the check is the shared
    function), and on the phone.
  - **Fixed: an erase stopped at the first failed step.** "Delete all
    data" and the account-conflict "erase and continue" delete the
    database, then the snapshots, the open workout, and reseed the built-in
    programs; a snapshot that could not be deleted stopped it there, so the
    open workout stayed on the phone and the message was "Something went
    wrong… try again" although the data was gone. Now the database step
    still comes first and, if it fails, nothing else is touched (the
    snapshots stay as a way back to data that is still there); after it,
    each step runs whatever happened to the one before, each failure is
    logged, and `EraseIncompleteException` names what is left. Settings
    then says "Your data was deleted, but some of it could not be cleared
    from this device. Delete all data again to finish" (new string, en/ar);
    each step is safe to repeat. `deleteSnapshots` tries every file before
    rethrowing the first failure. **Also fixed, the open item from the
    Settings review:** the account-conflict erase had no error handling, so
    a failure escaped the sign-in form (which catches only `AuthFailure`)
    and left the new account signed in, unlinked, over the old account's
    data, with nothing on screen. A failed erase now signs back out, as
    "Keep my data" does, and says the delete failed; a partial one links
    the account (the database is erased) and says what the Settings one
    says. *Corrected the same day after the branch review:* linking after
    a partial erase put what was left of the old account (its open
    workout, saved and backed up under the new one; its snapshots, full
    copies of its data) under the new account. Now a partial erase links
    only when the built-in programs were the one step to fail; otherwise
    it signs back out and says to delete all data again, after which the
    next sign-in finds no conflict (tested: a failed snapshot step leaves
    the new account signed out and unlinked). **Tested:** a snapshot failure after the database delete still
    removes the open workout and shows the new message; one undeletable
    snapshot no longer keeps the others; a failed conflict erase signs out
    and leaves the old profile (fails on the old code). The Settings test
    does not compile against the old code, so it was not seen to fail
    there. **Not checked:** on the phone.
  - **Fixed: an import could say "Import failed" after it succeeded.**
    Pruning old snapshots (keep three) ran after the import had committed,
    and its error reached Settings as "Import failed" over data already
    replaced; a retry imported again. The same path serves cloud restore
    and Restore snapshot. Pruning is now logged and ignored: an extra old
    snapshot is harmless and the next import prunes it. **Tested:** an
    import whose pruning fails completes, its data is in and its snapshot
    written (fails on the old code). **Not checked:** on the phone.
  - **Fixed: a saved workout could come back as an open one that could
    not be finished.** Finish commits the workout to the database, then
    removes the draft from preferences; two stores, no shared transaction.
    An app stopped between the two relaunched with the saved workout open,
    and every Finish failed on its id (the primary key kept it from being
    saved twice, which was right). Now a restored draft whose id is
    already a saved workout is dropped at launch
    (`ActiveWorkoutNotifier.dropIfAlreadySaved`, from `app.dart`; only when
    a draft was restored, so an ordinary launch reads nothing), and Finish
    makes the same check (`WorkoutDao.workoutExists`) and clears the draft
    instead of failing. Edits made to such a draft in the moment before
    the launch check runs are not kept; the saved version stands. Moving
    the draft into SQLite would close the window entirely, but is an ADR-1
    change and was not made. **Tested:** the launch check drops it and
    keeps the saved workout; Finish clears it (fails on the old code with
    the UNIQUE constraint); an unsaved draft is kept. **Not checked:** on
    the phone; a real kill in that window cannot be staged on a device.
  - **Fixed: the timer could lose a session, or look started when it was
    not.** Finishing released the wakelock, cancelled the alerts and
    played the completion cues before writing the session, with the
    engine already cleared; the wakelock call passes its failures on, so a
    failure there skipped the write and nothing could retry it. Starting
    set the engine, then held the wakelock, then made the ticker; a
    wakelock failure left the timer counting as active with nothing
    moving, and the Timer tab said "Couldn't start the timer". Now the
    session is written first, and the wakelock, alerts, cues and audio
    each run on their own (`_bestEffort`, logged), at start, finish, and
    when the provider is disposed; alert scheduling no longer fails a
    start, pause or skip. A write that fails is logged and the timer
    screen, closing, says "The timer finished, but this session couldn't
    be saved to your history" (new string, en/ar;
    `TimerController.takeSaveFailure`). The session is not kept for a
    retry: it is one history row, and a retry queue was not worth its
    weight. **Tested:** a wakelock that cannot be held still starts and
    ticks (fails with the guard removed); failing alert scheduling does
    not fail the start; a wakelock that cannot be released still saves the
    session and plays the cue; a failed write still ends the session,
    releases and cancels, and is reported once; the screen shows the
    message for a failed save and not for a saved one. **Not checked:** on
    the phone.
  - **Fixed: imports accepted negative weights.** The XLSX workout import
    refused reps of zero or less but took any weight, and a JSON import
    checked only that numbers are finite; a negative weight was stored
    with a negative volume that skewed every total and chart it reached.
    No screen in the app can enter one (the number fields drop "-" and the
    set row refuses it), so a JSON import now refuses a negative set
    weight, reps, rest or duration, or workout volume, as a damaged file;
    a backup the app wrote cannot hold one. Not the workout's own
    duration: it is end minus start, and a clock set back mid-workout can
    make it negative. The XLSX import leaves such a set out and the
    preview says how many ("Sets left out because their weight is below
    zero: N", new string, en/ar). Zero stays allowed (a bodyweight set).
    No database CHECK constraint: that is a schema migration, and the
    import checks are where outside data enters. **Tested:** each of the
    five columns refused when negative; a zero weight imported; real
    exports from the schema 5, 7 and 9 builds still restore; an XLSX set
    at -10 kg left out and counted, at 0 kg kept; the preview shows the
    count only when there is one. **Not checked:** on the phone. The
    XLSX import already has a 10 MB size limit.
    *Corrected the same day, after an independent review of this branch:
    the JSON refusal was wrong and is removed.* "A backup the app wrote
    cannot hold one" was false: until this change the XLSX import itself
    stored negative weights, so a phone that imported such a workbook
    writes them into every export, cloud backup and snapshot, and
    refusing them broke restore and Restore snapshot for that phone. A
    restore now takes back what the app wrote, negative or not (tested:
    a backup with a -10 kg set and -50 kg volume restores as it was). Only
    the XLSX import keeps new ones out. Also from the review: re-importing
    a workbook imported before this change matched no stored session (the
    stored copy still had its negative sets) and imported every such
    session again; the duplicate check now compares as a parse of today
    would have stored it (tested); and an unknown exercise whose sets
    were all left out is no longer listed as one to create (tested).
    **Open, owner's decision:** whether to clean negative sets already on
    phones (a migration that changes stored data). *Approved by the owner
    the same day, then held by me, before any code:* the catalogue has
    assisted exercises (Band Assisted Pull-Up and others), and many lifters
    log assistance as a negative weight, so a "-20" in a workbook may be
    real history rather than an error. Deleting it would lose that for
    good. The same question applies to the XLSX import now leaving such
    sets out. Needs the owner's answer on how assisted work should be
    recorded before either is changed further.
    *Settled the same evening: negative = assisted, kept, no volume; see
    the assisted-sets entry above.*
  - **Fixed: a program CSV of any size was read and split on the UI
    thread.** Now a file over 1 MB (`kMaxProgramCsvBytes`; five programs
    of six days are about 15 KB) is refused before it is read, and again
    in `ProgramImportService.parse`, with "This file is too large to be a
    program sheet (over 1 MB)" (new string, en/ar); a file over 64 KB is
    split into rows on another isolate (`parseProgramCsv`), a smaller one
    in place, where it takes less time than starting an isolate. The limit
    is what bounds the memory; the isolate keeps the screen moving. **Found
    while testing:** the first version always used the isolate, and the
    widget tests that import a small CSV hung the whole suite (an
    isolate's reply never arrives under a widget test's fake clock); the
    threshold fixed it, and is the better design regardless. **Tested:**
    a CSV over the limit is refused; the action says so; a 70 KB CSV is
    read through the isolate; the split still handles quotes, commas, CRLF
    and the byte-order mark. **Not checked:** on the phone; the picker's
    size check is not reachable in a test (no picker channel).
  - **Fixed: the CSV export wrote formula-like names as formulas.**
    Exercise names are user text, and an XLSX import makes them from
    whatever the workbook holds; a name such as `=1+1` was written as it
    was, and a spreadsheet opening the export ran it. Text starting with
    `=`, `+`, `-`, `@`, a tab or a carriage return now gets a leading
    apostrophe (OWASP's advice for CSV injection), so the spreadsheet shows
    it as text; a carriage return anywhere is now quoted too. The stored
    name is unchanged, and the JSON export is not affected (nothing opens
    it as a sheet). **Tested:** first tests of the CSV export: plain,
    quoted, each of the six starts, a formula with commas, a "-" or "@"
    later in a name left alone, and an export end to end. **Not checked:**
    opening the file in Excel or Google Sheets.
  - **Fixed: the strength chart merged workouts that started at the same
    moment.** It picked each session's best set per start time, and an
    XLSX import gives every session of a date the same noon timestamp, so
    of two sessions with the lift on one date, one vanished from the chart
    (history itself was intact). It picks per workout now. With it, a
    record is judged against *strictly* earlier sessions on both the chart
    and the PR badge (`watchPersonalRecordWorkoutIds`), as their comments
    already said: `ROWS … 1 PRECEDING` compared two workouts at one moment
    in whatever order SQLite produced; `RANGE … EXCLUDE GROUP` leaves
    same-moment peers out, so neither is "earlier" (rather than ordering
    the tie by id, which would be arbitrary). `EXCLUDE GROUP` needs SQLite
    3.28; the tests run 3.53.4, and the app bundles its own SQLite through
    the `sqlite3` packages, so the phone should have the same (**assumed,
    not checked on the phone**). **Tested:** two workouts at one moment
    are two points; both beat the history before them and are both PRs on
    the chart and in the PR ids (both fail on the old queries); the
    existing strength, analytics and 3,000-workout benchmark tests pass.
  - **Fixed: deleting a program left its days behind.** `deleteProgram`
    said it cascaded to the day templates, but the cascade runs from
    template to link, so each delete left the program's day templates and
    their exercise rows unreachable, carried in every export and holding
    references to exercises. It now deletes, in one transaction, the
    templates linked to that program and to no other. A template another
    program links to stays, and so does one no program links to (the app
    never creates one, but a backup could hold one). **Not done, at the
    owner's default:** templates already left behind on a phone are not
    cleaned up; they are invisible, and telling them from a standalone
    template is the same rule, so a later clean-up is one query if wanted.
    *Done the same day at the owner's go-ahead: schema 11 → 12.* The
    upgrade deletes day templates no program links to, and their exercise
    rows (explicitly: foreign keys are switched on only after the
    migration). Safe because no build has ever made a template outside a
    program: `TemplateDao.insertTemplate` has had no caller since the first
    commit (checked in git history). The matching export step (ADR-7)
    removes them from an older backup too. Consequence of any schema bump,
    as before: a backup or export from this build is refused by 1.0.5 and
    older as "made by a newer version"; restoring into an older app is not
    supported. **Tested:** a real database file stamped v11 upgrades with
    the orphan gone and the linked template, its exercises and its program
    kept (fails with the step disabled); the export step removes the same
    rows and leaves a backup without templates alone; the schema 5, 7 and
    9 fixtures still restore. **Not checked:** the upgrade on the phone.
    **Tested:** the program's templates and exercises go and another
    program's stay (fails on the old code); a shared template stays; a
    standalone one stays; an unknown id deletes nothing.
  - **Changed: a release build without the upload key now stops.**
    Without `android/key.properties`, Gradle signs a release with the
    debug key (so CI and `flutter run --release` build), and nothing said
    so before the Play upload; `key.properties.txt` from another machine
    did exactly that once. `scripts/build_android.sh` now refuses `apk`,
    `bundle` and `install` when `key.properties` is missing, has no
    `storeFile`, or names a keystore that is not there;
    `ALLOW_DEBUG_SIGNING=1` builds one debug-signed on purpose. CI calls
    `flutter build` itself and is unaffected. It checks that a key is
    configured, not which: the `keytool -printcert` step in SETUP.md §5
    still confirms the upload key. **Checked:** in a scratch copy with a
    stand-in `flutter`, the five cases (missing file, missing keystore, a
    good CRLF `key.properties`, the override, and `run` untouched). **Not
    checked:** a real release build.
  - **Changed: the cloud-restore confirmation names the backup.** It said
    only that "your backup" would replace everything, so a months-old
    backup read the same as yesterday's. It now opens with "This restores
    the backup from 12 Nov 2026 at 9:01 · 40 KB" (new string, en/ar), from
    the metadata Settings already shows; nothing is downloaded for it.
    **Tested:** the dialog shows the date and size and downloads nothing.
  - **ADR amendments (docs/ADR.md), where the code and the ADRs
    disagreed and the code is right:** ADR-1, the open workout draft lives
    in preferences, why, and the cross-store window finding 5 closed;
    ADR-4, alerts are scheduled for the whole session (a phone can lock
    without warning), not only on backgrounding, plus the best-effort
    capabilities from finding 2; ADR-7, a cloud restore previews date and
    size rather than entity counts. **Open, found writing the ADR-4 one:**
    both notification channels are high importance, so a timer watched
    on screen most likely also gets the system notification and its sound
    at each boundary, beside the in-app cue. Read from the code, **not
    checked on the phone**; if it doubles up, cancel on resume and
    schedule on pause as well as at start.
  - **Independent review of this branch (same day).** A fresh reviewer
    read the whole diff without these notes. Its findings and what became
    of them: restore refused negative weights the old XLSX import had
    stored (High; fixed, see the negative-weights entry); re-importing an
    old workbook doubled sessions (fixed, same entry); a partial conflict
    erase linked the new account over the old account's leftovers (fixed,
    see the erase entry); the timer's "not saved" flag could outlive its
    session when no screen read it (fixed: cleared on start, tested);
    `pause()` still let an alert-cancel failure through (fixed, tested);
    the restore re-check read the auth controller, which follows the auth
    stream and can lag, rather than the live session the service checks
    (fixed: `AuthService.currentUser`); an unknown exercise whose sets were
    all left out was listed as one to create (fixed, tested); the build
    script read only `storeFile=` (now also leading spaces, `:`, and an
    escaped Windows path; checked in scratch copies); the Arabic restore
    line said "في" twice (reworded). **Not fixed, known limits:** the
    backup-binding tests mostly prove the controller passes the right
    account; the Supabase service's own check after compression is not
    reachable without a test client. The restore dialog describes the
    backup Settings last loaded; a newer upload from another phone in the
    meantime restores under the older date and size.
- Changed 2026-11-12, Settings (reviewed, the review re-checked at the
  owner's request, then fixed one item at a time, on
  `settings/review-2026-11-12`). **Not in the 1.0.5+6 bundle.**
  - **Fixed: "Delete all data" left the user's data on the phone.** It
    cleared the database only. Every import, and every cloud restore,
    first saves a full snapshot of the data (name and email included) into
    the app's private storage and keeps the last three; nothing ever
    removed them, so after "Delete everything" Restore snapshot brought the
    data back, and the confirmation's "This cannot be undone" was untrue.
    An open workout (kept outside the database) and the user's own
    exercises (typed in, or made by an XLSX import) survived as well. Now
    `DataExportService.deleteAllUserData` also deletes custom exercises
    and, after the database delete succeeds, the snapshots
    (`deleteSnapshots`); and one `eraseLocalData` (settings/domain) does
    the database, the snapshots, the open workout and the built-in
    programs for both Settings and the account-conflict "erase and
    continue", which had their own copies. The first review had proposed a
    snapshot *before* deleting, which would have kept another full copy;
    instead the dialog offers "Export first", a copy the user chooses and
    places. The delete runs behind a progress dialog and a failure says so
    (it escaped the tap handler). Three strings, en/ar, and the
    confirmation's text now lists what goes. Android's own backup is off
    (`allowBackup="false"`), so the snapshots never left the phone.
    **Found while testing:** the progress dialog's helper started its work
    before the dialog was built, so a fast failure left the spinner up for
    good; it waits for the dialog now. **Tested:** custom exercises go,
    even once used, the catalogue stays; snapshots go and nothing else in
    their folder; a failed delete keeps them; end to end, the custom
    exercise, the snapshot and the open workout are gone; "Export first"
    deletes nothing; a failure shows its message and closes the spinner.
    The custom-exercise and end-to-end tests fail on the old code. The
    account-conflict erase test now also checks the old account's snapshot
    is gone. **Not checked:** on the phone. **Open:** the account-conflict
    erase has no error handling of its own (as before this change).
    *Closed 2026-11-12 by the production review: it does now, see above.*
  - **Fixed: restoring a snapshot could lose the current data for good.**
    An import and a cloud restore save a snapshot of what they replace;
    Restore snapshot did not, so picking the wrong one was final. It does
    now (`restoreSnapshot` with `createSnapshot: true`). The new snapshot
    is the newest and is kept; past three, the oldest goes, which may be
    the one just restored, whose data is the live data by then.
    **Tested:** restoring an empty snapshot over a history, then the
    snapshot saved by that restore, brings the history back (on the old
    code there was no second snapshot).
  - **Fixed: import errors were English only, or lost.** The importer's 22
    refusals each had an English message, shown as it was in Arabic too;
    and those raised while applying (a backup missing data, an exercise
    name already here) were caught as the generic "Import failed", their
    reason lost. `ImportValidationException` now carries an
    `ImportProblem`, seven kinds (not an export, made by a newer app, too
    old, incomplete, exercise clash with its name, damaged, app mismatch),
    and the Data section says each in the user's language
    (`ImportValidationL10n.messageFor`, seven strings, en/ar), for a file
    picked, a refusal while applying, and a snapshot restore. The English
    detail stays in `message`, for logs and tests. Cloud restore already
    translated its own (as "corrupt") and is unchanged. Grouped, at the
    owner's choice, rather than 22 translations of row-level detail a user
    cannot act on. **Tested:** each kind on the existing test that
    triggers it (not JSON, newer format and schema, too-old schema,
    incomplete replace, exercise clash and its name, a damaged row); every
    kind has its own sentence, and an Arabic one.
  - **Fixed: Export showed nothing while it ran, and failed silently.** It
    reads every table with nothing on screen, the tile still tappable (a
    second tap started a second export), and a failure to build or to save
    escaped the tap handler. The backup is now built behind the progress
    dialog; the system's save screen then opens (no dialog can stay over
    it); a failure at either step says "Couldn't export your data" (new
    string, en/ar) and is logged. The 20 MB figure in `buildJsonExport` is
    a logged warning, not a refusal, so a large export still saves.
    **Tested:** the spinner shows while the export is built, and a failed
    build closes it and says so (fails on the old code: no spinner). The
    save step is not reachable in a test (the file picker has no test
    channel). **Not checked:** on the phone.
  - **Fixed: Import read any size of file on the UI thread.** A picked file
    was read whole and decoded on the UI isolate with nothing on screen,
    the tile still tappable; the service's `parseImportInBackground` (the
    one cloud restore uses) went unused here. Now `readImportFile` checks
    the size first (over 50 MB, `kMaxImportBytes`, it is refused unread:
    "This file is too large to be a backup", new string en/ar; a year of
    hard training exports to about 1.4 MB), then decodes and validates in
    the background, all behind the progress dialog. **Tested:** a file
    over the limit is refused without being read; a real export reads
    back; a file that is not an export is refused as such from the
    background isolate; bytes that are not text cannot be read. Through
    `readImportFile` with a stand-in picked file, since the picker has no
    test channel; not run on the old code (the function is new).
    **Not checked:** on the phone.
  - **Fixed: Restore snapshot listed file names, and could fail silently.**
    The list showed "pre_import_snapshot_1794398970790.json"; it shows when
    each was taken ("12 Nov 2026, 9:01", from the name, by
    `DataExportService.snapshotTakenAt`), the name kept for one that does
    not parse. Finding and listing the folder were outside the error
    handling (now `snapshotDirectoryProvider`, inside it); the restore runs
    behind the progress dialog, a refusal says why (item 3's messages), and
    the snapshot is decoded off the UI isolate. The confirmation now says a
    copy of the current data is saved first (item 2). **Tested:** a
    snapshot is listed by its date and not its file name; a folder that
    cannot be read shows the restore-failed message (both fail on the old
    code); the time read from a name, and none from another name.
  - **Fixed: Sign out and Delete account lost failures, and the delete
    dialog overflowed.** Both caught only `AuthFailure`, so any other error
    escaped the tap handler; and when the account service succeeded but
    clearing the account from the device's profile failed, the user was
    never told the account step had worked. Now an unexpected error says
    "Something went wrong" and is logged, and a failed local step after a
    successful remote one says so ("Signed out, but saving that on this
    device failed", the same for a deleted account; two strings, en/ar).
    The delete-account dialog scrolls: its field autofocuses, and with the
    keyboard up on a small phone the content overflowed, as the delete-all
    dialog's had on a real phone (the review had only reasoned this; the
    test confirms it). **Tested:** an unexpected sign-out error, a failed
    local step after sign-out, and the dialog with a 300 dp keyboard on a
    360×640 screen; the first and the last fail on the old code.
  - **Changed (owner's choice): one Preferences card.** Language,
    Appearance, Units and Week start were each a card under its own
    heading, four headings for four single controls. They are now rows of
    one card under "Preferences" (new string, en/ar), each a small title,
    its caption where it had one, and its control (`_PreferenceRow`). The
    sound and haptics toggles keep their own card (they are the timer's).
    Same controls, same wording. **Tested:** the four share one card;
    every existing Settings test passes unchanged, including the week
    start fitting a narrow phone in Arabic. **Not checked:** on the phone.
  - **Changed: tidy-up of the Data dialogs.** The backup import dialog's
    confirm button had borrowed the XLSX importer's "Import" string
    (`importXlsxConfirmAction`); it has its own, `dataImportConfirmAction`
    (en/ar, same words), so changing one importer's wording no longer
    changes the other's. The dialogs' fixed 12 and 16 dp gaps are now
    `AppSpacing.md` and `AppSpacing.lg`, the same values, so nothing on
    screen moves. **Tested:** all four gates; the existing import tests
    find the button by the same words. No new test: nothing behaves
    differently.
  - **Phone check, 2026-11-12** (debug build on the owner's SM-N970F, in
    Arabic, signed out; looked and cancelled only, no data changed):
    **Verified** the Preferences card (language, appearance, units, week
    start as rows of one card, the week start fitting); the Delete all
    dialog with the keyboard up (fits, "Export first" shown, the delete
    button disabled until the word is typed), cancelled; the snapshot list
    showing date and time ("11 نوفمبر 2026, 3:09 م"), closed with Back.
    **Not checked on the phone:** actually deleting, exporting, importing,
    restoring, and the account actions (signed out, and each would change
    the owner's data).
- Changed 2026-11-12, CI: **Flutter pinned to 3.47.9.** CI used whatever
  stable was current, and Flutter 3.50.0 (released 2026-11-11/12) deprecates
  `package:flutter/material.dart`, moved into the separate `material_ui`
  package; with `--fatal-infos` that failed `flutter analyze` on 134
  imports, so every pull request failed (first seen on #6). 3.47.9 is the
  last version CI passed on (#4, #5). This machine has 3.47.5. **Open:**
  moving to Flutter 3.50, which needs the `material_ui` package added (a new
  dependency, the owner's decision) and every Material import changed; and
  whether to pin the local Flutter to the same version as CI.
- Changed 2026-11-11, Library and Timer tabs (reviewed together, then
  fixed one item at a time, on `library-timer/review-2026-11-11` from
  `main` after #4 and #5 merged). **Not in the 1.0.5+6 bundle.**
  - **Fixed: searching in Arabic found nothing.** The search is SQL over the
    stored English names and aliases; the Arabic names are a Dart table
    (`exercise_catalogue_ar.dart`) the database does not hold, and the seed
    has no Arabic aliases. A query with an Arabic letter
    (`containsArabic`) is now matched in memory against the name shown and
    the stored name (`matchingDisplayedName`), over the list the filters
    give; a Latin query stays in SQL, aliases included. Same in the
    exercise picker sheet. The Progress lift picker's fold moved to
    `core/formatters/search_fold.dart` (`foldForSearch`, `matchesSearch`,
    renamed from `liftMatchesQuery`) so both use one. **Tested:** an Arabic
    query typed without marks finds "ضغط بار على مقعد مستوٍ" (fails on the
    old code); an unknown word finds nothing; `containsArabic`.
    **Not checked:** on the phone.
  - **Fixed: a search dropped the filters.** The page watched either the
    search or the filters, so with text in the box the muscle, equipment
    and movement filters were ignored while their chips still showed as
    active. `ExerciseDao.filterBy` now takes the search too (`query`, name
    or alias), each criterion narrowing the others; `searchByName` calls
    it, and the separate search provider, left with no user, is removed.
    Same for the picker sheet's muscle filter. **Tested:** the query with a
    search and a filter, a blank search, no match; on the page, "pu" with
    Chest gives Push-Up and not Pull-Up (fails on the old code).
  - **Fixed: the custom timer had no upper limits.** Any number was taken:
    80000 rounds built 160,000 phases, which the engine walks five times a
    second and the controller tried to schedule a notification for, one
    each. Now at most 99 rounds (`kMaxTimerRounds`) and 3,600 s per phase
    (`kMaxTimerPhaseSeconds`), checked by `checkCustomTimer` in the domain;
    the builder shows which limit was passed (two new strings, en/ar; since
    replaced by errors under the field, below) and starts or saves nothing, and `TimerPresets.custom` throws past them, so
    no caller can build one. **Not covered:** presets read back from the
    database (`decodeTimerPhases`) are not re-checked, so a restored backup
    could still hold one made before this. **Tested:** the limits
    themselves pass, one past fails, the factory throws, and on the page
    80000 rounds shows "Rounds can be at most 99." (fails on the old code).
  - **Fixed: in Arabic the Library was in no visible order.** The queries
    sort by the stored English name. The list and the picker sheet are now
    sorted by the name shown, folded as a search is (so أ and ا sort
    together), ties by the stored name (`sortedByDisplayedName`); in
    English nothing moves. **Tested:** العقلة, تمرين الضغط, سكوات خلفي in
    that order (by the English names سكوات خلفي came first; fails on the
    old code).
  - **Fixed: equipment icons and Arabic equipment names in the Library.**
    `ExerciseSummary` carried only the equipment's names, and both the
    icon and the Arabic name are keyed by id. A comment claimed the seed
    keeps each name equal to its id; it does not ("Barbell", "barbell").
    So every row and card had the generic "more" icon, and in Arabic every
    row, card and picker line showed English equipment (the review had
    said the rows were translated: wrong, only the detail sheet was, by
    id). The summary now carries `equipmentIds` too, the icon and the
    names (`localizedEquipmentNames`) are looked up by id, and the
    equipment filter's menu is translated (`Equipment.localizedName`).
    **Tested:** a bodyweight row has its icon and no row has the generic
    one; in Arabic a row's detail line reads "· بار ·" and the filter lists
    "وزن الجسم" (both fail on the old code).
  - **Fixed: searches piled up, and Retry reloaded the wrong thing.**
    `exercisesFilteredStream` was kept alive per argument set, so every
    search typed and every filter combination tried stayed a live query,
    re-run on every exercise change, for as long as the app ran; it is
    released now once nothing shows it. Retry on a failed search or filter
    reloaded the full list instead, so it could not recover; it reloads the
    query on screen. The picker sheet's error had no Retry; it has one.
    **Tested:** a released search no longer exists; after a failed search,
    Retry runs that search again (on the old code the count stayed at 11,
    the first try plus Riverpod's ten retries). Both fail on the old code.
  - **Changed: saved timer presets have names, and can be deleted.** Every
    saved preset was named "Custom", so a list of them told them apart only
    by their numbers; and nothing could delete one (the DAO had `remove`,
    no screen called it). "Save preset" now asks for a name, filled in with
    the formula ("30s work / 10s rest × 8"), up to 40 characters, a blank
    one saving the formula. Each saved preset has a menu with Delete, and
    a snack bar offers Undo, which puts the row back with its own creation
    time, so in its place (`TimerPresetDao.take` / `restore`). The delete
    message replaces a "Preset saved." still showing, or its Undo would
    queue behind it. Four new strings, en/ar. Presets saved before keep
    the name "Custom". **Tested:** take and restore keep the order; a
    preset saved under a name, deleted and brought back; a blank name
    saves the formula. The naming test fails on the old code.
    **Not checked:** on the phone.
  - **Fixed: starting a timer could lose a session, start two, or fail
    silently.** `startTimer` now (1) opens a session already running
    instead of replacing it: tapping any preset while one ran in the
    background threw the running one away unsaved (found while planning
    this item; the review had not listed it); (2) ignores a second tap
    while the first is still starting, since the wait on the notification
    permission let a double tap start two sessions and push two timer
    screens; (3) shows "Couldn't start the timer." and logs a failure,
    which escaped the tap handler. Saving a preset shows "Couldn't save the
    preset." on failure. Two new strings, en/ar. **Tested:** all four, each
    failing on the old code.
  - **Fixed: a timer session's duration included its pauses.** It was
    saved as the span from start to end, so a 4-minute timer paused for
    ten minutes was 14 minutes, on Home's "Last timer" row too. It is now
    the engine's elapsed time, which pauses do not add to, at most the
    planned length; start and end are unchanged. Sessions already saved
    keep their figure (owner's choice). To test it the controller now
    takes its time from `clockProvider`, as the rest of the app does, and
    hands that clock to the engine. **Tested:** 5 s, a ten-minute pause,
    7 s saves 12 s (with the old formula, 612); a session run out saves
    its planned 5 s.
  - **Fixed: two small Library faults.** An active filter chip showed an
    "×", but it sat inside the chip's menu button, so tapping it opened
    the menu again; the "×" is now its own button ("Clear Muscle filter",
    new string, en/ar) and clears that filter, while the rest of the chip
    still opens the menu. And `%` and `_` typed in the search were LIKE
    wildcards, so a search for "_" matched every exercise; they, and the
    escape character, are escaped now. **Tested:** the × clears the filter
    with no menu opened; "_", "%" and "0% e" find only the exercise holding
    them. Both fail on the old code.
  - **Performance: bundled pictures are decoded at the size shown.** The
    608 pictures are 600×400, about 1 MB each decoded, and a phone row
    shows one in a 56 dp square; scrolling the catalogue filled Flutter's
    100 MB image cache over and over. `ExerciseThumbnail.decodeWidth` now
    decodes a bundled picture at its shown width in device pixels: rows at
    1.5 times the square (so a 3:2 picture is still as tall as it, and a
    2:3 one as wide, when cropped to fill), cards at their own width.
    About 0.13 MB a row on this phone instead of 1 MB. Remote video
    thumbnails keep their own size: a missing one is told by its exact
    120×90. Nothing looks different. **Tested:** with a decode width the
    picture is a `ResizeImage` at that width times the pixel ratio, shape
    kept; without one, the full asset. Not run on the old code: the test
    uses the new parameter. **Not checked:** sharpness on the phone.
  - **Refactor: one exercise search for the Library and the picker.** Both
    screens had their own copy of the search box state, the typing delay,
    the choice of query, the Arabic match and the sort, and the row, the
    card and the picker each built the "muscle · equipment · pattern" line;
    every fix above had to be made twice. They now share
    `library/presentation/exercise_search.dart`: `DebouncedSearch` (a
    mixin), `exerciseSource` (which query, also what Retry reloads),
    `shownExercises` (Arabic match, then order) and `exerciseDetailLine`.
    No behaviour change: every existing Library, picker and editor test
    passes unchanged; four new tests cover the shared functions.
  - **Changed: the custom timer builder.** It now shows how long the timer
    runs as it is typed ("Total 05:20 · 16 intervals"), where that was
    known only once it had started. A value out of range is marked under
    its own field ("At least 1", "At most 99") instead of in a snack bar
    that did not say which field it meant; errors show once Start or Save
    has been pressed, then follow the typing, so a half-typed value is not
    marked. Rest may be 0, a work-only timer, which the engine always ran
    and the builder refused; its formula reads "30s work × 8", not "… /
    0s rest × 8". Four new strings, en/ar; the three the snack bar used are
    removed (`timerPositiveValuesRequired`, `timerRoundsTooMany`,
    `timerPhaseTooLong`). **Tested:** the total follows the rounds; a field
    is marked only after Start and clears as it is fixed; zero rest gives a
    work-only timer and its formula. All three fail on the old code.
  - **Fixed: the completion sound and haptic could play more than once.**
    `TimerController._finish` cleared the engine first but played the cues
    unconditionally, so a second call (the last interval running out as
    End is pressed) or a `stop()` on an idle timer played them again; only
    the session write was guarded. It now returns when there is nothing to
    finish. **Tested:** three ends play the cues once and save one session
    (on the old code the haptic played three times).
    This was the last of the fourteen Library and Timer review items.
  - **Checked on the phone, 2026-11-12** (debug build of `6e1454d`, the
    owner's data, Arabic): the Library lists its 304 exercises in Arabic
    order (أرجحة…, أسطوانة…, البلانك…), equipment in Arabic in every row
    ("كيتل بل", "بار", "وزن الجسم"), the bodyweight icon on bodyweight rows,
    and the pictures sharp at the reduced decode size; the timer builder
    shows "المجموع 05:20 · 16 فترةً", and "Save preset" opens the name
    dialog filled with the Arabic formula and a 24/40 counter (cancelled,
    nothing saved). **Not checked on the phone:** an Arabic search (adb
    cannot type Arabic), filter chips, deleting a preset, starting a timer
    (it would run on the owner's phone), and TalkBack.
- Changed 2026-11-11, Workouts tab (reviewed like Home and Progress, then
  fixed one item at a time, on `workouts/review-2026-11-11`, branched from
  `home/review-2026-11-11`). **Not in the 1.0.5+6 bundle.**
  - **Performance: typing in an open workout no longer rebuilds the tab.**
    The page watched the whole draft to show the start button or the resume
    banner, and the draft changes on every weight and rep typed: each
    keystroke rebuilt the page, regrouping the entire history by month and
    the calendar's set of days with it. A small `_StartOrResume` widget now
    reads only the draft's exercise count; the page does not depend on the
    draft at all. **Tested:** with Flutter's rebuild hook, typing a weight
    and reps rebuilds neither the page nor the history list (on the old
    code the page rebuilt), and an added exercise still reaches the banner.
  - **Fixed: program failures were invisible.** If the programs failed to
    load, the row showed nothing, and the heading its "what is a program"
    line as if there were none; it now shows "Failed to load programs"
    (new string, en/ar) with Retry, and the line appears only once the
    list is known to be empty. A card waited for its program before
    opening, and a failure there escaped the tap handler unhandled, so the
    card did nothing; the wait is now capped at 600 ms and any failure is
    logged, and the page opens anyway on its own loading or error state,
    which has Retry. A double tap opened the program twice; it opens once.
    **Tested:** all three, each failing on the old code. **Found:** the
    error appears only after Riverpod's retries (see the next line).
  - **Fixed: the XLSX import.**
    - **A re-import could break every later import.** Imported workouts
      sit at 12:00 UTC on their date, and the duplicate check read "the"
      workout there with `getSingleOrNull`, which throws on two. Two get
      there when an edited file is re-imported (its changed session is
      not a duplicate, so it is added beside the old one) or when two
      sessions share a date. From then on every import of the file failed
      as "could not read". Each workout at that time is compared now.
      **Tested:** reproduced on the old code ("Bad state: Too many
      elements"); now the identical one is found and a new one is not.
    - **Size limit:** files over 10 MB (`kMaxWorkoutXlsxBytes`) are refused
      before they are read, with a message (new string, en/ar); `parse`
      checks again.
    - **Off the UI thread:** unzipping and walking the sheets runs through
      `compute`; it froze the app while a workbook was read. Matching names
      against the database stays on the main isolate. The rules are
      unchanged and every existing import test passes through the new path.
    - **Known risk, not fixed (owner's choice):** an XLSX is a zip, so a
      small file can unpack to far more than 10 MB. Checking the unpacked
      size needs the `archive` package as a direct dependency (it is
      already a transitive one, through `excel`). Only the person who picks
      the file is affected, and nothing is written before they confirm.
    - **Unchanged, noted:** re-importing an edited file adds the changed
      session beside the old one rather than replacing it.
  - **Fixed: the calendar reached one workout per day.** Tapping a day
    opened the first workout found, the latest, so a morning session on a
    two-session day was reachable only from the list. A day with one
    workout still opens it; with several, a sheet lists them ("Workouts on
    {date}", new string, en/ar), as the same rows as the history list, and
    opens the one chosen. The owner had first picked "scroll the list to
    the day"; the sheet was chosen instead because the rows are built
    lazily and vary in height, so a jump far down the list cannot land
    reliably. **Tested:** one workout opens directly (unchanged); several
    ask, and the earlier one opens (fails on the old code). Pinned clock,
    so the tests run at any hour.
  - **Changed: an open workout is resumed from a filled button.** It was a
    plain card ("Workout in progress" over "3 exercises logged · tap to
    resume"), lighter than the "Start workout" button it took the place
    of, though an open workout is the most pressing thing on the tab. It
    is now the same filled button, with play, reading "Resume workout" or
    "Resume workout · 3 exercises" (new string `trackerResumeWithCount`,
    en/ar). The three strings only the card used are removed
    (`trackerResumeSemantic`, `trackerTapToResume`,
    `trackerResumeWithExercises`). **Tested:** the button, its icon and
    that it opens the workout (fails on the old code); the count updates as
    exercises are added. **Not checked:** on the phone.
  - **Changed: program order.** The query orders by the stored name, byte
    by byte, so the user's own programs fell between the built-in ones and
    "Zeta" came before "alpha". The row now shows the user's programs
    first, then the built-in ones, each by the name shown, ignoring case;
    sorted in the widget because the shown name can be a translation. The
    review had said the order looked shuffled in Arabic: wrong, the three
    built-in Arabic names happen to sort as the English ones do (as the
    phone showed). **Tested:** alpha, Zeta, Full Body, Push / Pull / Legs
    in that order (fails on the old code).
  - **Changed: a workout with no load shows its sets, not "0 kg".** A
    bodyweight or timed-only session read "0 kg", as if nothing was done.
    Its row now shows its completed sets ("12 sets", new plural
    `trackerSetCount`, en/ar), and a screen reader hears "Workout on
    {date}, 12 sets" (`trackerWorkoutSemanticSets`). Rows with load keep
    their kilograms, and month totals are unchanged. The counts come from
    one `GROUP BY` for the whole history
    (`WorkoutDao.watchCompletedSetCountByWorkout`, provider
    `workoutSetCounts`), not a query per row; while they load, a row keeps
    its volume. **Tested:** the query (completed sets only; workouts with
    none absent) and the row (fails on the old code). **Not checked:** on
    the phone.
  - **Refactor: `tracker_page.dart` split.** 1,175 lines and 15 widgets
    became the page (scaffold, headings, calendar toggle, menus, start and
    resume; 484 lines) and three files in `tracker/presentation/widgets/`:
    `program_strip.dart`, `history_list.dart` (the list, month headings and
    the day sheet) and `history_row.dart` (a row, its title fitting and its
    date tile). The month grouping left the list's widget for a pure
    `groupHistoryByMonth` in `tracker/domain/history_grouping.dart`, with
    four unit tests (empty, months and their totals, a month in two years,
    a month's first and last minutes). Moved, not rewritten: sorted line by
    line, old and new differ only in `super.key` on the now-public
    constructors, doc comments, the grouping's signature and one line the
    formatter rewrapped. Every existing test passes unchanged.
  - **Changed: one import menu.** The Programs and History headings each
    had a "⋮" holding one rare item (CSV and XLSX import). Both are now in
    a single "⋮" in the app bar ("Import": "Import programs from CSV",
    "Import workouts from XLSX"; two new strings, en/ar), and the headings
    keep only their everyday action ("New", the calendar). The no-programs
    card keeps its own import button. The two old menu tooltips are
    removed (`trackerProgramOptions`, `trackerHistoryOptions`). **Tested:**
    one menu with both items and no section menus (fails on the old code);
    the existing import tests now open it.
  - **Fixed: the XLSX confirm dialog's dates and spacing.** It showed the
    range as ISO strings ("2026-11-04") in either language; the dates are
    formatted like every other date in the app ("4 Nov 2026", "4 نوفمبر
    2026"), keeping the workbook's calendar day (UTC midnight, formatted by
    its own fields, so no time zone moves it). The gaps use the spacing
    scale instead of literal 16 and 8. The body is its own widget,
    `WorkoutXlsxImportPreview`, so it is tested without the file picker.
    **Tested:** English and Arabic dates, and "No dates" for an empty file.
    Not run on the old code: the body was not a widget of its own then.
  - **Fixed: a history row was read twice by a screen reader.** Checked
    first, by dumping the row's semantics node: its label was followed by
    every text inside it ("Incline Press, Chest-Supported Row. Workout on
    11 Nov 2026, 1,200 kg volume", then "Incline Press, +1, 1:46 PM · 45m,
    1,200 kg"), and the time and duration were only in that second half.
    The row is now read once: the exercises, the date and volume (or
    sets), then the time and duration (`excludeSemantics`, with the tap
    action on the label, since excluding the children drops the
    InkWell's). The day sheet's rows are the same widget. **Tested:** the
    label holds everything once, without the "+1" pill, and the semantics
    tap opens the workout (fails on the old code). **Not checked:** with
    TalkBack on the phone.
  - **Changed: history loads as placeholder rows.** A spinner sat in the
    middle of the page while the rest of the app loads as shimmer shaped
    like its content. Three `WorkoutHistoryRowPlaceholder`s (date tile,
    two lines, volume) stand in now, spoken as "Loading history" (new
    string, en/ar). **Tested:** no spinner, three placeholders, the spoken
    label. Not run on the old code: the test names the new widget.
    This was the last of the twelve Workouts review items.
  - **Checked on the phone, 2026-11-11** (debug build of `1491a49`, the
    owner's data, Arabic): one "⋮" in the app bar holding both imports, in
    Arabic; the Programs heading has only "New" and History only the
    calendar; a history row is announced once, from the accessibility
    dump: all eight exercises, the date, volume and record, then "9:29 ص،
    58 د". The program order is Full Body, Upper / Lower, then Push / Pull
    / Legs: the database copy showed the first two with `is_built_in = 0`,
    which is by design (editing a built-in program makes it the user's, so
    a re-seed cannot overwrite it), so they sort as the user's. **Found,
    not changed:** `ProgramL10n.displayName` picks the Arabic name by id
    alone, so an edited and *renamed* built-in program would still show
    the built-in's Arabic name, against what `program_catalogue_ar.dart`
    documents; nothing visible with this data (the names were kept).
    **Not seen on the phone:** the day sheet, "N sets", the 10 MB message
    and the history shimmer, which this data or speed does not produce.
- Changed 2026-11-11, Home tab (reviewed like Progress, then fixed one
  item at a time, on `home/review-2026-11-11` from `main`). **Not in the
  1.0.5+6 bundle**, which was built from `a6c3305`: the next upload needs
  versionCode 7.
  - **Fixed: the streak tile could not read more than "8 wk".** It was
    counted from the week card's eight-week window, so twenty straight
    weeks showed 8. It now has its own provider,
    `dashboardStreakWeeks`, over the whole history (one row per week since
    the first workout), so a failure there costs the tile and not the week
    card. The rule itself is one function, `currentStreakWeeks` in
    `consistency_calculators.dart`, which Progress's consistency card now
    calls too: a week counts with any finished workout, and an empty week
    so far does not break the streak. Progress matched weeks by exact
    instant, Home by calendar day; the shared rule matches by calendar day,
    which is what survives a clock change. `WeekSnapshot.streakWeeks` is
    gone, so nothing can read the capped figure again.
  - **Tested:** the shared rule (empty, order, an empty week so far, a zero
    or missing week, 60 weeks, Saturday buckets, clock-change weeks) and
    the provider (20 weeks reads 20; a week off ends it; none is 0; it
    regroups when the first day of the week changes). The old figure was
    reproduced first: 20 straight weeks read 8. **Not checked:** on the
    phone.
  - **Fixed, at the owner's request: Progress's streaks were capped by the
    range.** Both were counted inside the selected range, so on "1M"
    neither could pass about five weeks, and the longest left out any run
    begun before the range. Its explainer already said "Longest streak is
    your record across your whole history". Both now count over every week
    since the first workout (`allTimeWorkoutFrequency`, one provider and
    one query that Home's tile reads too; `calculateConsistency` takes it
    as `history`, and a new shared `longestStreakWeeks`). Adherence is
    still a figure about the range. With it: `consistencySummary` now
    passes the app's clock, so "this week" no longer comes from the device
    clock while the range comes from `localNow`. The explainer said a
    streak counts weeks that met the session *target*; the app (both tabs)
    has always counted any week with a workout, so the copy was corrected
    (en, ar), and adherence is named as the figure that uses the target.
    **Tested:** 20 straight weeks read 20 on "1M" (it read 5); a ten-week
    run before the range is the longest (it read 1); both old figures
    reproduced by running the new tests on the old code.
  - **Fixed: the volume sparkline dipped at both ends.** Its eight-week
    window started at today minus 56 days, mid-week, so the oldest point
    held part of a week (a 150 kg week read 50); and its last point was
    the week in progress, low until the week ends, so the line fell every
    Monday. The window now starts on the first day of the week eight weeks
    before this one (the day chosen in Settings), and the line is the
    eight finished weeks; this week's figure is the headline beside it.
    The line is not drawn while those weeks are all zero (a first week of
    training drew a flat line along the bottom). The week card's other
    figures and "No training in the last 8 weeks" are unchanged, apart from
    that window now reaching back to the start of its oldest week.
    **Tested:** a whole first week (both its ends in, the day before out),
    this week left out, no line for a first week, Saturday weeks; all four
    failed on the old code. **Not checked:** on the phone.
    **Fixed after CI, 2026-11-11:** in a zone with daylight saving the line
    still had nine points, a zero first: the window starts at a local
    midnight, bucketed with today's UTC offset, so across a clock change
    that midnight falls an hour into the day before, a week earlier. CI's
    America/Los_Angeles run failed on it; Windows runs could not show it.
    The series now keeps the last eight finished weeks (the extra one is
    always empty: the query starts at that instant). A new test builds the
    nine weeks by hand, so it fails in every zone on the old code.
  - **Fixed: the Est. 1RM tile showed the last session, not the best.** It
    took the most-logged lift's latest session against the one before it,
    so a light day or a deload read as a lower 1RM with a red arrow (any
    0.5 kg drop), and Progress gave the same lift another number. The tile
    now shows the main lift's best estimate over the last three months
    (Progress's default range), against the best before them; under 2.5%
    either way it is flat, the threshold Progress's insights use. No arrow
    without an earlier best, or when the only comparison is the lift's
    first session (Progress words that as "since your first session").
    After three months without a lift, the main lift's all-time best, no
    arrow. Built from Progress's own providers (`loggedExercises`,
    `strengthChange` for 3M and all time); the rule is
    `pickStrengthHeadline` in `dashboard/domain/strength_headline.dart`.
    "Main lift" is now Progress's: most *sessions*, where the tile counted
    sets, so with uneven set counts the tile may name a different lift than
    before, the one Progress's lift chart opens on. Removed:
    `WorkoutDao.watchMostLoggedExerciseOneRM`, `MostLoggedOneRM` and their
    three tests. **Tested:** the rule (lift choice, the threshold both
    ways, no earlier best, first session, after a break) and the provider
    on a real database (a deload keeps 150 kg and an up arrow where the old
    tile showed 110 kg down; -1.3% is flat; a break shows the all-time
    best). **Not checked:** on the phone.
  - **Fixed: "Same point last week" lagged behind the clock.** Its cut-off
    (now minus seven days) was fixed when the query was made, and the
    provider is only remade when `localNow` changes (noon, 18:00,
    midnight). At 09:00, after saving a workout, Home still compared with
    last week up to 07:00, so a workout from 07:30 last week was left out
    and the badge read higher than it should. `watchVolumeBetween` now takes
    the cut-off as a function and reads it again on every write to the
    workouts table, so it is current whenever this week's figure changes.
    It listens before its first read, reads one at a time and drops repeat
    totals. Between writes the cut-off still moves only with `localNow`:
    with nothing saved, a workout from last week can join the comparison
    up to six hours late; this week's figure is not moving then. **Tested:**
    saving at 09:00 moves the cut-off past a 07:30 workout (it read 0 with
    the old fixed cut-off, run to check); the stream re-reads its bound on
    each write and skips repeats. **Not checked:** on the phone.
  - **Fixed: the week card failed with its optional figure.** The snapshot
    awaited the same-point figure with the two series the card is about, so
    an error in that one query showed "Could not load this week". Worse,
    Riverpod 3 retries a failed provider and keeps its `.future` pending
    while it does, so the card first sat loading through every retry. The
    snapshot now reads that figure's state: it waits only for a first load,
    and on an error it builds without it (no badge, "Last week X"), logged
    through `reportError` (debug builds only). **Tested:** the provider
    with the figure failing (it hung until the 30 s test timeout on the old
    code) and the page (the old code showed "Could not load this week").
    **Not checked:** on the phone.
  - **Open, app-wide, not changed:** Riverpod 3's automatic retry applies
    to every provider. A query that fails shows its card loading through
    the retries (riverpod 3.4.3 `ProviderContainer.defaultRetry`: up to 10
    retries for an exception, 200 ms doubling to a 6.4 s cap, about **38 s**
    in all; seen again in the Workouts tab's programs row) before the
    error and its Retry button appear. Whether to turn retry off for
    local Drift queries (which do not fail transiently the way a network
    call does) is a decision for the whole app, in `ProviderScope`.
  - **Changed: two taps lead where they point.** The "Last workout" row
    opens that workout's detail page (it opened the Workouts tab, where it
    had to be found again); with none yet it still opens the Workouts tab.
    The body-weight tile opens the weigh-in history, which also logs one
    (it opened the top of Progress, with the body chapter at its far end).
    The week card, "See all" and the other three tiles still open
    Progress, where their figures are explained. "Start from a program"
    still opens the Workouts tab and its programs row; starting a program
    from Home would need a picker, new work and not a fix. **Tested:** both
    taps (each failed on the old code). **Not checked:** on the phone (see
    the next line).
  - **Checked on the phone, 2026-11-11** (debug build of `d292027`, the
    owner's real data in the debug copy: Arabic, weeks from Saturday,
    target 3): the sparkline is eight finished weeks with the break as its
    dip; the day strip runs Saturday first, right to left, today ringed;
    "Same point last week: 9,830 kg" against 0 kg on a Wednesday morning
    (a true like-for-like ↓100%; see the open question below); Est. 1RM
    47 kg for Face Pull, the most-sessions lift, with no arrow (its only
    comparison is its first session); streak 2 weeks on Home and Progress;
    Progress's longest streak 4 weeks on both "3M" and "1M" (it was cut to
    the range before); the explainer's new wording, in Arabic; the last
    workout row opens 4 Nov's workout, the body-weight tile the weigh-ins.
    **Seen, not changed:** the Est. 1RM tile's Arabic title is ellipsized
    ("الوزن التقديري لأقصى تكرار…"); the average-duration tile reads
    14 min while the last workout was 58 min, which looks like short
    durations in the imported data, not checked further. **Open question
    for the owner:** with nothing yet this week, the badge is a red
    "↓100%" whenever last week had trained by the same point; correct, but
    it reads as a failure on a rest morning (answered the same day: keep
    it). **Not checked:** TalkBack.
  - **Refactor: `dashboard_page.dart` split, as Progress was.** 1,116
    lines and 20 widgets became the page (scaffold, greeting, wide rows;
    140 lines) and four files in `dashboard/presentation/sections/`:
    `today_card.dart`, `week_section.dart`, `progress_section.dart` and
    `recent_section.dart`. Their four entry widgets are public
    (`TodayCard`, `ThisWeekSection`, `ProgressSection`, `RecentSection`);
    everything inside them stays private. The code was moved, not
    rewritten: sorted line by line, old and new differ only in the
    `super.key` the now-public constructors take. The week badge's rule
    left the widget for `WeekSnapshot`: `comparedWithKg`, `volumeChange`
    and `volumeChangePercent`, each unit-tested; the badge reads them and
    behaves as before. **Tested:** every existing Home test passes
    unchanged, and five new tests cover the rule.
  - **Removed: dead code for a Library card Home no longer has.**
    `dashboardLibrarySummaryProvider`, `ExerciseDao.watchLibrarySummary`
    (a watched `SELECT` of the whole exercise table) and `LibrarySummary`
    were read by nothing in `lib/`; their two tests went with them, the
    only thing that used them. Nothing on screen changes.
  - **Owner's decision on the week badge:** keep showing the real status,
    "↓100%" included, when nothing is logged yet this week; it is not to
    be hidden until the first workout.
  - **Added: the week card says when there has been a break.** With
    neither this week nor last week trained, the card had no badge (both
    zero) and no caption (last week's total zero): a break of two to seven
    weeks left it silent ("No training in the last 8 weeks" only comes
    after eight). It now reads "No workouts for N weeks" (new string,
    en/ar with Arabic plurals), N counting the empty weeks in a row, this
    one included (`WeekSnapshot.weeksWithoutWorkouts`). Counted by
    sessions, not volume, so a week of timed sets only is not a break.
  - **Fixed: the badge's percentage has a ceiling.** Past 999% it reads
    "999%+" (`WeekSnapshot.maxShownChangePercent`): a first workout against
    a few kilos at the same point last week read "14900%".
  - **Fixed: the session goal showed 3 before the real target.** The
    target was read as the profile's `.value`, so the card showed the
    default "x / 3" until the profile arrived. The card now waits for the
    profile (it shows its loading state); a profile that fails to load
    falls back to `defaultWeeklySessionTarget`, Progress's constant, instead
    of a second literal 3. **Tested:** the break count (a break, this week
    only, back this week, nothing in the window, timed sets), both
    languages, the caption on the page, 999%+ and 999%, the goal while the
    profile is loading. Not run on the old code: the tests use the new
    field and string. **Not checked:** on the phone.
  - **Changed (owner's choices): the start card and the fourth tile.**
    - The start card's caption says how long ago, in calendar days: "Last
      workout: 7 days ago" (today / yesterday / N days ago; new plural
      string `dashboardDaysAgo`, en/ar). It gave the date, which the
      Recent row under it also gives. Days are counted on dates, not
      hours (`calendarDaysBetween`, on UTC dates so a clock change cannot
      lose a day). Progress's hero keeps its date.
    - The bolt icon beside the start card's headline is gone, and with it
      the play arrow it became during a workout; the "IN PROGRESS" label
      already says that.
    - The "Average duration" tile is now "This month": finished workouts
      since the 1st (`WorkoutDao.watchFinishedWorkoutCountSince`, one
      `COUNT`), opening the Workouts tab. The all-time average barely
      moved and read 14 min beside a 58-minute last session with the
      owner's imported data. Removed with it:
      `dashboardAverageWorkoutDurationProvider`,
      `WorkoutDao.watchAverageDurationSeconds`, its two tests and the two
      strings. **Tested:** the count (finished only, the 1st included),
      the tile starting again on the 1st with the app open, calendar days
      (same day, across midnight, a week, a month boundary, clock-change
      weekends), both languages, and the page (tile titles, caption, no
      icon). **Not checked:** on the phone.
  - **Changed: Home for someone who has never finished a workout.** It was
    five empty states at once: "No training in the last 8 weeks" (implying
    some before) with a caption about "older history", three tiles each
    asking for a workout, and a "Last workout: Nothing yet" row. Now the
    week card reads "Your first week starts here" (new string, en/ar) above
    the goal and the day strip; Progress shows only the body-weight tile,
    full width (a weigh-in needs no workout); Recent is gone unless a timer
    has been used. One signal decides it, `dashboardIsNewUser` (from
    Progress's `firstWorkoutAt`, the first finished workout), false while
    loading or on an error so a returning user never sees the welcome
    flash by. **Tested:** someone new (fails on the old code), new with a
    timer used (fails on the old code), and back after 90 days (unchanged:
    the old wording and all four tiles). **Not checked:** on the phone
    (the debug copy has workouts, so the welcome cannot show there).
  - **Checked on the phone, 2026-11-11** (debug build of `0ec3bd1`, the
    owner's data): the start card reads "آخر تمرين: قبل 7 أيام" (4 Nov
    to 11 Nov) with no icon beside the headline; "This month" reads one
    session, matching the history's single November workout, and opens
    the Workouts tab; the week badge's 9,830 kg is 31 Oct (3,075 kg) plus
    4 Nov (6,755 kg), last week from Saturday to the same moment. Not seen
    on the phone: the break caption, "999%+" and the welcome, which this
    data does not produce.
  - **Performance: the start card no longer rebuilds while a workout is
    typed in.** It watched the whole draft, which changes on every weight
    and rep entered, while the workout page sits on top. It now selects
    the two numbers it shows (`draftCounts`: exercises and completed
    sets, a record compared by value), so it rebuilds only when a draft
    opens or closes, an exercise is added or removed, or a set is ticked.
    Nothing on screen changes. **Tested:** the selection hears ticking,
    not typing (`draft_counts_test.dart`). **Reasoned, not tested:** that
    the card uses it, from the code. This was the last of the twelve Home
    review items.
- Changed 2026-11-10, Progress tab (reviewed, then fixed one item at a
  time; commits `a6c7e51`..`ecb2ac0` on `recovery/2026-10-22`). **Not in the
  1.0.4+5 bundle**, which was built from `eafe670` before any of it: the
  next upload needs versionCode 6.
  - **Wrong figures fixed.**
    - Strength change compared the latest session with every earlier one,
      so any session that was not a new best read red. It is now the
      range's best against the best from any time before the range. A lift
      with nothing before the range is compared with its first session in
      it, and the row says "first session: X" and the insight "… since
      your first session" (owner's decision). Copy in both languages.
    - 1RM record dots were judged inside the visible range, so every
      chart's oldest point was a "record"; they are judged against all
      history now. The chart also silently kept only the newest 50
      sessions; it keeps all of them.
    - "Per week" divided by the calendar weeks a range touches (a 14-day
      range is usually three); it divides by the range's length. The week
      in progress no longer counts as a missed target from its Monday, and
      the insights ignore it.
    - A break inside the range now counts: someone who trained before the
      range is averaged over all of it, and a range with nothing in it
      after a break shows zero weeks and "Last workout: …" instead of the
      new-user empty states (`watchFirstWorkoutAt`, `watchLastWorkoutAt`,
      `fillEmptyRange`).
    - Range windows, body weight and the weekly target went stale while
      the tab stayed open; they follow `localNowProvider` and the data.
    - Effort is averaged per rated set, like rest.
  - **Clearer page.**
    - One heading per section: the large chapter headings are gone (the
      pinned tabs name the chapter; screen readers still get a header).
    - The personal-records insight is removed (it repeated the hero), and
      the strength insight needs a 2.5% change, worked out from Epley (one
      more rep is 1/(30+reps)).
    - Value axes are round in the reader's unit (pounds included), and the
      weekly bar charts have one.
    - A 0% change reads "unchanged".
    - The lift picker is a searchable sheet of logged lifts.
  - **Code.** Scrolling and logging no longer rebuild the whole page;
    calculations live in `domain/` with tests; the 2,690-line page is split
    into chapter libraries (docs/widgets.md).
  - **Checked on the SM N970F (debug copy)**, Arabic: light and dark,
    kilograms and pounds, and with the owner's real data imported. That
    check found two bugs, both fixed: the volume-trend insight went silent
    on "Year" because empty weeks before the first workout filled its
    earlier half, and two screen-reader faults (the lift picker could not
    be pressed, axis ticks were read as bare numbers).
  - **Real data in dark mode and pounds, checked the same day:** every
    chapter reads correctly. It found body weight shown as "207.23 lb"
    (94 kg converted, a precision no scale has): body weight now shows at
    most one decimal in either unit (`UnitFormatters.bodyWeight`) on
    Progress, the Home tile, the measurement rows and Personal details.
    The 1RM chart's tooltip said "96.25 kg" under a "96 kg" headline; it
    is rounded like the headline now.
  - **Not checked:** TalkBack gestures and reading order (only the labels
    it would read).
  - **Found on Home with the same data, then fixed (owner's choice):** on
    a Tuesday with no workout yet, this week's volume read "0 lb ↓100%",
    because the badge compared this week so far with all of last week and
    was red from every Monday. It now compares with last week up to the
    same moment (`watchVolumeBetween`, `dashboardLastWeekToDateVolume`),
    and the caption says "Same point last week: X" ("في مثل هذا الوقت
    الأسبوع الماضي"). With nothing by that point last week there is no
    badge and the caption is last week's total. Seen on the phone: the
    caption reads 3,075 kg, last Tuesday's volume by the same hour, where
    the badge was measured against the whole week's ~9,800 kg. The
    "same moment" follows `localNowProvider`, so it can lag by a few
    hours.
- Changed 2026-11-05, Progress tab:
  - **Wrong data fixed.** Effort, rest, session volume and weekly-by-muscle
    were tables that printed the first 8 or 12 rows of an oldest-first
    query, so a three-month view showed the sessions from three months ago
    and never the newest. They are charts over every session now. The
    smoothed lines no longer dip below real values
    (`preventCurveOverShooting`), a series of equal values is drawn
    mid-chart instead of on the bottom edge, and axis dates no longer
    overprint in Arabic. Muscle-group names and the insight's exercise name
    are translated.
  - **Layout.** The range and four chapter tabs (Strength, Volume, Habits,
    Body) are pinned above the scroll view; a tab scrolls to its chapter and
    follows the reader. Est. 1RM and session volume share one card with a
    switch, as do effort and rest; tapping a muscle group shows its weeks.
    New shared control: `SegmentedPills` (docs/widgets.md).
  - No query, provider or schema changed. Review pictures of the whole
    page: `flutter test test/golden/progress_review_golden_test.dart
    --update-goldens --run-skipped`, output in `build/progress_review/`.
  - **Not done:** a per-session value is now reachable by touch (tooltip)
    and summarised for screen readers (latest, lowest, highest), but is no
    longer listed row by row. Weekly bar charts still have no value axis
    (done 2026-11-10, with the same screen-reader summary).
- Changed 2026-11-05, Home tab:
  - **Figures.** The Est. 1RM tile printed two decimals ("96.25 kg") where
    Progress shows the same estimate as "96 kg"; it is rounded the same way
    now. A timer shorter than a minute read "0m"; timers show mm:ss.
  - **This week.** The session count was on the card three times (goal,
    day checks, a "Sessions" stat). The stats row is gone: last week's
    volume sits under this week's, and the streak is a Progress tile. The
    goal is one segment per target session. The day strip marks today with
    a ring and draws days still to come as outlines, so they no longer look
    like missed days.
  - **Start card.** Its caption says when the last workout was; "Start from
    a program" is a text action instead of a second outlined button.
  - **Progress.** Two rows of two tiles (Est. 1RM, body weight, streak,
    average duration) in place of two tiles and a lone full-width one.
    (The average duration became "This month" on 2026-11-11.)
  - No query or provider changed. **Not checked:** tablet width on a
    device; TalkBack.
- Changed 2026-11-05, Workouts tab:
  - **Programs are one row of cards** that scrolls sideways (name and
    number of days), not a column of full-width cards. Three programs, the
    number the app ships with, took most of the first screen and left
    History two-thirds of the way down. The heading's explanation shows
    only while there are no programs. The built-in descriptions, which
    repeated the name, are no longer on the cards (they are on the
    program's page).
  - The Start button carries the same plus icon as the dashboard's.
  - **Large text:** a month heading's summary ran off the screen when the
    two halves did not fit on one line; it wraps now. A history title's
    "+N" pill is dropped when the row is too narrow to hold it. Both found
    by a test at 1.6x text.
  - History rows, the calendar and both import menus are unchanged.
    **Not checked:** many programs on a device; tablet width.
- **Version 1.0.5 (versionCode 6), 2026-11-10.** Bumped for the next Play
  upload: the Progress review series and the fixes after it (`a6c7e51`..
  `21560ad`, listed above), and Home's week badge. Whether 1.0.4+5 was ever
  uploaded is not recorded here; 6 is higher than either. Merged to `main`
  with PRs #2 and #3. Build with `scripts/build_android.sh bundle`; keep
  `build/symbols/1.0.5+6` with it. The same **before a wide rollout**
  points as 1.0.4 apply (image terms, a Play testing track on a phone).
- **Version 1.0.4 (versionCode 5), 2026-11-05.** Bumped for the next Play
  upload: exercise pictures and the picture swiper, the Progress, Home and
  Workouts restyles, and the fixes listed above since 1.0.3. Build with
  `scripts/build_android.sh bundle`; keep `build/symbols/1.0.4+5` with it.
  **Before a wide rollout:** read the ChatGPT and Gemini terms for the
  three exercise pictures (ASSETS-LICENSE.md), and try the build from a
  Play testing track on a phone, since a locally signed build cannot
  update the Play install.
- **Parked by the owner, 2026-11-05:** "EZ bar wide-grip upright row" is
  not in the catalogue (only the narrow-grip Upright Row). The programme
  workbooks list "Wide Grip BB Upright Row (last resort)" as an
  alternative. Proposed and not started: add "Wide-Grip Upright Row" as a
  fourth exercise written for the app.
- **Open, found 2026-11-05:** in Arabic, the Library list shows equipment
  in English ("Bodyweight", "Machine") in each row's subtitle; the detail
  sheet translates it.
- Fixed 2026-11-03: the dashboard greeting, date and week windows went stale
  while the app stayed in memory (seen on the phone as "Good evening, Friday
  30 Oct" on Tuesday 3 Nov morning). They now follow `localNowProvider` /
  `todayProvider` in `core/services/clock.dart`. The Tracker calendar's
  visible month, "today" ring and history-row highlight had the same
  pattern and use the same providers now. **Not audited:** other
  `DateTime.now()` reads in Progress and body-metric widgets. (Progress's
  were fixed 2026-11-10: every range query takes its window from
  `progressSinceProvider`. The body-metric editor's default date is still
  read when it opens, which is what it should be.)

Checked 2026-09-20, not copied from old notes:

- `flutter analyze --fatal-infos --fatal-warnings`: **no issues**.
- `flutter test`: **438 passed, 1 skipped, 0 failed** (the README's 423 was stale).
- `targetSdk` resolves to **36** with the installed Flutter 3.47.5, which meets
  Google Play's Aug 31 2026 requirement for new apps.
- The app is feature-complete. What is missing is **release plumbing**, one
  timer gap, and an untested accounts backend. Nothing else in the old plan
  blocks a first release.
- `supabase.json`, `android/key.properties` and the upload keystore were
  missing on 2026-09-20 (the app was originally built on a Linux server and
  these files are gitignored). **Update 2026-09-21:** all three are now on
  this machine. The keystore is the original key (alias `fittrack_upload`,
  created 2026-08-26); the properties file arrived as `key.properties.txt`
  and was renamed, because Gradle reads only `key.properties`.
- No physical device is attached. **Update 2026-09-21:** the `atco_test`
  emulator cannot boot on this machine either: its AVD definition exists but
  the Android 35 `google_apis` x86_64 system image is not installed, and
  there are no `cmdline-tools` to install one. C6 and S1 need either that
  SDK download (about 1.5 GB) or a physical Android phone over USB.
  Everything timer- and notification-related has so far been seen on an
  emulator on another machine only.

## The one constraint code cannot remove

A personal Play developer account created after 13 Nov 2023 must run a
**closed test with at least 12 testers opted in for 14 continuous days**
before it may apply for production access
([Play Console Help](https://support.google.com/googleplay/android-developer/answer/14151465)).
Organisation accounts and older personal accounts are exempt.

So "finished in two days" means: **signed build, listing, policy pages and
the closed test all live by the end of Day 2.** Public availability is then
14 days plus Google's review away. If Day 2 ends with 12 testers opted in on
Tue Sep 22, the earliest production application is Tue Oct 6.

- [ ] **me** First thing: open Play Console and note the account type and its
      creation date. If it is an organisation account, or a personal account
      from before 13 Nov 2023, the 14-day wait does not apply and this plan
      ends in a production release after Day 2 plus review.

## Decisions (defaults apply unless you say otherwise)

| # | Decision | Default | Why |
|---|---|---|---|
| D1 | iOS | **Not in v1** | No Mac, no $99 enrolment, CI iOS job never run |
| D2 | Telemetry / crash SDK | **None** | Privacy policy and listing already say "none"; Play Console *Android vitals* gives crash rates |
| D5 | Web | **Not a launch target** | Persistence never verified |
| D6 | Accounts at launch | **Keep them**, gated on the Day 1 end-to-end test (C4) | Fallback below |
| D7 | `USE_EXACT_ALARM` | **Keep** | Timer apps are an accepted use; if Play rejects it, delete the two manifest lines and alerts become inexact |

**D6 fallback.** If C4 is not passing by end of Day 1, ship v1.0 without accounts:
the release build hides Account, Backup and the welcome sign-in buttons, and
they return in 1.1. That is a scope cut and an ADR-8 change, so it needs your
approval before I touch code.

## Day 1 — make the build shippable

Lead-time items first; they cost calendar time, not effort.

- [ ] **me** **A0** On the Linux server, in the Ironyx checkout: run
      `git status` and `git log origin/main..HEAD --oneline`. Anything listed
      is work that GitHub (and therefore this machine) does not have; push it
      or tell me before we build on this checkout. Then copy the three
      gitignored things across, from a PowerShell in `F:\Ironyx` (not
      `F:\...` as the target: `scp` reads the drive letter as a host name):
      `scp USER@SERVER:~/Ironyx/supabase.json .` and
      `scp USER@SERVER:~/Ironyx/android/upload-keystore.jks android/` and
      `scp USER@SERVER:~/Ironyx/android/key.properties android/`
      (adjust the remote path). These carry passwords, so copy them with `scp`
      rather than pasting them into a chat. If the keystore is found, A3 is
      unnecessary; just back it up.
      *2026-09-21: `supabase.json`, the keystore and `key.properties` are
      here (the properties file needed renaming from `.txt`). Still open:
      the `git status` / `git log origin/main..HEAD` check on the server, and
      backing up the keystore and `key.properties` to two places.*
- [x] **me** **A1** Create the Play developer account ($25) and start identity
      verification. This can take days. Everything in Day 2 that uses the
      Console waits on it.
      *Done, noted 2026-11-14: the account exists; builds have been on a
      Play track since 1.0.3 (installed from Play on 2026-10-24).*
- [ ] **me** **A2** Line up **15+ testers** with Gmail addresses (12 must stay
      opted in for 14 days; 3+ spare for drop-outs). Ask today so they can opt
      in on Day 2.
      *2026-11-14: the closed test is on day 10 (owner-reported). How many
      testers are opted in is not recorded here; the box stays open until it
      is.*
- [x] **me + dev** **A3** *Not needed: A0 found the original keystore
      (2026-09-21).* Only if A0 did not find the original keystore:
      generate a new upload key: `keytool` from
      `C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot\bin` (not on PATH),
      recipe in `SETUP.md` §5. You choose the passwords; they stay in the
      gitignored `android/key.properties`. **Back up `upload-keystore.jks` and
      `key.properties` to two places the moment they exist.** Losing the key
      means never updating the listing.

Code and configuration:

- [x] **dev** **C1** Timer end notification (done 2026-09-20, commit `c9ae406`).
      `_rescheduleBoundaries` scheduled only phase *starts*, so a locked phone
      went silent when the final interval ended. It now also schedules a
      "Timer complete" notification for the total end through a new
      `NotificationService.scheduleCompletion` (own id, the existing
      `timer_complete` channel), with English and Arabic strings. It is
      rescheduled on resume and skip, cancelled by `cancelAll` on pause and
      finish, and skipped without notification permission. Five new tests in
      `test/unit/timer_controller_test.dart`; four fail against the old
      controller. Analyze clean. **Still emulator/device-unverified:** the
      alarm actually firing while backgrounded is part of C6.
- [x] **dev + me** **C2** Host the privacy policy and a delete-account page.
      **dev, done 2026-09-20 (commit `d3f36a9`):** `docs/_config.yml` (theme, and
      hides the internal docs), `docs/index.md`, `docs/delete-account.md`, and
      front matter on `docs/PRIVACY_POLICY.md`. **me, still to do, after the
      commit is pushed:** repo Settings → Pages → Deploy from branch → `main`
      → `/docs`. URLs then become `https://soshe90.github.io/Ironyx/privacy/`
      and `https://soshe90.github.io/Ironyx/delete-account/`. Open both in a
      browser before pasting them into Play Console; I could not render Jekyll
      locally, so the first load is the real test.
      *Done, checked 2026-11-14: both URLs answer 200 and GitHub's Pages
      deployment ran on the last push to `main`. The rendered pages were not
      read today.*
- [ ] **me** **C3** Supabase project, all four:
      1. Confirm the `backups` table and `delete_my_account()` exist (run
         `docs/cloud_backup_setup.sql` if unsure).
      2. Authentication → URL Configuration: add `com.soshe90.ironyx://login-callback`
         to Redirect URLs and move Site URL off `http://localhost:3000`.
      3. **Custom SMTP.** Supabase's built-in sender only delivers to your own
         team members and is capped at about 2 emails an hour, so sign-up and
         reset emails would never reach a tester. Fastest free route: Gmail
         with an app password (`smtp.gmail.com`, port 465, from
         `mustafa.salih15@gmail.com`; needs 2-step verification on).
         Source: [Supabase SMTP docs](https://supabase.com/docs/guides/auth/auth-smtp).
      4. Copy the project URL and anon key into `supabase.json` (see
         `supabase.example.json`; gitignored).
      *2026-09-21 checked over the API with the new `supabase.json` (valid,
      gitignored, publishable key, URL matches the project). Project is
      reachable; email sign-in on, sign-ups on, **email confirmation
      required**. `backups` exists and **RLS is on** (an anonymous write is
      refused with 42501). **Not confirmed:** `delete_my_account()` — the
      anonymous lookup says "not found", which is also what a function that
      is hidden from `anon` can look like, so re-run
      `docs/cloud_backup_setup.sql` (idempotent) and check it in C4. Custom
      SMTP and the redirect URL are dashboard settings I cannot see.*
      Note: the privacy policy named Supabase as the only third party, and
      whichever SMTP provider you pick sends the emails. **dev, done
      2026-09-21:** `docs/PRIVACY_POLICY.md` now says sign-up and reset emails
      go through an email-sending service acting on our behalf (provider-neutral,
      so it stays true for Gmail or any other SMTP); "Last updated" is
      September 21, 2026.
- [ ] **dev + me** **C4** Accounts end to end on the release build (emulator is
      fine). Sign up → confirmation email arrives → tapping the link reopens the
      app signed in → Back up now → clear data → Restore → Forgot password →
      reset link → Delete account (and confirm the auth user is gone in the
      dashboard). About 1.5 h. **Decision point at 6 pm: if any step is still
      broken, invoke the D6 fallback.**
      *2026-09-21 split:* the **server half** needs no device and can be run
      by API once C3 is done: sign up a test address, confirm it by clicking
      the mailed link (the account confirms on Supabase's side even though the
      browser cannot open the `com.soshe90.ironyx://` redirect), sign in, write
      and read a backup as that user, call `delete_my_account`, then confirm
      sign-in fails and the `backups` row is gone. That proves SMTP, RLS and
      the delete function. The **app half** (link reopens the app signed in,
      Restore after clearing data, the reset-password screen) still needs a
      device. Code review of `SupabaseAuthService` and the deep-link wiring
      found no defect. Tester tip: open the confirmation link on the phone
      that has the app installed, or it cannot hand back to the app.
      Verification query for the delete function, to run after the SQL:
      `select prosecdef, has_function_privilege('authenticated','public.delete_my_account()','execute') as auth_can, has_function_privilege('anon','public.delete_my_account()','execute') as anon_can from pg_proc where proname = 'delete_my_account';`
      Expect `true / true / false`.
- [x] **dev** **C5** Signed bundle. `scripts/build_android.sh bundle`, then
      `keytool -printcert -jarfile <aab>` must show the upload key, not
      "Android Debug". Copy `build/symbols/<version>` somewhere durable (it is
      gitignored; without it that build's crashes cannot be read). Build release
      only with `supabase.json` present, or accounts are silently off.
      *Done 2026-09-21:* `build/app/outputs/bundle/release/app-release.aab`
      (87.7 MB, 1.0.0+1) is signed with the upload key (SHA-256
      `57:08:11:C8:EC:BF:DD:43:D2:0B:FA:FA:63:B0:80:62:5C:9A:57:05:2B:55:07:B3:C3:3A:BE:79:D7:F7:7D:90`,
      matching `fittrack_upload`). On this machine the build needs
      `scripts/build_android.sh bundle -P kotlin.incremental=false`, because
      the pub cache is on `C:` and the repo on `F:` (SETUP.md §6). The
      release APK from the same flags has the Supabase host compiled in, so
      accounts are on. **Still to do (me):** copy `build/symbols/1.0.0+1` and
      the keystore + `key.properties` to durable storage.
- [ ] **me + dev** **C6** Smoke test of the *release* build. On a physical
      device if you have one, otherwise the emulator; record results here.
      **Blocked 2026-09-21:** no working Android target on this machine (see
      "Where the app really stands"). The release APK is built at
      `build/app/outputs/flutter-apk/app-release.apk`; plug in a phone with
      USB debugging on, or approve the emulator image download, and the rest
      is `adb install` plus the checks below.
      - [ ] Cold start to dashboard, first launch after install (seeding 301
            exercises); note the time.
      - [ ] Log a workout, force-kill the app mid-workout, relaunch: draft
            restored.
      - [ ] Timer (Tabata): background, then lock the screen; phase alerts
            arrive on time and the **end notification arrives** (C1). Deny
            notification permission once and confirm the timer still works.
      - [ ] Export then import round trip; Delete all data then relaunch.
      - [ ] Arabic (RTL), dark mode, and 200% font scale on Dashboard and
            Active workout: no clipped digits.
      - [ ] TalkBack: 10 minutes on Active workout and Timer.
      *2026-09-29, automated on the LMR LX9 (Android 12) over USB with
      `scripts/run_device_tests.sh` (debug build, 26 journeys in
      `integration_test/`, all passing). Covered: first launch seeds 301
      exercises in ~4.5–4.9 s; draft survives a simulated kill; timer
      alarms really queued with Android (3 boundaries + completion) and
      cleared on pause/end; 400 workouts / 6,400 sets export in ~0.4 s
      (4 MB) and import in ~2 s; Arabic, 200 % text and dark mode lay out
      without overflow. **Found and fixed:** the timer never finished on a
      real device (just_audio's `play()` never completes at a clip's end, so
      the screen stayed open and the session was never saved), and the
      Delete-all dialog overflowed with the keyboard up. Both are in the
      working tree, **not** in the 25 Sep release APK. Still manual: the
      *release* build, a real force-kill, locked-screen alert timing,
      denied notification permission, TalkBack.*
      **Warning:** on 2026-09-29 an on-device test run uninstalled the
      release app and its data. Debug builds now use
      `com.soshe90.ironyx.debug`; run device tests only through the script,
      which refuses while the release app is installed.
      *2026-10-22: the SM N970F (Android 12) ran the debug-build workout
      journey: 9/9 passed, including immediate Finish after typing reps and
      two rapid Finish taps. The discard journey's old assertion was updated
      to the current immediate-discard/Undo behavior. This did not test the
      release build, real force-kill, locked-screen alerts, denied permission,
      export/import, Arabic layout or TalkBack; C6 stays open.*
      *2026-10-22 release-build check on SM N970F: `scripts/build_android.sh
      apk -P kotlin.incremental=false` built 1.0.2+3 with Supabase defines,
      release minification and 15 packaged native libraries confirmed stripped.
      The APK's upload-key signer SHA-256 begins `57:08:11:C8`, but the
      already-installed `com.soshe90.ironyx` 1.0.2+3 APK's signer begins
      `5D:8A:EA:72` (checked with `apksigner` after pulling its base APK).
      Android cannot update an installed app with a differently signed APK;
      uninstalling would erase local data. Nothing was installed or cleared.
      Release runtime checks remain open until a separate device/emulator is
      available, or the owner confirms a verified backup and explicitly
      authorizes a destructive reinstall. The debug integration test is not
      a substitute for release-build testing.*

Day 1 exit: a release-signed AAB that passed C4 and C6, and testers lined up.

## Day 2 — store, upload, start the clock

- [ ] **me + dev** **S1** Screenshots: at least 6 phone screenshots via
      `adb exec-out screencap`, in the order in `docs/STORE_LISTING.md`
      (active workout, progress chart, program detail, data management,
      dashboard, library). English light and dark; an Arabic set of at least 4.
      Populate demo data first so charts have a trend.
- [ ] **dev** **S2** Feature graphic, 1024×500 (Pillow is installed): brand
      navy `#0B1628` and teal `#38D6C0`, the icon, and 2 or 3 of the
      screenshots. You approve before upload. The 512×512 icon for Play is
      `assets/branding/ironyx-icon-512-opaque.png` (the other two masters
      have transparent corners; do not upload them).
- [ ] **me** **S3** Play Console: create the app (Free, Health & Fitness) and
      fill the forms. **dev, done 2026-09-21:** the exact answers are a
      form-by-form table in `docs/STORE_LISTING.md` ("Play Console answers"),
      with `(verify)` wherever it names a console label from memory; the
      "delete your account" sentence is already in the description, gated on
      C4. Target audience is recommended as **18 and over**, not "13+", to stay
      out of the Families policy; say if you want otherwise. The inputs are:
      - Listing text from `docs/STORE_LISTING.md`, plus the one line it
        recommends adding: *"You can delete your account and cloud backup from
        inside the app."*
      - Privacy policy URL and account-deletion URL from C2.
      - **Data Safety:** email and password (Supabase Auth); with backup, the
        training database as health and fitness data; encrypted in transit;
        deletable in-app and by request; nothing sold or shared for ads.
      - Health apps declaration; IARC questionnaire; target audience "not
        directed at children under 13"; ads: none; app access: no login
        required.
      - **Exact alarm declaration:** core function is the interval/rest timer
        firing phase-change alerts while the app is backgrounded.
      *2026-11-14: the app exists in Play Console and a closed test is
      running, so at least part of this is done. Which forms are complete is
      not recorded here; the box stays open until it is.*
- [x] **me** **S4** Upload the signed AAB to a **Closed testing** track, add
      the tester list, roll out, and send the opt-in link. Testers must opt in
      *and* install; the 14-day clock needs 12 of them staying opted in.
      *Done, noted 2026-11-14: the closed test is running and reached day
      10 today (owner-reported). The 12-tester count is the owner's to
      confirm in Play Console.*
- [ ] **dev** **S5** Docs: update `README.md` (status, 438 tests, pointer to
      this file), `docs/STORE_LISTING.md` status line, and commit.
      *2026-09-21: README, STORE_LISTING, SETUP and the privacy policy are
      updated in the working tree. Not committed or pushed yet; the Pages
      toggle in C2 needs the push.*

Day 2 exit: build in closed testing, 12+ testers invited, policy pages live.

## After Day 2 — waiting time, not work

- **Days 1–14 of the closed test:** keep 12+ testers opted in; read Play
  Console → Android vitals and tester feedback; fix real bugs and upload
  1.0.x to the same track (versionCode must increase).
- **About Oct 6:** apply for production access; Play asks about the testing
  you did, so answer with real feedback.
  *2026-11-22: applied and refused ("more testing required"). Google
  asks for 14 more days of closed testing with 12+ testers from the
  review date, so the next application is about 2026-12-06. Opt-ins
  alone were not enough: testers must install and use the app, and
  updates should answer their feedback (entry at the top).*
- **Then:** Google's first-release review (can take several days). Only after
  it is live: announce it, following each community's self-promotion rules.

## Deliberately not in this plan

Each of these was in the archived plan. None is needed for a first release,
and none should be started before the closed test finishes:

iOS and TestFlight, web build QA, Sentry or any analytics, landing website and
newsletter, Product Hunt and Reddit launches, blog posts, golden-image
refresh, coverage targets, performance profiling beyond the C6 stopwatch check,
the 12-week time-tracking table, per-table cloud sync, premium and in-app
purchases, the `WorkoutXlsxImportService` per-row duplicate query, the
unreproduced A2.14 delete-all race, and the "remove local data on sign-out"
question.

## Product research backlog — 2026-10-22 (not part of the two-day finish)

Read-only market and repo review. **No feature below is approved for implementation.**
Finish C4/C6 and the closed test before expanding scope; use tester evidence to
choose one improvement at a time. Sources describe competitor *claims*, not
hands-on verification. US advertised prices are not verified checkout prices.
The store listing is still a draft, not proof of actual users or positioning.

### Current product and positioning

- **Verified in repo:** unpublished, Android-first offline strength-training
  log: five areas (Home, Tracker, Library, Timer, Progress); sets/reps/weights,
  reusable programs, 301 seeded exercises, progress charts, English/Arabic,
  versioned export/import and optional account/manual one-slot cloud backup.
  Local SQLite is the source of truth; backup/restore **is not sync**
  (`README.md`, `docs/ADR.md` ADR-1, 3, 7, 8).
- **Assumed audience, to validate:** adults following repeatable lifting plans
  who want fast set entry, previous-session context and reliable gym-time use
  without a network or mandatory account. No customer research establishes the
  segment size, retention, willingness to pay or reasons to switch.
- **Proposed positioning, not approved store copy:** “Ironyx is a focused
  workout log for lifters who want to follow their plan, record every set, and
  understand their progress—even without a connection. Training stays on your
  device by default, with export and optional manual backup under your
  control.” Never imply automatic protection, multi-device sync, AI coaching,
  iOS/web support at launch, or exclusive Arabic/offline capabilities.
- **Verified limitations:** C4 still needs the real account/backend journey;
  C6 still needs release-build device checks; S1 needs store screenshots.
  Account backup contains training and profile data, is manual and last-write-
  wins; restore replaces local user data. Gzip is not client-side encryption.
  Uninstalling without a file export or successful backup can lose history.
  Web persistence and iOS operation are unverified (`docs/ADR.md`, `SETUP.md`).
  CSV program import has a specified format; XLSX history import targets a
  particular workbook layout, not arbitrary competitor exports (`README.md`).

### Competitor watchlist and source notes

Checked 2026-10-22: public US store listings, official pages and displayed
reviews. Product descriptions, UI imagery and release notes are developer
claims; no competitor app was installed. Prices, offers, review selection and
features may change by region/date. **Do not claim “only offline” or “only
Arabic”: Hevy lists Arabic, and Hevy, Alpha Progression and Boostcamp advertise
some offline logging; FitNotes is already free and ad-free on Android.**

| Comparator | Relevant offering / AI evidence | Advertised US price and recent update | Evidence |
|---|---|---|---|
| Strong (direct) | Focused routines, previous workouts, timer, charts, Watch, sync; no native-AI claim established | Free unlimited workouts/3 custom routines; Pro $4.99/mo or $29.99/yr advertised (other purchase entries exist). iOS 6.5.1, Oct 8: sign-in/sync fixes | [App Store](https://apps.apple.com/us/app/strong-workout-tracker-gym-log/id464254577) |
| Hevy (direct/social) | Sets, routines, charts, friends, desktop/watch, advertised offline; Trainer guidance has unverified generation method; **iOS lists Arabic** | Pro entries include $2.99/mo, $23.99/yr, $74.99 lifetime; another monthly entry exists. iOS 3.2.2 around Oct 21: notes update | [App Store](https://apps.apple.com/us/app/hevy-workout-tracker-gym-log/id1458862350), [site](https://www.hevyapp.com/) |
| FitNotes (direct/lean Android) | Daily exercise → save sets → history, timer, routines, backup, CSV; no native-AI claim established | Core free/no ads; Play displays Oct 24, 2025 update; iOS not planned per developer | [Play](https://play.google.com/store/apps/details?id=com.github.jamesgay.fitnotes&hl=en_US&gl=US), [quick start](https://www.fitnotesapp.com/quick_start/), [FAQ](https://www.fitnotesapp.com/faq/) |
| JEFIT (broad planner) | Large exercise/program catalogue, Wear OS, charts; markets AI adaptive plans and weight/rep suggestions, quality/method unverified | Basic free; Elite $12.99/mo or $69.99/yr in US listing. Play Oct 10: Wear OS timer/timed sets | [Play](https://play.google.com/store/apps/details?id=je.fit&hl=en_US&gl=US) |
| Alpha Progression (guided) | Account-free logging/manual plans; performance-based recommendations and generated plans are Pro. Existing plans/recommendations advertised offline; new plan generation needs network. Generative-AI claim **not** established | Pro regular US $12.99/mo or $79.99/yr. iOS 7.7, Oct 6: additional CSV export routes | [site/FAQ](https://alphaprogression.com/), [App Store](https://apps.apple.com/us/app/alpha-progression-gym-tracker/id1462277793) |
| Boostcamp (program-first/indirect) | Free program library, tracker; markets questionnaire “AI coach”, Pro auto progression, offline workouts; AI method unverified. Official and store library counts disagree | Pro $59.99/yr or $14.99/mo advertised. iOS 266, Oct 2: auto progression and alternatives | [Pro](https://www.boostcamp.app/pro), [App Store](https://apps.apple.com/us/app/boostcamp-workout-tracker/id1529354455) |

**User-review signals, not prevalence or verified current defects:** a 2023
[Strong review](https://apps.apple.com/us/app/strong-workout-tracker-gym-log/id464254577)
requested flexible exercise types; a 2024
[Hevy review](https://apps.apple.com/us/app/hevy-workout-tracker-gym-log/id1458862350)
reported tedious backdated-workout entry; a 2025
[Boostcamp review](https://apps.apple.com/us/app/boostcamp-workout-tracker/id1529354455)
reported a finish-workout freeze. Boostcamp's older offline complaint has a
2024 developer reply saying offline mode was added: **do not** call offline
absence a current defect. No specific recurring FitNotes complaint was
substantiated by the displayed reviews. Review samples do not prove a market
trend. Competitor UI conclusions are limited to official descriptions/images,
not measured usability or task completion.

### Prioritized findings and validation gates

- [ ] **me + dev — launch gate (C4/C6/S1, not new scope):** verify sign-up,
      confirmation, manual backup/restore, recovery and deletion against the
      live backend; review live RLS, data access/retention and account deletion
      before strengthening privacy claims. Smoke-test the release APK on a
      physical Android device, including real kill/resume, airplane mode,
      background/locked timer, denied permission and TalkBack. Capture *real*
      populated Library, data-management, light/dark and Arabic/RTL screens.
      The `test/golden/` files are skipped review fixtures: Library is loading,
      and Settings renders Arabic as replacement glyphs; neither proves
      real-device RTL quality. Preserve the D2 no-telemetry decision unless
      explicitly reconsidered with policy/listing updates.
- [x] **dev — P0, CSV import discoverability:** the Programs heading now has
      an always-visible options menu with a labeled CSV import item; the empty
      state still offers import. Widget tests cover both states and `README.md`
      describes the actual entry point. Code and tests verified locally
      2026-10-22; a manual device usability check is still worthwhile.
- [x] **dev — P0, CSV import validation and failure handling:** preview now
      names skipped unknown exercises, existing programs and malformed rows;
      invalid set counts are not silently defaulted. Apply failure is caught
      and reported without showing raw database errors. Unit and widget tests
      cover invalid input and forced write failure; CI-equivalent checks passed
      locally 2026-10-22. This is not a general spreadsheet migration tool.
      Large historical XLSX profiling remains deferred under the launch plan.
- [ ] **me + dev — P0 discovery:** run 8–12 consent-based Android usability
      sessions, including 4+ active Arabic users and people currently using
      rival loggers; compare first workout, repeat session, kill/resume,
      offline session, backup explanation and finding import. Observe task
      time, errors, corrections and return choice; do not collect unnecessary
      health data. Proposed gates: zero lost/duplicated sets in scripted
      recovery, every participant distinguishes local save from cloud backup,
      and no critical Arabic task failure. These are *targets*, not results.
- [ ] **dev + me — P1 candidate, select only after discovery:** make the
      already auto-persisted draft and last *successful* manual backup status
      legible; show backup date and replacement impact before restore. Problem:
      fear of lost data; competitors market sync/backup. Difference: explicit
      local/file/cloud provenance, not falsely reassuring “saved” after a
      failed write. Complexity **medium**; ongoing account-support/testing
      cost; risks are stale backups, false success, multi-device overwrites.
      Prototype copy and test users' understanding plus kill/network failures.
- [ ] **dev + me — P1 candidate:** refine existing “last time → today” set
      context instead of building a coach. Hevy shows past sets; Ironyx already
      displays them in `test/golden/active_workout.png`. Test speed, errors and
      visual clutter with a small optional display. Complexity **low–medium**,
      local-query maintenance; avoid comparing warm-ups, imported anomalies or
      different exercises as equivalent.
- [ ] **dev + me — P1 candidate, separate approval:** prototype explainable,
      optional progression prompts from sufficient comparable logged sets.
      Alpha Progression/JEFIT/Boostcamp already recommend targets; distinguish
      with inspectable source sets and user control, **not** “AI”. Validate
      comprehension and demand first. Complexity **medium–high**, local
      computation but substantial rules/tests; risks: misleading fitness
      guidance, sparse history, exercise equivalence and alert fatigue. No
      automatic plan edits or health/injury claims.
- [ ] **dev + me — P1 candidate, separate approval:** prototype one permitted
      source-format import with column/exercise/unit mapping, unmatched and
      duplicate preview, atomic apply and pre-import recovery. Strong and
      Alpha Progression offer CSV export; historical entry is a user pain,
      but no broad Ironyx importer exists. Complexity/support **high**;
      malformed files, memory, large-history query cost, unit and identity
      errors. Measure completed migrations and correction effort first.
- [ ] **dev + me — P1 candidate:** conduct bilingual device usability and
      accessibility passes across the *whole workout* (search, weights/units,
      timer, recovery), then fix measured RTL, mixed-numeral, typography,
      focus-order or clipping problems. Hevy already lists Arabic; quality,
      not exclusivity, must be proven. Complexity **medium** with recurring
      translation QA; test task time and error rate in both languages.
- [ ] **dev + me — P2 candidate:** optional factual weekly progress brief
      linking to underlying workouts, with explicit insufficient-data state.
      Competitors already offer charts. Complexity **medium**; SQL/index and
      multi-year profiling needed; avoid extrapolation or punitive streaks.
      Validate whether it helps users decide what to do next.

**Table stakes to protect:** fast editable set logging, previous performance,
programs, timer, search, interpretable progress, offline draft recovery and
portable history. **Avoid until evidence/approval:** social feed, AI/LLM health
coach or sensitive-data upload, automatic per-table sync, copying competitors'
branding/media/layouts or racing their program-library counts. Sync would
change ADR-8, conflict handling, privacy and operating costs: propose it
separately and obtain approval before any design or implementation. Reuse the
existing teal theme, five-tab navigation and focused workout UI; device-test
large text, keyboard and touch targets instead of reskinning from screenshots.

**Research exit:** after closed testing, compare whether users choose Ironyx
for a calmer, trustworthy repeat workout over the alternatives. If they
mainly need guided plans or social/community, do not build a shallow imitation.
Choose one proven problem, specify measurable success and maintenance cost,
then update the live plan before coding.

## Risks

| Risk | If it happens |
|---|---|
| Play account verification is slow | Day 2's Console steps slip; nothing before them does. Start A1 first |
| Gmail SMTP blocked or unreliable | D6 fallback: ship without accounts |
| Play rejects `USE_EXACT_ALARM` | Delete the two manifest lines; alerts arrive up to about 14 s late |
| No physical device | Timers and notifications stay emulator-verified only; treat the closed test as the real-device test and watch it closely |
| Upload key lost or not backed up | Listing can never be updated; do A3's backups immediately |
