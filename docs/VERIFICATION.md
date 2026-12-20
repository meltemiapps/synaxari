# Verification, 20 December 2026

Version 1.0.0 (1), data 2026.12.1. Xcode 27.2 (27B52), iOS 27.2 and watchOS 27.2 SDKs and simulators. Every row comes from one run of `bash scripts/verify.sh`, which deletes earlier build output first.

## Ledger

| Command | Where | Result | Time |
| --- | --- | --- | --- |
| `bash scripts/audit.sh` | source | PASS, 14 checks | 1 s |
| `bash scripts/core-tests.sh` | this Mac | PASS, 19 tests | 14 s |
| `bash scripts/build.sh` | iOS and watchOS simulator SDKs, all 4 targets | PASS, 0 compiler warnings (warnings are errors) | 48 s |
| `bash scripts/test.sh "Synaxari iPhone"` | iPhone 18 Pro simulator, iOS 27.2 | PASS, 10 unit and 20 screen tests | 16 min |
| `bash scripts/test.sh "Synaxari iPad"` | iPad Pro 13-inch (M5) simulator, iOS 27.2 | PASS, 10 unit and 20 screen tests | 19 min |
| `bash scripts/watch-test.sh` | Apple Watch Series 12 46 mm simulator, watchOS 27.2 | PASS, 10 pages opened | 2 min |
| `bash scripts/archive-check.sh` | iOS device SDK, Release, unsigned | PASS, 13 MB app | 38 s |
| `bash scripts/audit.sh --built` | source and archive | PASS, 16 checks | 1 s |

Faults that the tests or a look at the screens found, all fixed: settings were lost at every launch; filters and rows broke at the largest text sizes; Settings rows were black instead of glass; a holiday appeared twice on Today; the chosen iPad sidebar row and the Apple Watch titles were hard to read; the Watch saint button was cut off.

## Not verified

- A real iPhone, iPad or Apple Watch, and any system older than 27.2. The code supports iOS 18 and watchOS 11, but the older look has only been compiled.
- Complications and Lock Screen widgets are built but were not looked at. The Home Screen widgets were, in the system's gallery.
- The fastlane lanes and the GitHub workflow passed a syntax check only. fastlane is not installed here and nothing has been pushed.
- Signing, the signed export and the upload.
- The history in the stories. `docs/DATA_CHECK.md` shows that 179 fixed dates appear on their source page; two need checking by hand. Every saint is marked as pending review.
- The translations. No native speaker has read them.

## What is on which disk

On P310-01: the project, all build output, test results, archives, and the project's own three simulators (`build/`, about 9 GB). Nothing was added to Xcode's own simulator list.

On the Mac's internal disk, and not movable by this project: Xcode itself, the simulator system images (about 23 GB, managed by macOS), and small caches and logs that Apple's tools always write to `~/Library` and `/private/var/folders`. At most 100 MB of those changed during a full run, part of it from other apps. No system path or setting was changed.

## By hand, before TestFlight

1. **Team ID and signing.** The team must be in `Config/Local.xcconfig`. Xcode must be signed in to that team, or there must be an App Store Connect key.
2. **Identifiers** `uk.co.meltemiapps.synaxari`, `.widgets`, `.watchkitapp`, `.watchkitapp.widgets`, and the App Group `group.uk.co.meltemiapps.synaxari`. Automatic signing creates them when the account may do so.
3. **App Store Connect record** for that bundle ID, with the name Synaxari if it is free.
4. **Public source.** Publish the repository before people outside the team get a build, and add its address to the licence screen.
5. **Review of the content** by someone with the right knowledge. Clear the rights before adding any picture or film.

## TestFlight checklist

- [x] Unsigned release archive builds
- [x] App icon 1024 × 1024, no transparency
- [x] Privacy manifest: no tracking, nothing collected
- [x] Export compliance answered (`ITSAppUsesNonExemptEncryption` is false)
- [x] No permission prompts
- [ ] The five steps above
- [ ] Signed archive and upload:

```
TEAM_ID=YOURTEAMID bash scripts/ship-testflight.sh
```

For a signed `.ipa` without an upload: `EXPORT_ONLY=1 TEAM_ID=YOURTEAMID bash scripts/ship-testflight.sh`. For each later upload: `BUMP=1 bash scripts/ship-testflight.sh`.

With fastlane and `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_PATH` set: `fastlane export`, then `fastlane pilot`.
