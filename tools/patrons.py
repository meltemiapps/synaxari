#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Adds the patron saints of towns in Greece and Cyprus from the list of patron saints of the Orthodox Synaxaristis (saint.gr/patrons.aspx),
with each feast date read from the saint's own page there and the town's position from OpenStreetMap. Writes data/places.txt and
data/celebrations.txt; existing entries are kept and differences are printed for a person to check. Needs build/sources from a run with the internet."""
import json, pathlib, re, unicodedata
R = pathlib.Path(__file__).resolve().parent.parent; B = R / "build/sources"
rows = [r for r in json.load(open(B / "saintgr/patrons.json")) if r[1] in ("Ελλάδα", "Κύπρος")]
dates = json.load(open(B / "saintgr/patron_dates.json")); en = json.load(open(B / "patron_en.json")); geo = json.load(open(B / "geocode.json"))
norm = lambda s: "".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn").replace("ς", "σ").strip()
places = [l.split("|") for l in (R / "data/places.txt").read_text().splitlines() if l and not l.startswith("#")]
cel_lines = (R / "data/celebrations.txt").read_text().rstrip("\n").split("\n")
cels = [l.split("|") for l in cel_lines if l and not l.startswith("#")]
saints = {}
for l in (R / "data/saints.txt").read_text().splitlines():
    if l.startswith("@"): cur = l[1:].split("|")[0]
    if l.startswith("wiki "): saints[l[5:].split(";")[0].strip().removeprefix("https://www.saint.gr")] = cur
byname = {norm(p[1]): p for p in places}; ids = {p[0] for p in places}
def date(link):
    d, kind, text = dates.get(link, [None, None, ""])
    if d: m, dd = map(int, d.split("-")); return f"{m}-{dd}"
    if m := re.search(r"(\d+) ημέρες (μετά|πριν) το Άγιο Πάσχα", text): return f"P{'+' if m[2] == 'μετά' else '-'}{m[1]}"
    months = "Ιανουαρίου Φεβρουαρίου Μαρτίου Απριλίου Μαΐου Ιουνίου Ιουλίου Αυγούστου Σεπτεμβρίου Οκτωβρίου Νοεμβρίου Δεκεμβρίου".split()
    if m := re.search(r"στις (\d+) (\w+) εκάστου έτους", text):
        if m[2] in months: return f"{months.index(m[2]) + 1}-{m[1]}"
def latin(s):
    """Greek to Latin letters after ELOT 743, for town names that the map gives only in Greek."""
    s = unicodedata.normalize("NFD", s); s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    for a, b in (("ου", "ou"), ("Ου", "Ou"), ("αυ", "av"), ("ευ", "ev"), ("μπ", "b"), ("Μπ", "B"), ("ντ", "d"), ("Ντ", "D"), ("γκ", "g"), ("Γκ", "G"), ("γγ", "ng"), ("θ", "th"), ("Θ", "Th"), ("χ", "ch"), ("Χ", "Ch"), ("ψ", "ps"), ("Ψ", "Ps")): s = s.replace(a, b)
    return s.translate(str.maketrans("αβγδεζηικλμνξοπρσςτυφωΑΒΓΔΕΖΗΙΚΛΜΝΞΟΠΡΣΤΥΦΩ", "avgdeziiklmnxoprsstyfoAVGDEZIIKLMNXOPRSTYFO")).replace("f", "f")
def slug(s): return re.sub(r"[^a-z0-9]+", "-", unicodedata.normalize("NFKD", s.lower()).encode("ascii", "ignore").decode()).strip("-")
new_places, new_cels, notes = [], [], []
# Entries of the list that its own pages contradict: Paros is linked to Arsenius the Great, but the island keeps Saint Arsenios of Paros.
WRONG = {("Πάρος", "/1528/saint.aspx")}
for city, country, patron, link in rows:
    if (city, link) in WRONG: continue
    c = "GR" if country == "Ελλάδα" else "CY"; d = date(link) if link else None
    if not d: notes.append(f"skipped {city}: no fixed or Pascha-based date for {patron}"); continue
    key = norm(re.sub(r"\s*\(.*?\)", "", city))
    p = byname.get(key)
    if not p:
        g = geo.get(f"{city}|{country}")
        if not g: notes.append(f"skipped {city}: not found on the map"); continue
        name_en = re.sub(r"^(Municipal Unit|Municipality|Community) of ", "", g["display_name"].split(",")[0].split(" - ")[0].strip()); name_en = latin(name_en) if re.search("[α-ωΑ-Ω]", unicodedata.normalize("NFD", name_en)) else name_en; pid = slug(name_en) or slug(city)
        while pid in ids: pid += "-" + c.lower()
        lat, lon = round(float(g["lat"]), 2), round(float(g["lon"]), 2)
        kind = "island" if g.get("type") == "island" else "village" if g.get("type") in ("village", "hamlet") else "city"
        theme = "cyprus" if c == "CY" else "ionian" if lon < 21.3 and 36.0 < lat < 40.0 else "byzantine" if lat > 39.6 else "aegean"
        p = [pid, city, name_en, c, kind, f"{lat}", f"{lon}", theme]; ids.add(pid); byname[key] = p; new_places.append(p)
    pid = p[0]
    same = [x for x in cels if x[3] == pid and x[1] == "patron"]
    if any(x[4] == d for x in same): continue
    if same: notes.append(f"{p[2]}: the app has {', '.join(x[4] + ' ' + x[6] for x in same)}; the Synaxaristis gives {d} {en[link]}")
    cid = f"{pid}-patron" + ("" if not same and f"{pid}-patron" not in {x[0] for x in cels} else f"-{slug(en[link])[:20]}")
    row = [cid, "patron", c, pid, d, f"{patron}, πολιούχος {city}", f"{en[link]}, patron saint of {p[2]}", saints.get(link, "-"), "https://www.saint.gr" + link, "n"]
    cels.append(row); new_cels.append(row)
(R / "data/places.txt").write_text((R / "data/places.txt").read_text().rstrip("\n") + "\n" + "".join("|".join(p) + "\n" for p in new_places))
(R / "data/celebrations.txt").write_text("\n".join(cel_lines) + "\n" + "".join("|".join(r) + "\n" for r in new_cels))
print(f"{len(new_places)} places and {len(new_cels)} patron feasts added"); print("\n".join(notes))
