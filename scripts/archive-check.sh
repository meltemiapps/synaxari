#!/usr/bin/env bash
# Unsigned release archive: proves that the iPhone, iPad and Apple Watch apps and the widget build for real devices.
set -uo pipefail
source "$(dirname "$0")/env.sh"
XC_PATHS[3]="$BUILD/DerivedData-archive"
cd "$ROOT" && xcodegen generate --quiet || exit 1
A="$BUILD/archives/Synaxari-unsigned.xcarchive"; LOG="$BUILD/logs/archive-check.log"; rm -rf "$A"
xcodebuild archive "${XC_PATHS[@]}" -scheme Synaxari -configuration Release -destination 'generic/platform=iOS' -archivePath "$A" CODE_SIGNING_ALLOWED=NO > "$LOG" 2>&1; R=$?
grep -E "error:|warning:|\*\* ARCHIVE" "$LOG" | sort -u
exit $R
