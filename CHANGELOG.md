# Changelog

What changed for users in each version, newest first. `TODO.md` has the
engineering detail and what was checked. Versions are `name (code)`, as Play
shows them; Play never accepts the same code twice.

Adding a version: bump `pubspec.yaml` and `kAppVersion`, add its section
here, and paste its release notes into Play Console (500 characters at most
per language).

## Next build — not built yet

These came after the 1.0.10 (11) files were built, so they are not in them.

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

## 1.0.10 (11) — not released yet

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
