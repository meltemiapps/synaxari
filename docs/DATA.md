# Data: format, sources and how to add to it

The current data is a **sample** (`"status": "sample"` in `meta.json`): 54 saints, 90 places and 124 celebrations. The full Greek calendar names several saints for most days of the year. Every saint is marked `"review": "pending"` and the app says so on its page, until a person with the right knowledge has checked it.

## The pipeline

```
data/*.txt, data/media.jsonl   what people edit
      │  python3 tools/ingest.py            checks everything, then writes
      ▼
SynaxariCore/…/Resources/Seed/*.json        what the app reads (schema 1, version from data/VERSION)
      │  python3 tools/verify_sources.py    looks for each date on the page named as its source (needs a connection)
      ▼
docs/DATA_CHECK.md                          what was found and what a person must look at
```

`ingest.py` writes nothing when it finds a problem. It refuses duplicate or malformed IDs, dates that do not exist, unknown places, saints or kinds, a missing Greek or English text, a Greek and an English story with a different number of parts or different years, and pictures without a file, checksum, author, allowed licence or source. `Seed.problems()` repeats the important checks in Swift, in the unit tests and on the data inside the finished app.

The language of a story is never machine-chosen: Greek readers get Greek, everyone else gets English and a line that says so.

## `data/saints.txt`

```
@id|Greek name|English name|kind|century
feasts 10-26:main 4-23:main:1
places thessaloniki:patron
links george:tradition
names Δημήτρης, Δήμητρα|Dimitris, Dimitra
wiki https://www.saint.gr/2649/saint.aspx
review pending
EL first paragraph||second paragraph
EN first paragraph||second paragraph
```

- **feasts**: `month-day:kind`, or `P+50:kind` for days counted from Pascha. A third part means "not before Pascha plus this many days", as for Saint George. Write the day of the church calendar. With the new calendar it is the civil day; with the old calendar the app moves fixed feasts 13 days later (valid until 2099). National and local holidays never move.
- **feast kinds**: main, synaxis, nativity, martyrdom, relics, annunciation, dormition, entrance, memorial. The main feast, the day the whole Church keeps, comes first; other days (a translation of relics, a local memorial) follow it. The app shows the first one in lists.
- **kinds**: prophet, apostle, martyr, bishop, monastic, healer, equal, theotokos, group
- **place roles**: born, lived, martyred, relics, patron, honoured. The patron place, or else the first, gives the page its theme.
- **links**: companion, family, tradition, contemporary, sharedFeast. One direction is enough.
- **wiki**: the sources, full `https://` addresses separated by `;`. Use the saint's page in the Orthodox Synaxaristis (saint.gr), which gives the feast and the church calendar of the Church of Greece. Wikipedia is refused by `tools/ingest.py`: anyone can change it.
- **review**: `pending`, or `reviewed` after a person has checked it. Negative centuries are BC.

## `data/places.txt`

`id|Greek|English|country (ISO 3166)|city, village, island, region or monastic|latitude|longitude|theme`

Themes: aegean, ionian, athos, byzantine, cyprus, desert.

## `data/celebrations.txt`

`id|kind|countries|place or -|date|Greek|English|saint or -|source|public holiday y or n`

Kinds: national, liberation, memorial, patron, religious, school, local.

What belongs here: feasts of the Orthodox Church and the public holidays of Greece and Cyprus. National days of other countries do not, nor feasts of other churches.
Sources: `holidays` is the list of legal holidays of the Hellenic Labour Inspectorate, `holidays-cy` the Cyprus government list, a feast or patron saint
cites its page in the Orthodox Synaxaristis, and a liberation day cites the town's or region's own site. The patron saints of 160 towns come from
the Synaxaristis list of patrons (saint.gr/patrons.aspx) through `tools/patrons.py`, which prints where that list and this file disagree.
A local church can keep a custom the list leaves out: the Metropolis of the town has the last word.

## `data/media.jsonl`: pictures and films

One JSON object per line. There is no picture in the sample, because none has been cleared yet, and the app shows a gold medallion with "No licensed picture yet" instead of inventing a portrait.

```json
{"saint": "nicholas", "type": "photo", "file": "nicholas.jpg", "sha256": "…", "credit": "Author, museum", "licence": "CC0-1.0", "source": "https://commons.wikimedia.org/wiki/File:…"}
```

**Saint artwork** (`"type": "art"`, licence `OWN`) is modern artwork by Meltemi Apps in the app's Liquid Glass style. The app shows it on the saint's page, in lists, widgets and on the Watch, always with the line "Artistic depiction, not a historical icon". To add some, put the picture in `Design/saints/<saint id>.jpg` and run `python3 tools/add_art.py`, then `python3 tools/ingest.py`. Prompts for the saints that have none yet are in `docs/ARTWORK.md`.

Put the file in `SynaxariCore/Sources/SynaxariCore/Resources/Media/`. Allowed licences: CC0-1.0, PD, CC BY 3.0 and 4.0, CC BY-SA 3.0 and 4.0. An `https://` address instead of a file name is offered as a link only and opens in the browser; the app does not download it. Remember that an old icon is out of copyright but a new photograph of it may not be.

## Adding a saint

1. Write the block, with your own words and at least one source.
2. Run `python3 tools/ingest.py`, then `python3 tools/verify_sources.py`.
3. Raise `data/VERSION`, run `bash scripts/core-tests.sh` and `bash scripts/audit.sh`.
4. After a person has checked it, add `review reviewed`.
