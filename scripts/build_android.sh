#!/usr/bin/env bash
#
# Build (or run) the Android app with Supabase credentials compiled in.
#
# The credentials are `String.fromEnvironment` constants, so they are baked in
# at compile time — a plain `flutter build apk` produces a binary where
# `SupabaseConfig.isConfigured` is false and Settings shows "Accounts
# unavailable". This script is the one-stop way to avoid that. See ADR-8.
#
# Usage:
#   scripts/build_android.sh                # release APK
#   scripts/build_android.sh apk            # release APK
#   scripts/build_android.sh bundle         # release AAB for Play
#   scripts/build_android.sh install        # release APK, then install on the device
#   scripts/build_android.sh run            # flutter run in debug on the device
#
# Against the development Supabase project instead of production (its
# credentials in supabase.dev.json, also gitignored), for testing accounts
# without touching real users' (architecture review, 2026-12-21):
#   SUPABASE_ENV=dev scripts/build_android.sh run
# A Play bundle is never built against it.
#
# Extra arguments are forwarded to Flutter:
#   scripts/build_android.sh apk --split-per-abi
#   scripts/build_android.sh run -d <device-id>

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

SUPABASE_ENV="${SUPABASE_ENV:-prod}"
case "$SUPABASE_ENV" in
  prod) DEFINES_FILE="supabase.json" ;;
  dev) DEFINES_FILE="supabase.dev.json" ;;
  *)
    echo "error: SUPABASE_ENV must be prod or dev, not '$SUPABASE_ENV'." >&2
    exit 1
    ;;
esac

if [[ ! -f "$DEFINES_FILE" ]]; then
  cat >&2 <<EOF
error: $DEFINES_FILE not found.

Accounts need Supabase credentials at compile time. Create the file from the
template and paste your project URL and anon/publishable key:

    cp supabase.example.json $DEFINES_FILE

It is gitignored, so it stays out of version control.
EOF
  exit 1
fi

if grep -q 'YOUR-PROJECT-REF\|paste-the-anon' "$DEFINES_FILE"; then
  echo "error: $DEFINES_FILE still holds template placeholders. Fill in the real values." >&2
  exit 1
fi

# Release builds print "The generated ELF library contains unobfuscated DWARF
# debugging information" once per ABI. That is expected: on Android, Flutter
# leaves stripping to the Android Gradle Plugin, so the warning is about the
# intermediate libapp.so, not the packaged one. What is NOT acceptable is a
# packaged library that still has debug info (it would undo --obfuscate), so
# every release artifact is checked here and the build fails if one does.
verify_stripped() {
  local artifact="$1"
  if [[ "${SKIP_STRIP_CHECK:-}" == "1" ]]; then
    echo "warning: SKIP_STRIP_CHECK=1, not verifying $artifact is stripped." >&2
    return 0
  fi
  local py
  py="$(command -v python3 || command -v python || true)"
  if [[ -z "$py" ]]; then
    echo "error: Python is needed to verify $artifact is stripped." >&2
    echo "       Install it, or rerun with SKIP_STRIP_CHECK=1 to skip knowingly." >&2
    exit 1
  fi
  echo "(The DWARF warning above is expected; checking what actually shipped.)"
  "$py" "$REPO_ROOT/scripts/check_release_stripped.py" "$artifact"
}

# A release built without android/key.properties is signed with the debug
# key: Gradle falls back to it so CI and `flutter run --release` still build.
# Play refuses such a bundle, and nothing said it had happened until the
# upload. Release targets refuse to build without the upload key unless
# ALLOW_DEBUG_SIGNING=1 says that is what you want (a local smoke build).
require_release_signing() {
  if [[ "${ALLOW_DEBUG_SIGNING:-}" == "1" ]]; then
    echo "warning: ALLOW_DEBUG_SIGNING=1, this release is signed with the debug key and cannot go to Play." >&2
    return 0
  fi
  local props="android/key.properties"
  if [[ ! -f "$props" ]]; then
    echo "error: $props not found, so this release would be signed with the debug key." >&2
    echo "       Restore it and the keystore (SETUP.md section 5), or rerun with" >&2
    echo "       ALLOW_DEBUG_SIGNING=1 for a build that will not go to Play." >&2
    exit 1
  fi
  local store
  # Java properties syntax: optional leading spaces, "=" or ":" between key
  # and value, and "\\" for one backslash (a Windows path), which Gradle
  # unescapes when it reads the file.
  store="$(sed -n 's/^[[:space:]]*storeFile[[:space:]]*[=:][[:space:]]*//p' "$props" | tr -d '\r' | head -n 1)"
  store="${store//\\\\/\\}"
  if [[ -z "$store" ]]; then
    echo "error: $props has no storeFile line." >&2
    exit 1
  fi
  # Relative paths are relative to android/, as Gradle's rootProject.file reads them.
  local path="$store"
  if [[ "$store" != /* && ! "$store" =~ ^[A-Za-z]: ]]; then
    path="android/$store"
  fi
  if [[ ! -f "$path" ]]; then
    echo "error: the keystore $props names ($path) is not there." >&2
    exit 1
  fi
}

TARGET="${1:-apk}"
[[ $# -gt 0 ]] && shift

if [[ "$SUPABASE_ENV" == dev && "$TARGET" =~ ^(bundle|aab|appbundle)$ ]]; then
  echo "error: a Play bundle is never built against the development project." >&2
  exit 1
fi
echo "Supabase: $SUPABASE_ENV ($DEFINES_FILE)"

DEFINE_ARG="--dart-define-from-file=$DEFINES_FILE"

# Release builds are obfuscated; the symbol files are what turn a release stack
# trace back into readable Dart, so archive build/symbols/<version> with every
# build you upload to a store. A build without them cannot be symbolicated.
VERSION="$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | head -n 1)"
SYMBOLS_DIR="build/symbols/${VERSION:-unversioned}"
OBFUSCATE_ARGS=(--obfuscate "--split-debug-info=$SYMBOLS_DIR")

case "$TARGET" in
  apk)
    require_release_signing
    flutter build apk --release "$DEFINE_ARG" "${OBFUSCATE_ARGS[@]}" "$@"
    verify_stripped build/app/outputs/flutter-apk/app-release.apk
    echo "Symbols for symbolication: $SYMBOLS_DIR (archive this)"
    ;;
  bundle | aab | appbundle)
    require_release_signing
    flutter build appbundle --release "$DEFINE_ARG" "${OBFUSCATE_ARGS[@]}" "$@"
    verify_stripped build/app/outputs/bundle/release/app-release.aab
    echo "Symbols for symbolication: $SYMBOLS_DIR (archive this)"
    ;;
  install)
    require_release_signing
    flutter build apk --release "$DEFINE_ARG" "${OBFUSCATE_ARGS[@]}" "$@"
    verify_stripped build/app/outputs/flutter-apk/app-release.apk
    flutter install --release "$@"
    echo "Symbols for symbolication: $SYMBOLS_DIR (archive this)"
    ;;
  run)
    flutter run "$DEFINE_ARG" "$@"
    ;;
  *)
    echo "error: unknown target '$TARGET' (expected apk, bundle, install or run)" >&2
    exit 2
    ;;
esac
