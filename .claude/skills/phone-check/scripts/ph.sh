#!/usr/bin/env bash
# Guarded adb helper for checking the debug app on the owner's phone.
#
#   ph.sh shot NAME          screenshot to $PHONE_OUT/NAME.png (prints the path)
#   ph.sh tap X Y            tap at native pixels
#   ph.sh swipe X1 Y1 X2 Y2  swipe (scroll)
#   ph.sh text STRING        type text; spaces as %s ("back%ssquat")
#   ph.sh back               Android back key (closes keyboard / sheet)
#   ph.sh labels             accessibility labels on screen (TAP = has a tap action)
#   ph.sh state              what has focus and whether the keyboard is up
#
# Every action first checks that the debug app has focus, so a tap never
# lands in another app the owner switched to. tap and swipe also refuse
# while the keyboard is up: a swipe over the keyboard types into whatever
# field has focus. Exit code 3 means a guard stopped the action: take a
# screenshot and look before doing anything else.
#
# PHONE_OUT defaults to ../ironyx-phone-audit/<today> next to the repo.

set -u
ADB="${ADB:-$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe}"
PKG="com.soshe90.ironyx.debug"
REPO="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
OUT="${PHONE_OUT:-$REPO/../ironyx-phone-audit/$(date +%F)}"
mkdir -p "$OUT"

focus() { "$ADB" shell dumpsys window | grep mCurrentFocus | head -1; }
keyboard_up() { "$ADB" shell dumpsys input_method | grep -q "mInputShown=true"; }

need_app() {
  local f; f="$(focus)"
  case "$f" in
    *"$PKG"/*) ;;
    *) echo "GUARD: the debug app is not in front: $f" >&2; exit 3 ;;
  esac
}
need_no_keyboard() {
  if keyboard_up; then echo "GUARD: keyboard is up (use: ph.sh back)" >&2; exit 3; fi
}

cmd="${1:-}"; shift || true
case "$cmd" in
  shot)
    need_app
    MSYS_NO_PATHCONV=1 "$ADB" exec-out screencap -p > "$OUT/$1.png"
    echo "$OUT/$1.png" ;;
  tap) need_app; need_no_keyboard; "$ADB" shell input tap "$1" "$2" ;;
  swipe) need_app; need_no_keyboard; "$ADB" shell input swipe "$1" "$2" "$3" "$4" 400 ;;
  text) need_app; "$ADB" shell input text "$1" ;;
  back) need_app; "$ADB" shell input keyevent 4 ;;
  labels)
    need_app
    MSYS_NO_PATHCONV=1 "$ADB" shell uiautomator dump /sdcard/ui.xml > /dev/null
    MSYS_NO_PATHCONV=1 "$ADB" exec-out cat /sdcard/ui.xml > "$OUT/ui.xml"
    python -I "$(dirname "$0")/labels.py" "$OUT/ui.xml" ;;
  state)
    focus
    if keyboard_up; then echo "keyboard: up"; else echo "keyboard: down"; fi ;;
  *) sed -n '2,15p' "$0"; exit 2 ;;
esac
