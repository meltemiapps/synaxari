#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Turns data/*.txt into the JSON the app reads, and refuses anything incomplete. See docs/DATA.md for the format.
   ingest.py          check and write
   ingest.py --check  check only, and fail when the JSON in the app is not up to date"""
import calendar, hashlib, json, pathlib, re, sys, urllib.parse
R = pathlib.Path(__file__).resolve().parent.parent; OUT = R / "SynaxariCore/Sources/SynaxariCore/Resources/Seed"; MEDIA = R / "SynaxariCore/Sources/SynaxariCore/Resources/Media"
bad = []; err = lambda *a: bad.append(" ".join(map(str, a)))
KINDS = "prophet apostle martyr bishop monastic healer equal theotokos group".split()
FEASTS = "main synaxis nativity martyrdom relics annunciation dormition entrance memorial".split()
ROLES = "born lived martyred relics patron honoured".split()
RELATIONS = "companion family tradition contemporary sharedFeast".split()
CELEBRATIONS = "national liberation memorial patron religious school local".split()
THEMES = "aegean ionian athos byzantine cyprus desert".split()
LICENCES = {"OWN", "CC0-1.0", "PD", "CC-BY-4.0", "CC-BY-3.0", "CC-BY-SA-4.0", "CC-BY-SA-3.0"}
# Official lists of public holidays. Feasts and patron saints cite the Orthodox Synaxaristis (saint.gr) row by row; Wikipedia is not used.
SOURCES = {"holidays": "https://www.hli.gov.gr/ergasiakes-scheseis/nomothesia-ergasiakes-scheseis/amoivi/kyriaki-argies-amoivi/imeres-argias-2/",
           "holidays-cy": "https://www.gov.cy/mfa-highcomnairobi/en/the-embassy/working-hours-and-holidays/"}
def src(s):
    s = s.strip()
    if s in SOURCES: s = SOURCES[s]
    if not s.startswith("https://") or "wikipedia.org" in s: err("source must be an https link outside Wikipedia:", s)
    return urllib.parse.quote(s, safe=":/%,()'_-.")
def date(s, who):
    if m := re.fullmatch(r"P([+-]\d+)", s): return {"pascha": int(m[1])}
    m = re.fullmatch(r"(\d+)-(\d+)", s)
    if not m or not 1 <= int(m[1]) <= 12 or not 1 <= int(m[2]) <= calendar.monthrange(2024, int(m[1]))[1]: err(who, "bad date", s); return {}
    return {"month": int(m[1]), "day": int(m[2])}
def rows(name, n):
    for l in (R / "data" / name).read_text().splitlines():
        if l.strip() and not l.startswith("#"):
            p = [x.strip() for x in l.split("|")]
            if len(p) != n or not all(p): err(name, "needs", n, "filled fields:", l)
            else: yield p
def unique(items, what):
    seen = set()
    for i in items:
        if i["id"] in seen: err("duplicate", what, i["id"])
        if not re.fullmatch(r"[a-z0-9-]+", i["id"]): err("bad id", i["id"])
        seen.add(i["id"])
    return seen
places = []
for i, el, en, c, kind, lat, lon, theme in rows("places.txt", 8):
    if theme not in THEMES: err(i, "theme", theme)
    if not (-90 <= float(lat) <= 90 and -180 <= float(lon) <= 180): err(i, "position")
    places.append({"id": i, "name": {"el": el, "en": en}, "country": c, "kind": kind, "latitude": float(lat), "longitude": float(lon), "theme": theme})
P = unique(places, "place")
saints = []
for block in re.split(r"^@", (R / "data/saints.txt").read_text(), flags=re.M)[1:]:
    head, *lines = block.strip().split("\n"); h = head.split("|")
    if len(h) != 5: err("saint header:", head); continue
    f = {k: v for k, _, v in (l.partition(" ") for l in lines)}
    i, el, en, kind, century = h
    for k in ("feasts", "places", "wiki", "EL", "EN"):
        if not f.get(k): err(i, "has no", k); f[k] = f.get(k, "")
    if kind not in KINDS: err(i, "kind", kind)
    feasts = []
    for x in f["feasts"].split():
        d, k, *late = x.split(":")
        if k not in FEASTS: err(i, "feast kind", k)
        feasts.append(date(d, i) | {"kind": k} | ({"notBeforePaschaPlus": int(late[0])} if late else {}))
    if [x["kind"] for x in feasts].count("main") > 1 or ("main" in [x["kind"] for x in feasts] and feasts[0]["kind"] != "main"): err(i, "the main feast must be the only one and listed first")
    story = {"el": f["EL"].split("||"), "en": f["EN"].split("||")}
    if len(story["el"]) != len(story["en"]) or min(len(p) for l in story.values() for p in l) < 60: err(i, "story parts differ or are too short")
    if not re.search("[Α-ω]", f["EL"]) or re.search("[Α-ω]", f["EN"]): err(i, "story in the wrong language")
    nums = lambda s: sorted(n for n in re.findall(r"\d{3,4}", s))
    if nums(f["EL"]) != nums(f["EN"]): err(i, "years differ between Greek and English:", nums(f["EL"]), nums(f["EN"]))
    names = f.get("names", "|").split("|")
    saints.append({"id": i, "name": {"el": el, "en": en}, "kind": kind, "century": int(century), "feasts": feasts, "story": story,
                   "places": [dict(zip(("place", "role"), x.split(":"))) for x in f["places"].split()],
                   "links": [dict(zip(("saint", "relation"), x.split(":"))) for x in f.get("links", "").split()],
                   "nameDays": {l: [n.strip() for n in v.split(",") if n.strip()] for l, v in zip(("el", "en"), names)},
                   "media": [], "sources": [src(x) for x in f["wiki"].split(";")], "review": f.get("review", "pending")})
S = unique(saints, "saint"); by = {s["id"]: s for s in saints}
for s in saints:
    for p in s["places"]:
        if p["place"] not in P or p["role"] not in ROLES: err(s["id"], "place", p)
    for l in s["links"]:
        if l["saint"] not in S or l["relation"] not in RELATIONS or l["saint"] == s["id"]: err(s["id"], "link", l)
if not bad:                          # links work in both directions
    for s in saints:
        for l in list(s["links"]):
            if s["id"] not in [x["saint"] for x in by[l["saint"]]["links"]]: by[l["saint"]]["links"].append({"saint": s["id"], "relation": l["relation"]})
# Pictures and films: one JSON object per file, with its author, licence and source. Nothing is shown without them.
for line in (R / "data/media.jsonl").read_text().splitlines() if (R / "data/media.jsonl").exists() else []:
    if not line.strip(): continue
    m = json.loads(line); missing = [k for k in ("saint", "type", "file", "credit", "licence", "source") if not m.get(k)]
    if missing: err("media", m.get("file"), "lacks", missing); continue
    if m["saint"] not in S: err("media for an unknown saint", m["saint"]); continue
    if m["type"] not in ("photo", "video", "art"): err("media type", m["type"])
    if m["licence"] not in LICENCES: err(m["file"], "licence", m["licence"], "is not on the list")
    if not m["file"].startswith("https://"):
        p = MEDIA / m["file"]
        if not p.exists(): err("missing file", p.name)
        elif hashlib.sha256(p.read_bytes()).hexdigest() != m.get("sha256"): err(p.name, "does not match its checksum")
    by[m["saint"]]["media"].append({k: m[k] for k in ("type", "file", "credit", "licence", "source")})
celebrations = []
for i, kind, countries, place, d, el, en, saint, source, public in rows("celebrations.txt", 10):
    if kind not in CELEBRATIONS: err(i, "kind", kind)
    if place != "-" and place not in P: err(i, "place", place)
    if saint != "-" and saint not in S: err(i, "saint", saint)
    if not all(re.fullmatch("[A-Z]{2}", c) for c in countries.split(",")): err(i, "country", countries)
    celebrations.append({"id": i, "kind": kind, "countries": countries.split(","), "name": {"el": el, "en": en}, "date": date(d, i), "publicHoliday": public == "y", "sources": [src(source)]}
                        | ({"place": place} if place != "-" else {}) | ({"saint": saint} if saint != "-" else {}))
unique(celebrations, "celebration")
files = {"places.json": places, "saints.json": saints, "celebrations.json": celebrations}
body = {k: json.dumps(v, ensure_ascii=False, indent=1) + "\n" for k, v in files.items()}
body["meta.json"] = json.dumps({"schema": 1, "version": (R / "data/VERSION").read_text().strip(), "status": "release"}) + "\n"
if "--check" in sys.argv:
    for k, v in body.items():
        if not (OUT / k).exists() or (OUT / k).read_text() != v: err(k, "is not up to date: run tools/ingest.py")
elif not bad:
    OUT.mkdir(parents=True, exist_ok=True)
    for k, v in body.items(): (OUT / k).write_text(v)
print(f"{len(saints)} saints, {len(places)} places, {len(celebrations)} celebrations, {sum(len(s['media']) for s in saints)} media files, {len(bad)} problems"); print("\n".join(bad)); sys.exit(bool(bad))
