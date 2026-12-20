#!/usr/bin/env bash
# Runs the unit and UI tests on this project's own simulators, one device at a time.
#   test.sh                 iPhone, then iPad
#   test.sh "Synaxari iPad"  one device; more arguments go to xcodebuild, such as -only-testing:SynaxariUITests
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT" && xcodegen generate --quiet || exit 1
NAMES=("${1:-Synaxari iPhone}"); [ $# = 0 ] && NAMES+=("Synaxari iPad"); shift 2>/dev/null
S=0
for n in "${NAMES[@]}"; do
  T="$(echo "$n" | tr ' ' '-')"; LOG="$BUILD/logs/test-$T.log"; RES="$BUILD/results/$T.xcresult"; rm -rf "$RES"; mkdir -p "$BUILD/results"
  # DVTSimulatorSetLocation points Xcode at the simulators in build/.
  xcodebuild test "${XC_PATHS[@]}" "-DVTSimulatorSetLocation=$DEVICES" -scheme Synaxari -destination "platform=iOS Simulator,name=$n" -parallel-testing-enabled NO -resultBundlePath "$RES" "$@" > "$LOG" 2>&1 || S=1
  echo "== $n"; grep -E "(error|warning): |Executed [0-9]+ tests|\*\* |skipped \(|Test Case .* failed" "$LOG" | grep -v 'appintentsmetadataprocessor' | sort -u | cut -c1-400 | head -60
  sim shutdown "$n" 2>/dev/null
done
exit $S
