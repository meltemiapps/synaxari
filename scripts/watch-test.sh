#!/usr/bin/env bash
# Smoke test of the Apple Watch app: installs it on this project's watch simulator, opens every page and one saint in Greek and English,
# fails if the app stops, and keeps a picture of each in build/shots/watch/. Run scripts/build.sh first.
set -uo pipefail
source "$(dirname "$0")/env.sh"
W="Synaxari Watch"; ID=uk.co.meltemiapps.synaxari.watchkitapp; OUT="$BUILD/shots/watch"; rm -rf "$OUT"; mkdir -p "$OUT"; S=0
sim bootstatus "$W" -b >/dev/null || exit 1
sim install "$W" "$BUILD/DerivedData/Build/Products/Debug-watchsimulator/SynaxariWatch.app" || exit 1
for l in en el; do for p in today saints holidays settings saint; do
  A="-page $p"; [ "$p" = saint ] && A="-saint demetrios"
  PID=$(sim launch --terminate-running-process "$W" $ID -uitest -now 2026-10-26 $A -AppleLanguages "($l)" | awk '{print $2}')
  sleep 8
  sim io "$W" screenshot "$OUT/$l-$p.png" 2>/dev/null
  if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then echo "ok   $l $p"; else echo "FAIL $l $p"; S=1; fi
done; done
sim shutdown "$W"; exit $S
