#!/usr/bin/env bash
# Privacy, licence, secret, data and translation checks on the source. Works on any Mac or Linux machine and needs no build.
#   audit.sh --built   also compares the texts with the last build, and checks the last unsigned archive
set -uo pipefail
cd "$(dirname "$0")/.."; BAD=0
SRC=(App Shared Widgets WidgetsShared Watch WatchWidgets Tests UITests SynaxariCore/Sources SynaxariCore/Tests); SHIP=(App Shared Widgets WidgetsShared Watch WatchWidgets SynaxariCore/Sources)
say() { if [ -z "$2" ]; then echo "ok   $1"; else echo "FAIL $1"; echo "$2" | sed 's/^/     /' | head -40; BAD=1; fi; }
KITS='firebase|google-?analytics|mobileads|crashlytics|fbsdk|appsflyer|mixpanel|amplitude|segment-?analytics|posthog|sentry(sdk)?|flurry|adjustsdk|branchsdk|onesignal|datadog|bugsnag|AppTrackingTransparency|ATTrackingManager|AdSupport|ASIdentifierManager|AdServices|SKAdNetwork|MetricKit'
say "LICENSE is GPLv3" "$(grep -q 'Version 3, 29 June 2007' LICENSE || echo 'wrong or missing text')"
say "every source file has an SPDX header" "$(find "${SRC[@]}" tools -name '*.swift' -exec grep -L 'SPDX-License-Identifier: GPL-3.0-or-later' {} + ; find tools -name '*.py' -exec grep -L 'SPDX-License-Identifier: GPL-3.0-or-later' {} +)"
say "no tracking, analytics, advertising or crash reporting kits" "$(grep -rnEi "$KITS" "${SRC[@]}" project.yml SynaxariCore/Package.swift --include='*.swift' --include='*.yml')"
say "no third-party packages" "$(grep -nE 'url: *"?https?://|\.package\(url' project.yml SynaxariCore/Package.swift)"
say "only Apple frameworks and SynaxariCore are imported" "$(grep -rhoE '^(@testable )?import [A-Za-z]+' "${SRC[@]}" SynaxariCore/Package.swift --include='*.swift' | awk '{print $NF}' | sort -u | grep -vxE 'AVKit|ImageIO|MapKit|SwiftUI|WidgetKit|Foundation|Observation|UIKit|XCTest|Testing|PackageDescription|SynaxariCore|Synaxari')"
say "no networking code at all" "$(grep -rnE 'URLSession|NWConnection|URLRequest|CFSocket|WKWebView|SFSafariViewController|Data\(contentsOf: *URL\(string|AsyncImage|import Network' "${SHIP[@]}" --include='*.swift')"
say "a map appears only after a tap" "$(grep -rn 'Map(initialPosition' "${SHIP[@]}" --include='*.swift' | grep -v 'App/DetailViews.swift'; grep -q 'if map {' App/DetailViews.swift || echo 'the map is not behind its button')"
say "no forced unwraps, forced tries or fatal errors in shipped code" "$(grep -rnE 'try!|as!|fatalError|preconditionFailure|[A-Za-z0-9_)\]]!([^=A-Za-z0-9"]|$)' "${SHIP[@]}" --include='*.swift' | grep -vE ':[0-9]+: *//')"
say "no secrets" "$(grep -rnEI 'BEGIN [A-Z ]*PRIVATE KEY|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{30,}|xox[baprs]-|AIza[0-9A-Za-z_-]{35}|(api|secret)[_-]?key *[:=] *["'"'"'][^"'"'"']{8,}' . --exclude-dir=build --exclude-dir=.git --exclude=audit.sh; find . -path ./build -prune -o \( -name '*.p8' -o -name '*.p12' -o -name '*.mobileprovision' -o -name '.env' \) -print)"
say "privacy manifest declares nothing collected" "$(python3 - <<'P'
import plistlib
p = plistlib.load(open("Shared/Resources/PrivacyInfo.xcprivacy", "rb"))
if p.get("NSPrivacyTracking") is not False or p.get("NSPrivacyTrackingDomains") or p.get("NSPrivacyCollectedDataTypes"): print("tracking or collected data declared")
P
)"
say "no permission is asked for" "$(grep -n 'UsageDescription\|UIBackgroundModes\|NSAppTransportSecurity' project.yml)"
say "app icons are 1024 pixels without transparency" "$(python3 - <<'P'
import glob, struct
found = glob.glob("App/**/AppIcon.appiconset/*.png", recursive=True) + glob.glob("Watch/**/AppIcon.appiconset/*.png", recursive=True)
if len(found) < 2: print("an icon is missing")
for f in found:
    b = open(f, "rb").read(33); w, h, depth, colour = struct.unpack(">IIBB", b[16:26])
    if (w, h) != (1024, 1024) or colour in (4, 6): print(f, w, h, "colour type", colour)
P
)"
say "data is valid and the JSON in the app is up to date" "$(python3 tools/ingest.py --check | grep -v ' 0 problems$' | grep .)"
if [ "${1:-}" = --built ]; then
  say "every text in the code is translated" "$(python3 tools/strings.py --check | grep -v ' 0 problems$' | grep .)"
  A=build/archives/Synaxari-unsigned.xcarchive/Products/Applications/Synaxari.app
  say "the archived app links to Apple frameworks only" "$([ -d "$A" ] || echo 'no archive: run scripts/archive-check.sh'; find "$A" -type f -perm +111 ! -name '*.plist' -exec sh -c 'file -b "$1" | grep -q Mach-O && otool -L "$1" | grep "^	"' _ {} \; | awk '{print $1}' | sort -u | grep -vE '^(/System/Library|/usr/lib|@rpath/SynaxariCore)')"
  say "the archived app has no tracking names in it" "$(find "$A" -type f -perm +111 -exec sh -c 'file -b "$1" | grep -q Mach-O && strings -a "$1"' _ {} \; | grep -Ei 'firebase|crashlytics|appsflyer|mixpanel|amplitude|posthog|ATTrackingManager|ASIdentifierManager|doubleclick' | sort -u)"
else say "texts are complete in every language" "$(python3 tools/strings.py --static --check | grep -v ' 0 problems$' | grep .)"; fi
[ $BAD = 0 ] && echo "All checks passed."; exit $BAD
