# Changelog

What changed for users in each version, newest first. `TODO.md` has the
engineering detail and what was checked. Versions are `name (code)`, as Play
shows them; Play never accepts the same code twice.

Adding a version: bump `pubspec.yaml` and `kAppVersion`, add its section
here, and paste its release notes into Play Console (500 characters at most
per language).

## 1.0.13 (14) — built 2026-12-21, not uploaded yet

Everything in 1.0.12 (13), and:


- The rest timer in a workout now tells you when the rest is over even with
  the phone locked or another app open: a "Rest over" notification. It asks
  for notification permission the first time, and says so under the timer if
  notifications are off.
- An interval timer no longer cancels a workout's rest alert.
- Cloud backup keeps the backup before the latest too, and Restore lets you
  choose it, so one bad backup doesn't lose the good one (once the server is
  updated). The backup section says plainly that it doesn't sync between
  phones.
- Settings → About → Copy diagnostics: recent errors on this phone, to paste
  into an email to us. Nothing is sent by itself.
- Fixed: a cloud backup that isn't set up on the server said "Something went
  wrong" instead of saying so.
- A damaged backup or export file is refused with "this file is damaged"
  instead of a bare "import failed"; your data was never at risk.
- Layouts fit with the phone's text size at its largest, and the PR badge no
  longer runs out of room in Arabic; "No exercises found" fits above the
  keyboard; the selected tab in range pickers is easier to read.

Release notes, English (for production and for testers on 1.0.10 to 1.0.12):

```
• Rest timer alerts you when the rest is over, even with the phone locked
• Restore the backup before your latest one if the latest went wrong
• Settings → About → Copy diagnostics, to send us details of a problem
• Better layouts with large text and in Arabic
• Damaged backup files are refused with a clear message
• Fixes and smaller improvements
```

Release notes, Arabic:

```
• ينبّهك مؤقّت الراحة عند انتهائها، حتى والهاتف مقفل
• استعد النسخة الاحتياطية التي قبل الأخيرة إن كان في الأخيرة خلل
• الإعدادات ← حول التطبيق ← نسخ معلومات الأعطال، لترسلها إلينا عند أي مشكلة
• عرض أوضح مع الخط الكبير وباللغة العربية
• ملفات النسخ الاحتياطي التالفة تُرفض برسالة واضحة
• إصلاحات وتحسينات أخرى
```

## 1.0.12 (13) — built 2026-12-20, internal testing 2026-12-20

Everything in 1.0.11 (12), and:

- The contact address in Settings → About, in the privacy policy and on the
  store page is now `support@enkivara.com`.

Sign-up and password-reset emails now come from `no-reply@enkivara.com`
(a server setting, live for every version since 2026-12-20).

Release notes: the 1.0.11 notes below, unchanged. They describe what is new
since 1.0.9, the version most testers have.

## 1.0.11 (12) — built 2026-12-19, never uploaded, replaced by 1.0.12

Everything listed under 1.0.10 (11), and:

- Finishing a workout asks about sets you filled in but didn't tick, and
  doesn't save a workout with nothing done.
- Fixed: clearing a weight or reps field kept the old number.
- The rest timer stays in view while you scroll. Choose its length; the phone
  vibrates when it ends.
- Mark a set as a warm-up, and see your program's target reps as you train.
- Correct the date and duration of a saved workout, and undo removing an
  exercise.
- A workout's page shows time for planks, reps for bodyweight sets, and the
  effort and rest you entered.
- Programs: a name already in use is explained, and leaving with unsaved
  changes asks first. Renaming a built-in program works in Arabic.
- Imported workouts no longer show a time and duration the file didn't have.

Release notes, English (what is new since 1.0.9, the version testers have):

```
• Finishing a workout asks about sets you didn't tick
• Fixed: clearing a weight or reps field kept the old number
• Rest timer stays in view; choose its length
• Mark a set as a warm-up; see your program's target reps
• Set your weekly workout goal on Home
• Clearer wording and corrected exercise steps
• Privacy policy and contact address in Settings
```

Release notes, Arabic:

