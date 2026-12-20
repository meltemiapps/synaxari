#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Makes the full-bleed App Store icon and the in-app logo from Design/icon-original.jpg (the Panagia with Aegean waves).
The artwork is a rounded glass tile on a white page. Apple wants an opaque square and rounds the corners itself, so this crops to the
tile and continues the glass edge into the four corners. Nothing of the icon, halos, inscriptions or waves is redrawn."""
import json, math, pathlib
from PIL import Image
R = pathlib.Path(__file__).resolve().parent.parent
LO, HI, RADIUS = 158, 872, 150        # inside the glass rim, in pixels of the original
src = Image.open(R / "Design/icon-original.jpg").convert("RGB"); px = src.load()
n = HI - LO; out = src.crop((LO, LO, HI, HI)); o = out.load()
def sample(x, y):
    x0, y0 = int(x), int(y); fx, fy = x - x0, y - y0
    c = [(px[x0, y0], (1-fx)*(1-fy)), (px[x0+1, y0], fx*(1-fy)), (px[x0, y0+1], (1-fx)*fy), (px[x0+1, y0+1], fx*fy)]
    return tuple(round(sum(p[i] * w for p, w in c)) for i in range(3))
for y in range(n):
    for x in range(n):
        cx = RADIUS if x < RADIUS else n - 1 - RADIUS if x > n - 1 - RADIUS else x
        cy = RADIUS if y < RADIUS else n - 1 - RADIUS if y > n - 1 - RADIUS else y
        d = math.hypot(x - cx, y - cy)
        if d > RADIUS - 3 and cx != x and cy != y:
            k = (RADIUS - 3) / d
            o[x, y] = sample(LO + cx + (x - cx) * k, LO + cy + (y - cy) * k)
icon = out.resize((1024, 1024), Image.LANCZOS)
info = {"author": "xcode", "version": 1}
def save(folder, contents, files):
    p = R / folder; p.mkdir(parents=True, exist_ok=True); (p / "Contents.json").write_text(json.dumps(contents | {"info": info}, indent=1) + "\n")
    for name, size in files: icon.resize((size, size), Image.LANCZOS).save(p / name, optimize=True)
for d, platform in (("App", "ios"), ("Watch", "watchos")):
    save(f"{d}/Assets.xcassets", {}, [])
    save(f"{d}/Assets.xcassets/AppIcon.appiconset", {"images": [{"filename": "AppIcon-1024.png", "idiom": "universal", "platform": platform, "size": "1024x1024"}]}, [("AppIcon-1024.png", 1024)])
S = "Shared/Resources/Shared.xcassets"; save(S, {}, [])
for name, pt in (("Logo", 160), ("LogoSmall", 56)):
    save(f"{S}/{name}.imageset", {"images": [{"filename": f"logo@{s}x.png", "idiom": "universal", "scale": f"{s}x"} for s in (2, 3)]}, [(f"logo@{s}x.png", pt * s) for s in (2, 3)])
# The accent fills buttons of the system on light sheets, so it is blue there. On the dark Apple Watch it colours titles, so it is gold.
def colour(h, idiom="universal"): return {"idiom": idiom, "color": {"color-space": "srgb", "components": {k: f"0x{h[i:i+2]}" for k, i in (("red", 0), ("green", 2), ("blue", 4))} | {"alpha": "1.000"}}}
for name, all_ in (("AccentColor", [colour("1F7396"), colour("F2CF85", "watch")]), ("LaunchBackground", [colour("0F4470")])): save(f"{S}/{name}.colorset", {"colors": all_}, [])
# A picture to check by eye: the square, then with the iPhone mask and the round Watch mask.
from PIL import ImageDraw
sheet = Image.new("RGB", (1560, 540), (128, 128, 128)); t = icon.resize((500, 500), Image.LANCZOS)
for i, shape in enumerate(("square", "rounded", "circle")):
    m = Image.new("L", (500, 500), 0); dr = ImageDraw.Draw(m)
    dr.rectangle((0, 0, 500, 500), fill=255) if shape == "square" else dr.rounded_rectangle((0, 0, 499, 499), 112, fill=255) if shape == "rounded" else dr.ellipse((0, 0, 499, 499), fill=255)
    sheet.paste(t, (20 + i * 510, 20), m)
(R / "build/shots").mkdir(parents=True, exist_ok=True); sheet.save(R / "build/shots/icon-check.png")
