#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Looks for every date of the data in the page named as its source, and writes docs/DATA_CHECK.md. Needs the internet; the app never does.
A date that is found is a first check, not a historical review: a person still has to read the entry."""
import datetime, html, json, pathlib, re, time, urllib.parse, urllib.request
R = pathlib.Path(__file__).resolve().parent.parent; D = R / "SynaxariCore/Sources/SynaxariCore/Resources/Seed"; C = R / "build/sources"; C.mkdir(parents=True, exist_ok=True)
EN = "January February March April May June July August September October November December".split()
EL = "Ιανουαρίου Φεβρουαρίου Μαρτίου Απριλίου Μα[ΐϊί]ου Ιουνίου Ιουλίου Αυγούστου Σεπτεμβρίου Οκτωβρίου Νοεμβρίου Δεκεμβρίου".split()
def get(url):
    for k in range(5):
        try: return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (synaxari source check)"}), timeout=60).read().decode("utf8", "replace")
        except urllib.error.HTTPError as e:
            if e.code == 404: return ""
            time.sleep(20 * (k + 1))
        except OSError: time.sleep(10)
    return ""
def file(url): return C / (re.sub(r"\W+", "_", urllib.parse.unquote(url))[-120:] + ".txt")
def load(urls):
    wiki = {}
    for u in urls:
        if file(u).exists(): continue
        if m := re.match(r"https://(\w+)\.wikipedia\.org/wiki/(.+)", u): wiki.setdefault(m[1], {})[urllib.parse.unquote(m[2]).replace("_", " ")] = u
        else: file(u).write_text(re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", get(u)))))
    for lang, pages in wiki.items():
        names = list(pages)
        for i in range(0, len(names), 15):
            q = dict(action="query", prop="revisions", rvprop="content", rvslots="main", redirects=1, format="json", formatversion=2, titles="|".join(names[i:i + 15])); to = {}
            while True:
                d = json.loads(get(f"https://{lang}.wikipedia.org/w/api.php?" + urllib.parse.urlencode(q)) or "{}")
                for r in d.get("query", {}).get("normalized", []) + d.get("query", {}).get("redirects", []): to[r["from"]] = r["to"]
                for p in d.get("query", {}).get("pages", []):
                    if "revisions" in p:
                        for n in names[i:i + 15]:
                            t = n
                            for _ in range(3): t = to.get(t, t)
                            if t == p["title"]: file(pages[n]).write_text(p["revisions"][0]["slots"]["main"]["content"])
                if "continue" not in d: break
                q.update(d["continue"]); time.sleep(2)
            time.sleep(3)
def found(url, d):
    if not file(url).exists() or not file(url).read_text(): return None
    t = file(url).read_text(); t = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]|&nbsp;", lambda m: m[1] or " ", t)
    if "pascha" in d: return "movable"
    e, g, n = EN[d["month"] - 1], EL[d["month"] - 1], d["day"]
    ab = e[:3]
    return bool(re.search(rf"(?<!\d)0?{n}(?:st|nd|rd|th|η|ης)?(?:\s+of)?(?:[\s{{}}|,–-]|&ndash;)+(?:\d+\s+)?(?:{e}|{g})|(?:{e}|{ab}\.?)[\s|]+0?{n}(?!\d)|\|0?{d['month']}\|0?{n}(?!\d)", t, re.I)) or bool(re.search(rf"(?<!\d){n}\s*(?:and|&|,|και|–)\s*\d+\s+(?:{e}|{g})", t, re.I))
items = [("saint", s["id"], f, s["sources"]) for s in json.loads((D / "saints.json").read_text()) for f in s["feasts"]] + [("celebration", c["id"], c["date"], c["sources"]) for c in json.loads((D / "celebrations.json").read_text())]
load(sorted({u for i in items for u in i[3]}))
res = {True: [], False: [], None: [], "movable": []}
for kind, i, d, us in items:
    r = [found(u, d) for u in us]; u = " ".join(us)
    res[True if True in r else r[0]].append((kind, i, f"P{d['pascha']:+d}" if "pascha" in d else f"{d['month']}-{d['day']}", u))
out = ["# Source check", "", f"Run on {datetime.date.today()} by `tools/verify_sources.py`. A found date is a first check only; every entry still needs a person's review.", "",
       f"- {len(res[True])} fixed dates found on the page named as their source", f"- {len(res['movable'])} movable dates, computed from Pascha, checked by the unit tests and by hand", f"- {len(res[False])} dates not found on that page", f"- {len(res[None])} sources that could not be read", ""]
for k, t in ((False, "Not found, check by hand"), (None, "Source not readable")):
    if res[k]: out += [f"## {t}", ""] + [f"- {a} `{b}` {c}: {u}" for a, b, c, u in res[k]] + [""]
(R / "docs").mkdir(exist_ok=True); (R / "docs/DATA_CHECK.md").write_text("\n".join(out)); print("\n".join(out))