```
• عند إنهاء الجلسة يسألك التطبيق عن المجموعات التي لم تؤشّر عليها
• إصلاح: مسح خانة الوزن أو التكرارات كان يُبقي الرقم القديم
• مؤقّت الراحة يبقى ظاهرًا أمامك، وتختار مدّته
• علّم المجموعة على أنها إحماء، وشاهد التكرارات المطلوبة في برنامجك
• حدّد هدفك الأسبوعي من الجلسات في الشاشة الرئيسية
• نصوص أوضح وخطوات تمارين مصحَّحة
• سياسة الخصوصية وعنوان التواصل في الإعدادات
```

## 1.0.10 (11) — internal testing 2026-12-17, open testing 2026-12-19

Two files carried this number: the archived bundle, and a later test APK
that also held the first of the 1.0.11 changes. The bundle went to Play
(seen in Play Console on 2026-12-20; this file said "not uploaded" until
then, which was wrong). The test APK did not.

- Set your own weekly workout goal, from 1 to 7, by tapping it on Home.
- Privacy policy and a contact address in Settings → About.
- Clearer wording across the app in English and Arabic, including the steps
  of most exercises. Several exercises had steps that were wrong or unsafe;
  they are corrected.
- Full Body, workout C: Goblet Squat in place of the Front Squat.
- New exercise: Single-Leg Hack Squat. Push Press, Side Plank and One-Arm
  Kettlebell Swings now have instructions. "Ab Wheel Rollout" is now
  "Kneeling Barbell Rollout", which is what it shows; logged sets stay on it.
- Progress points out when pushing and pulling, or upper and lower body, are
  out of balance.
- Importing an Excel log asks for its unit and no longer suggests pounds.
- Fixed: Progress stayed empty for anyone who trained only with bodyweight
  or high-rep sets, and a muscle group could go missing from its chart.
- Progress says which side of your training is ahead, and shows weekly volume
  as an average per week.
- Home counts sets when you train without weights, and says when an open
  workout was started. A workout finished more than six hours after it was
  started is saved without a duration.
- Importing an Excel log leaves out workouts dated in the future.
- Fixed: Home kept saying "Today" after midnight and could overstate a break.
- Fixed: trend icons pointed the wrong way in Arabic; a dot could cover a
  number on the charts; the keyboard came back after closing an exercise in
  the Library; a server fault was reported as being signed out.

Release notes, English:

```
• Set your own weekly workout goal: tap it on Home
• Clearer wording and exercise steps
• New exercise: Single-Leg Hack Squat
• Progress shows when your training is out of balance
• Privacy policy and contact address in Settings
• Fixes to charts, the Library and backup messages
```

Release notes, Arabic:

```
• حدّد هدفك الأسبوعي من الجلسات: اضغط عليه في الشاشة الرئيسية
• نصوص أوضح وخطوات أفضل للتمارين
• تمرين جديد: سكوات هاك بساق واحدة
• تبويب التقدّم ينبّهك حين يختلّ توازن تدريبك
• سياسة الخصوصية وعنوان التواصل في الإعدادات
• إصلاحات في الرسوم البيانية والمكتبة ورسائل النسخ الاحتياطي
```

## 1.0.9 (10) — uploaded 2026-12-01

- 34 more barbell exercises.
- The Arabic exercise catalogue rewritten.
- Progress: insights and strength rows open what they are about, balance is
  counted in sets, and four figures were corrected.
- Number ranges and formulas read correctly in Arabic.

## 1.0.8 (9) — 2026-11-15

- New app icon.

## 1.0.7 (8) — built 2026-11-15, replaced by 1.0.8 the same day

- The app is called Liftanium (it was Ironyx).

## 1.0.6 (7) — built 2026-11-13, not uploaded

Its changes first reached testers in a later version.

- Home, Workouts, Library, Timer and Settings reviewed and corrected.
- Timer presets can be named and deleted.
- Arabic search in the Library.
- Assisted sets (a negative weight) are kept and add no volume.
- Safer import, export, backup and restore.

## Earlier

1.0.0 to 1.0.5 were internal and closed-test builds; see `TODO.md`.
