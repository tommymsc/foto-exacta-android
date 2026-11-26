#!/usr/bin/env bash
set -euo pipefail
pkg=com.lauraapps.foto_exacta
adb install -r foto_exacta/build/app/outputs/flutter-apk/app-release.apk
adb shell pm clear "$pkg"
mkdir -p startup-smoke
for n in 1 2 3; do
  adb shell am force-stop "$pkg"
  adb logcat -c
  adb shell am start -W -n "$pkg/.MainActivity" | tee "startup-smoke/launch-$n.txt"
  grep -q 'Status: ok' "startup-smoke/launch-$n.txt"
  sleep 12
  adb logcat -d -b crash > "startup-smoke/crash-$n.txt"
  adb shell pidof "$pkg" | tee "startup-smoke/pid-$n.txt"
  test -s "startup-smoke/pid-$n.txt"
  if grep -Fq "$pkg" "startup-smoke/crash-$n.txt"; then cat "startup-smoke/crash-$n.txt"; exit 1; fi
  adb exec-out screencap -p > "startup-smoke/launch-$n.png"
done
echo 'PASS: optimized release survived three cold starts'
