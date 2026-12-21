#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Adds the owner's saint artwork to the app. Put a picture in Design/saints named by the saint's id (nicholas.jpg, george.png)
and run this. It crops to the glass tile, makes a JPEG in the app's Media folder and writes its line in data/media.jsonl.
High-definition pictures go in Design/saints/hd with the same names and win over the others. The saint page shows the picture at 300 points,
900 pixels on a 3x iPhone, so a source of at least 900 pixels a side looks sharp; it keeps up to 1200 and warns below 900.
These are artistic depictions by Meltemi Apps, not historical icons, and the app says so. Then run tools/ingest.py."""
import hashlib, json, pathlib, re, sys
from PIL import Image
R = pathlib.Path(__file__).resolve().parent.parent
SRC, MEDIA, LIST = R / "Design/saints", R / "SynaxariCore/Sources/SynaxariCore/Resources/Media", R / "data/media.jsonl"
ids = set(re.findall(r"^@([a-z0-9-]+)\|", (R / "data/saints.txt").read_text(), re.M))
lines = [json.loads(l) for l in LIST.read_text().splitlines() if l.strip()] if LIST.exists() else []
def tile(im):
    """The rounded glass tile inside its page: from each edge, the first pixel that differs from the page next to it."""
    w, h = im.size
    def edge(points):
        bg = im.getpixel(points[0])
        return next(i for i, p in enumerate(points) if sum(abs(a - b) for a, b in zip(im.getpixel(p), bg)) > 60)
    l = edge([(x, h // 2) for x in range(w)]); r = w - edge([(x, h // 2) for x in reversed(range(w))])
    t = edge([(w // 2, y) for y in range(h)]); b = h - edge([(w // 2, y) for y in reversed(range(h))])
    return (l, t, r, b)
bad = []
pics = lambda d: {p.stem: p for p in d.glob("*") if p.suffix.lower() in (".jpg", ".jpeg", ".png", ".heic")}
for sid, f in sorted((pics(SRC) | pics(SRC / "hd")).items()):
    if sid not in ids: bad.append(f"{f.name}: no saint with the id {sid}"); continue
    im = Image.open(f).convert("RGB"); im = im.crop(tile(im)); side = max(600, min(1200, *im.size))
    if min(im.size) < 900: print(f"note: {f.name} is {min(im.size)} pixels, it will look soft on the saint page")
    im = im.resize((side, side), Image.LANCZOS)
    out = MEDIA / f"{sid}-art.jpg"; im.save(out, "JPEG", quality=88, optimize=True, progressive=False)
    lines = [m for m in lines if not (m["saint"] == sid and m["type"] == "art")] + [{"saint": sid, "type": "art", "file": out.name,
        "sha256": hashlib.sha256(out.read_bytes()).hexdigest(), "credit": "Meltemi Apps", "licence": "OWN", "source": "https://www.meltemiapps.co.uk"}]
    print("added", sid, out.stat().st_size // 1024, "KB")
LIST.write_text("".join(json.dumps(m, ensure_ascii=False) + "\n" for m in sorted(lines, key=lambda m: (m["saint"], m["type"]))))
print("\n".join(bad)); sys.exit(bool(bad))
