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

## TestFlight

On 20 December 2026 build 1.0.0 (1) was signed with team 6Q7HCLY6C6 and uploaded with `bash scripts/ship-testflight.sh`. App Store Connect record "Synaxari: Orthodox Saints", Apple ID 6849978279, SKU synaxari, primary language English (U.K.). TestFlight group "Internal" with automatic distribution. Source: https://github.com/meltemiapps/synaxari

For each later upload:

```
BUMP=1 bash scripts/ship-testflight.sh
```

## Before App Review

1. Review of the content by someone with the right knowledge, and the rights for any picture or film.
2. Native readers for the translations.
3. Testing on a real iPhone, iPad and Apple Watch.
4. App Store texts, screenshots, privacy answer ("Data Not Collected"), age rating and a web page, as for the other apps.
5. Submission only on the owner's explicit yes.
