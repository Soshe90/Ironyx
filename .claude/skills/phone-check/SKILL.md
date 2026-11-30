---
name: phone-check
description: Install a debug build of this app on the owner's USB-connected Android phone and check screens on it with adb — screenshots, taps, scrolling, screen-reader labels — without disturbing the owner's phone or data. Use whenever the owner asks to check, test, look at, or "go through" something on the phone/device, or after a UI or Arabic change that tests cannot judge (layout, wording, RTL, dark mode), once the owner has approved phone use for this pass.
---

# Checking the app on the owner's phone

The phone is the owner's own daily phone (Samsung SM-N970F), connected over
USB with debugging on. It runs two copies of the app: the Play version
(`com.soshe90.ironyx`) and the debug copy (`com.soshe90.ironyx.debug`). You
only ever install and touch the debug copy. The owner uses the phone between
your passes, and their real training data lives in the debug copy too
(signed in to their account), so a wrong tap can change real data.

## Before anything: approval

Use the phone only when the owner has approved it for this pass, in their
own words, in this conversation ("phone is connected", "go through it on
the phone"). An approval covers that pass, not later unrelated checks: ask
again next time, and say what you would check and why. Record each approval
in the `phone-needs-approval` memory. If the harness blocks an install, do
not work around it; tell the owner.

## Build and install

```bash
flutter build apk --debug --dart-define-from-file=supabase.json
```

`supabase.json` (gitignored) compiles the account credentials in; without
it accounts are disabled. Then, after a screenshot shows the phone's state:

```bash
ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"   # not on PATH
"$ADB" devices                                            # "device", not "offline"/"unauthorized"
"$ADB" install -r build/app/outputs/flutter-apk/app-debug.apk
"$ADB" shell monkey -p com.soshe90.ironyx.debug -c android.intent.category.LAUNCHER 1
```

`install -r` keeps the debug copy's data. Never uninstall it, clear its
data, or install over the Play copy. "offline"/"unauthorized" means the
owner has to accept the USB-debugging prompt on the phone; ask them.

## Driving it: `scripts/ph.sh`

All interaction goes through `scripts/ph.sh` (run with bash). It refuses to
act unless the debug app has focus, and refuses taps and swipes while the
keyboard is up. Exit code 3 means a guard stopped it: screenshot and look.

```bash
P=.claude/skills/phone-check/scripts/ph.sh
$P shot 01-home          # then Read the PNG it prints
$P tap 540 2052
$P swipe 540 1700 540 600
$P text "back%ssquat"    # %s for spaces
$P back                  # closes the keyboard or a sheet
$P labels                # screen-reader labels; TAP = actionable
$P state
```

Screenshots go to `../ironyx-phone-audit/<date>/` (override with
`PHONE_OUT`); number them in order so the record reads as a story.

**Screenshot before the first tap of every pass, and after any pause.**
The owner may have left the app on another screen, in another language, or
another app may be in front. This rule exists because a pass once started
with two taps at remembered coordinates while the app was on Settings, next
to "Create backup now" and "Restore from my account".

Coordinates: tap in native pixels (1080×2280). Screenshots are shown to you
scaled to about 947×2000, so multiply what you see by about 1.14. Look at
the screen first; the coordinates below are starting points, and positions
change with language (RTL mirrors), text size and scroll.

| Where (Arabic, RTL) | Native x, y |
|---|---|
| Bottom tabs: Home / Workouts / Library / Timer / Progress | 970 / 755 / 540 / 324 / 108, y 2052 |
| Progress range pills (2W … All) | y 342 |
| Progress chapters: Strength / Volume / Habits / Body | 912 / 664 / 412 / 166, y 468 |
| Library search field | 700, 380 |
| Exercise detail sheet: scroll the sheet | swipe 540 1700 → 540 500 |

In English (LTR) the tabs mirror: Home is at the left.

## Never touch

- Settings → data section ("Delete all data"), backup, restore, sign out,
  account deletion.
- Delete and edit icons on a workout's detail page.
- Starting, finishing or discarding a workout, logging a weigh-in, or any
  other change to the owner's data, unless the owner asked for it in this
  pass. If a check needs data, ask first; say you would add it and remove it.
- The Play app, the Play Store, and any other app.
- TalkBack: turning it on makes the owner's phone speak. Use `ph.sh labels`
  (the accessibility tree) instead, and say that real TalkBack gestures were
  not checked.

Settings themselves (language, theme, units, week start) are the owner's.
Change them only if the check needs it and the owner agreed, and put them
back afterwards.

## What to look at

Read each screenshot as a user would: cut-off text (ellipsis "…"), overflow,
text running the wrong way in Arabic (ranges, formulas, numbers with units),
wrong or missing translations, empty states, and whether the change under
test is really visible. Use `ph.sh labels` to confirm buttons are announced
as buttons with a tap action. When you fix something, rebuild, reinstall,
and look again.

## Recording the pass

Add to `TODO.md` (see `CLAUDE.md` rule 13) what was seen on the phone, with
the device, language, theme and data state; what was fixed; what was not
checked; and the evidence folder with the screenshot numbers. Leave the app
where the owner can see the result, and tell them which screen to open.
