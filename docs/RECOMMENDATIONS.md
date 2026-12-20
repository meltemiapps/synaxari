# What I recommend for Synaxari

## Before the first public version

1. **A reviewer.** Ask a theologian, a priest or a diocese office to read the Greek stories and sign them off. The app can already mark each saint as reviewed.
2. **More saints, in this order:** name days people actually celebrate, then the patron of every Greek municipality and Cypriot community, then at least one saint for each day of the year, then the rest.
3. **Pictures with clear rights.** Start with out-of-copyright icons from Wikimedia Commons and museums with open collections. For modern icons and churches, ask the iconographer, the parish or the photographer in writing. Keep that permission.
4. **Films as links first.** Films inside the app make it large and need more rights. Monasteries, dioceses and public broadcasters may allow a link.
5. **Native readers for each language.** The 22 languages besides Greek and English are my own drafts.

## Features worth adding next

- **Name days** as their own list and widget: "who do I call today?" is the most common question in Greece.
- **Fasting guide**, by the new or the old calendar, with a note that a person's priest or doctor decides exceptions.
- **Reminders** for chosen saints and name days. They can be planned on the device without a server.
- **Local panigiria:** village, usual dates, and who to ask. Give each entry a source and a "last confirmed" year, since they change.
- **A printable month** and an export to the device's own calendar.
- **Readings of the day**, with permission for the translation used.

## Places, and the conditions there

- The theme follows the saint's place: Aegean, Ionian, Athos forest, Byzantine city, Cyprus, desert. Keep to six. More would make the app look inconsistent.
- Public holidays differ by city and by year, and a Sunday feast may be moved. Show the source and the data version, as the app does now.
- Mount Athos, Jerusalem and Sinai use the old calendar. Say it on the page instead of expecting people to know.
- Church visits: modest clothing, no photographs without asking, and quiet during services. Mount Athos admits men only and needs a permit arranged in advance. Panigiria in August mean heat, full ferries and full rooms, so book early and carry water.
- If you add opening hours or weather later, they need the internet. Keep them optional and off at first, so that "works offline" and "collects nothing" stay true.

## Privacy and licence

- Keep no accounts, no analytics and no third-party code. `scripts/audit.sh` and the CI fail when any appears.
- If you want to know how people use the app, ask for e-mail feedback instead of measuring.
- The GPL asks you to offer the source of every version you ship. Publish the repository before the first TestFlight build for people outside your team, and add its address to the licence screen.
- App stores add conditions that the GPL does not allow by itself. `COPYING.APPSTORE.md` gives the extra permission. Everyone who contributes must agree to it.
- Texts copied from Wikipedia are CC BY-SA, which is a different licence. The stories here are written fresh and only checked against it. Keep doing that.
