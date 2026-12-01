---
name: arabic-writing
description: Write or rewrite the app's user-facing Arabic so it reads as if an Arab coach wrote it, not as a translation. Use this whenever you add or change Arabic in this repo — exercise names or instructions (lib/features/library/domain/exercise_catalogue_ar.dart, exercise_instructions_ar_*.dart), any string in lib/l10n/app_ar.arb, explainers, insights, store listing text — or when the owner says the Arabic "looks translated", "looks like AI", or asks to improve, review or humanize Arabic. Includes the glossary, the phrases to avoid, the constraints the tests enforce, and a checker script.
---

# Arabic that reads native

The owner reads Arabic (Iraq) and rejects Arabic that reads like a machine
translation of the English. On 2026-11-30 the whole exercise catalogue (338
exercises) was rewritten to this standard and approved on the phone; the
explainers were redone the same way. New Arabic has to match it, or the app
reads as two different authors.

The reference for the voice is
`lib/features/library/domain/exercise_instructions_ar_11.dart`. Read a few
exercises there before writing anything longer than a label.

## How to write it

Read the English for meaning, then write the Arabic directly. Do not follow
the English sentence by sentence: that is exactly what produced the stock
phrases below.

- Short imperative steps with direct verbs: قف، امسك، انزل، ارفع، اسحب،
  ادفع، أنزل، ثبّت، افرد، اثنِ.
- The words lifters use, in clear Modern Standard Arabic (see the glossary).
- Vary how sentences open. Starting several steps with a verb is fine;
  starting every step with the same word is not.
- Mention breathing once per exercise, where it matters (heavy compound
  lifts, or where the English stresses it), not on every step.
- Keep every fact and safety point of the English: positions, angles,
  grips, ranges, numbers, what not to do. Do not invent claims.
- Western digits; metric units (convert inches, feet, pounds, mph; round
  sensibly, e.g. 25 lb plates -> "نحو 10 كغ").

### Phrases that mark a translation

Remove these; `scripts/check_ar.py` counts them for you.

| Avoid | Instead |
|---|---|
| هذه هي وضعية البداية | drop it; the step already is the starting position |
| نصيحة: | fold the tip into the sentence |
| يجب أن … | the imperative, or a plain statement |
| اعصر | شدّ، اقبض |
| مع الزفير / مع الشهيق on every step | once per exercise at most |
| كرّر الحركة بالعدد الموصى به / المحدد من التكرارات | a real cue (below) |
| العضلة ذات الرأسين / ثلاثية الرؤوس | البايسبس / الترايسبس |
| المهم أن، من الجدير بالذكر | say it plainly |
| بشكل + adjective, قدر الإمكان, تمامًا as filler | an adverb, or cut |
| (English word) glosses in brackets | the Arabic term alone |
| لا X بل Y / ليس X وإنما Y | state the positive; keep a negative only when it is a real safety point ("على أعلى الظهر، لا على الرقبة") |

These come from reading the old catalogue and from the humanizer skill
(github.com/blader/humanizer). That skill is about English; the rules that
carry over are: no repeated stock closer, every sentence adds something,
no staged run-ups, no "not X but Y" formula.

### Forced last steps

The tests require each exercise to have the same number of steps as the
English. When the English ends with filler ("Repeat for the recommended
amount of repetitions"), the step must stay, so give it a short, true,
conservative cue specific to that exercise:

- a common mistake: "إن احتجت إلى أن تتأرجح بجسمك لترفع البار، فخفّف الوزن."
- a safety habit: "بعد آخر تكرار، أعِد البار إلى الحامل وتأكد أنه استقر قبل أن تخرج من تحته."
- one-sided moves: "بعد انتهاء التكرارات بدّل الجهة، وأدِّ العدد نفسه بالجهة الأخرى."

Vary them across exercises. These cues are not in the English source, so
say so when you report the work.

### Settled decisions (do not reintroduce)

- Knees and toes: no "knees must not pass the toes". Write: وجّه ركبتيك في
  اتجاه أصابع قدميك. لا بأس أن تتقدّما على الأصابع قليلًا ما دام الكعبان
  على الأرض ولا تشعر بألم.
- The lean-in lateral raise keeps "أمِل جسمك بعيدًا عنه" (a test pins it).

## Glossary

Read `references/glossary.md` for the full list. The terms most often got
wrong: الدمبل (not دامبل)، البايسبس / الترايسبس، المتوازي (dips, not
الغطس)، مقعد البايسبس (preacher bench, not مقعد الواعظ)، سكوات in exercise
names (القرفصاء for the position)، قبضة علوية / سفلية / محايدة، العضد
(upper arm) / الساعد (forearm)، القفص (power rack)، المساند (pins).

## Constraints the code enforces

- **Exercise files** (`exercise_instructions_ar_*.dart`): same slugs in the
  same order, same step count as the English in
  `assets/data/exercises_seed.json`, no blank step
  (`test/unit/exercise_catalogue_ar_test.dart`). Each step is a
  single-quoted Dart string; escape `'` as `\'`.
- **ARB strings** (`lib/l10n/app_ar.arb`): keep every placeholder
  (`{count}`, `{exercise}` …) and plural/select form the English has. Never
  type the invisible direction characters U+2066 / U+2069 into the ARB or a
  Dart literal: `gen-l10n` writes them into Dart raw and the analyzer fails.
  A numeric range shown in Arabic goes through `UnitFormatters.ltrRanges`
  where it is displayed; formula/explainer text goes through the explainer
  sheet, which already does this.
- After editing the ARB run `flutter gen-l10n`.

## Checking your work

```bash
python -I .claude/skills/arabic-writing/scripts/check_ar.py            # all exercise files
python -I .claude/skills/arabic-writing/scripts/check_ar.py exercise_instructions_ar_3.dart
python -I .claude/skills/arabic-writing/scripts/check_ar.py --arb      # also the ARB
```

It must end `RESULT: OK`. Phrase counts near zero are the goal; a few can
be legitimate (a doc comment quoting them, القرفصاء as a position).
Then run the normal gates (`CLAUDE.md`): format, analyze, `flutter test`.

Finally read some of what you wrote as a reader would, on the phone if the
owner approves (see the `phone-check` skill). Tests check structure, not
whether it sounds right.

## Reporting

Say plainly what a native speaker has and has not read; so far only the
owner has, and only part of the catalogue. List any cue you added that is
not in the English, and any step where the English was unclear and how you
read it.
