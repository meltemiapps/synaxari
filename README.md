# Orthodox Saints

<a href="https://apps.apple.com/app/id6849978279"><img src="https://tools.applemarketingtools.com/api/badges/download-on-the-app-store/black/en-us" alt="Download on the App Store" height="40"></a>

Website: [meltemiapps.co.uk/orthodox-saints](https://meltemiapps.co.uk/orthodox-saints/)

The app is called Orthodox Saints on the App Store. Its code name, project and repository are Synaxari (Συναξάρι).

The saints of the Greek Orthodox Church for iPhone, iPad and Apple Watch: their stories, feasts and places, with the national and local holidays of Greece, Cyprus and Orthodox communities abroad. It works offline and collects nothing ([PRIVACY.md](PRIVACY.md)).

**The data is a sample that still needs a historical review**: 54 saints, 90 places, 124 celebrations and no pictures yet. See [docs/DATA.md](docs/DATA.md) and [docs/DATA_CHECK.md](docs/DATA_CHECK.md).

- Today, saints, holidays and calendar, with search and filters by month, country and type
- New calendar (Greece, Cyprus) or old calendar (Mount Athos, Jerusalem), with Pascha and the feasts that follow it
- Themes that follow the place of each saint: Aegean, Ionian, Athos, Byzantine, Cyprus, desert
- Widgets for the Home Screen and Lock Screen, and Apple Watch complications
- Interface in the 24 official languages of the European Union, stories in Greek and English. The device's language is used when the app has it, otherwise English, or Greek if chosen in Settings

Needs iOS 18, iPadOS 18 or watchOS 11. Liquid Glass appears from version 26; older systems get a material look. No third-party code.

## Layout

| Folder | What it holds |
| --- | --- |
| `data`, `tools` | Saints, places, celebrations and interface texts as plain text, and the scripts that check them |
| `SynaxariCore` | Swift package: church calendar, data, search, languages |
| `App`, `Widgets` | iPhone and iPad app and its widgets |
| `Watch`, `WatchWidgets`, `WidgetsShared` | Apple Watch app, complications, and the widget both platforms use |
| `Shared` | Texts, settings and the Liquid Glass theme |
| `Tests`, `UITests` | Checks of the finished app bundle, and screen tests |
| `scripts`, `fastlane`, `.github` | Build, test, audit, TestFlight and CI |

## Build and test

You need Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen), which writes `Synaxari.xcodeproj` from `project.yml`. Builds write into `build/`, simulators included. Outside the author's disk, put `ALLOW_ANY_DISK=1` in front.

```
bash scripts/simulators.sh       # once: the project's own iPhone, iPad and Watch simulators
bash scripts/build.sh            # all apps and widgets
bash scripts/core-tests.sh       # calendar, data and search tests on the Mac
bash scripts/test.sh             # unit and screen tests on iPhone, then iPad
bash scripts/watch-test.sh       # opens every Apple Watch page
bash scripts/archive-check.sh    # unsigned release archive
bash scripts/audit.sh --built    # trackers, licence, secrets, data, translations, archive
bash scripts/verify.sh           # all of the above from scratch, about 45 minutes
```

## TestFlight

```
TEAM_ID=ABCDE12345 bash scripts/ship-testflight.sh
```

Add `BUMP=1` for each later upload. The script never submits to App Review. [docs/VERIFICATION.md](docs/VERIFICATION.md) lists what must be done by hand first.

## Licence

Source: https://github.com/meltemiapps/synaxari


Copyright © 2026 Meltemi Apps Ltd. GNU General Public License, version 3 or later, with an additional permission for app stores ([COPYING.APPSTORE.md](COPYING.APPSTORE.md)).
