#!/usr/bin/env bash
# Checks run on an Android 12 emulator by .github/workflows/nightly.yaml.
#
# 1. Release smoke: the shrunk, obfuscated release APK starts and stays up.
#    R8 can strip something a plugin needs, and that only shows when the
#    release build runs; CI otherwise only compiles it.
# 2. Monkey: a fixed-seed burst of random taps and swipes on the release
#    build. Fails on a crash or an "app not responding". The seed makes a
#    failure replayable: adb shell monkey -p com.soshe90.ironyx -s <seed> ...
# 3. The journeys in integration_test/ (debug build, its own package id).
#
# An empty emulator, never a real phone: monkey taps anything, including
# "Delete all data".
set -euo pipefail

PKG=com.soshe90.ironyx
APK=build/app/outputs/flutter-apk/app-release.apk
SEED="${MONKEY_SEED:-20261220}"

crash_lines() {
  # Java crashes, Flutter errors, and native aborts, from this app only.
  adb logcat -d | grep -E "FATAL EXCEPTION|E/flutter|E AndroidRuntime|Abort message" || true
}

echo "::group::Release smoke"
adb install -r "$APK"
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 25
if ! adb shell pidof "$PKG" >/dev/null; then
  echo "::error::The release build is not running 25 s after launch."
  crash_lines
  exit 1
fi
if [ -n "$(crash_lines)" ]; then
  echo "::error::The release build logged a crash or a Flutter error at launch."
  crash_lines
  exit 1
fi
echo "Release build up after 25 s, no crash or Flutter error in the log."
echo "::endgroup::"

echo "::group::Monkey (seed $SEED)"
adb logcat -c
# No system keys: Home and Back would send it out of the app.
set +e
adb shell monkey -p "$PKG" -s "$SEED" --pct-syskeys 0 --throttle 120 \
  --monitor-native-crashes -v 3000 > monkey.log 2>&1
MONKEY_STATUS=$?
set -e
tail -n 20 monkey.log
if [ $MONKEY_STATUS -ne 0 ] || grep -qE "// CRASH|// NOT RESPONDING|ANR in" monkey.log; then
  echo "::error::Monkey found a crash or an ANR (seed $SEED)."
  crash_lines
  exit 1
fi
if [ -n "$(crash_lines)" ]; then
  echo "::error::A Flutter error or crash was logged during the monkey run (seed $SEED)."
  crash_lines
  exit 1
fi
adb uninstall "$PKG" >/dev/null
echo "::endgroup::"

echo "::group::Journeys (integration_test)"
flutter test integration_test -d emulator-5554 --reporter expanded
echo "::endgroup::"
