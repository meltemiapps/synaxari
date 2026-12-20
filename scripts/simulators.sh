#!/usr/bin/env bash
# Creates this project's three simulators in build/CoreSimulator/Devices if they are missing. Nothing is added to Xcode's own list.
set -euo pipefail
source "$(dirname "$0")/env.sh"
mkdir -p "$DEVICES"
latest() { xcrun simctl list runtimes -j | python3 -c 'import json,sys; r=[x for x in json.load(sys.stdin)["runtimes"] if x["isAvailable"] and x["platform"]==sys.argv[1]]; print(max(r,key=lambda x:[int(n) for n in x["version"].split(".")])["identifier"])' "$1"; }
make() { sim list devices | grep -qF "    $1 (" || sim create "$1" "$2" "$3"; }
make "Synaxari iPhone" "com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro" "$(latest iOS)"
make "Synaxari iPad" "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-12GB" "$(latest iOS)"
make "Synaxari Watch" "com.apple.CoreSimulator.SimDeviceType.Apple-Watch-Series-12-46mm" "$(latest watchOS)"
sim list devices available
