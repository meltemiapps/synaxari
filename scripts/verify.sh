#!/usr/bin/env bash
# Everything from scratch: removes earlier build output (the simulators stay), then runs every check and writes build/verify.tsv with each result.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"
rm -rf "$BUILD"/{DerivedData,DerivedData-archive,archives,results,spm,ModuleCache,logs,shots} Synaxari.xcodeproj; mkdir -p "$BUILD/logs"
OUT="$BUILD/verify.tsv"; : > "$OUT"; S=0
step() { local t=$SECONDS; echo "#### $*"; if "$@"; then r=PASS; else r=FAIL; S=1; fi; printf '%s\t%s\t%ss\n' "$r" "$*" $((SECONDS - t)) >> "$OUT"; }
step bash scripts/audit.sh
step bash scripts/core-tests.sh
step bash scripts/build.sh
step bash scripts/test.sh "Synaxari iPhone"; bash scripts/shots.sh "Synaxari iPhone" >/dev/null
step bash scripts/test.sh "Synaxari iPad"; bash scripts/shots.sh "Synaxari iPad" >/dev/null
step bash scripts/watch-test.sh
step bash scripts/archive-check.sh
step bash scripts/audit.sh --built
sim shutdown all; echo; cat "$OUT"; exit $S
