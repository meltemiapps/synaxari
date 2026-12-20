# Privacy

Synaxari collects no data.

- No tracking, no analytics, no advertising, no accounts and no third-party code.
- Saints, places, holidays and stories are stored inside the app. Everything except the map works without a connection.
- Your settings (language, calendar, place and theme) stay on your device, in a folder shared only with the app's own widgets. Your device backup may include them. The Apple Watch app keeps its own settings.
- The app never asks for your location, contacts, photos, notifications or any other permission.
- **Map:** nothing loads until you tap "Show on Apple Maps". Then Apple's map service receives the area you look at, under Apple's own privacy policy.
- **Web links** (sources, and later pictures or films on the web) open in your browser, where each site has its own policy.
- Deleting the app deletes its settings.

`scripts/audit.sh` enforces this on the source, and the app's tests repeat it on the finished bundle. The privacy manifest is `Shared/Resources/PrivacyInfo.xcprivacy`.
