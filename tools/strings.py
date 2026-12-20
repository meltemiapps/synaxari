#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Builds Localizable.xcstrings from tools/strings/<language>.txt, one text per line in the order of en.txt.
   It fails when a text is missing, a placeholder, number or name differs, or the code and en.txt disagree. Run scripts/build.sh first: the keys come from the compiler.
   --static skips the comparison with the code, for machines without a build. --check does not write, and fails when the catalogue is not up to date."""
import json, pathlib, re, sys
R = pathlib.Path(__file__).resolve().parent.parent; sys.path.insert(0, str(R / "tools"))
from keys import keys
OUT = R / "Shared/Resources/Localizable.xcstrings"
LANGS = re.findall(r'"([^"]+)"', re.search(r"supported = \[(.*?)\]", (R / "SynaxariCore/Sources/SynaxariCore/Languages.swift").read_text(), re.S)[1])
read = lambda l: (R / f"tools/strings/{l}.txt").read_text().rstrip("\n").split("\n")
spec = lambda s: re.findall(r"%(?:lld|@)", s)
marks = lambda s: sorted(re.findall(r"\d+|GNU General Public License|Orthodox Saints|Apple", re.sub(r"%(lld|@)", "", s)))
plain = lambda k: not re.sub(r"%(@|lld)|[\s.,·:]", "", k)
bad, en, data = [], read("en"), {}
if "--static" not in sys.argv:
    found = {k for k in keys() if not plain(k)}
    if not found: bad.append("no keys from the compiler: run scripts/build.sh first")
    bad += [f"in the code but not translated: {k!r}" for k in sorted(found - set(en))] + [f"translated but not in the code: {k!r}" for k in en if k not in found]
for l in LANGS:
    if not (R / f"tools/strings/{l}.txt").exists(): bad.append(f"{l}: no file"); continue
    t = read(l); data[l] = t
    if len(t) != len(en): bad.append(f"{l}: {len(t)} texts, expected {len(en)}")
    for k, v in zip(en, t):
        if not v.strip() or v != v.strip() or spec(v) != spec(k) or marks(v) != marks(k): bad.append(f"{l}: {k!r} -> {v!r}")
        if l != "en" and v == k and len(k) > 12: bad.append(f"{l}: not translated: {k!r}")
if not bad:
    strings = {k: {"extractionState": "manual", "localizations": {l: {"stringUnit": {"state": "translated", "value": data[l][i]}} for l in LANGS}} for i, k in enumerate(en)}
    strings |= {k: {"shouldTranslate": False} for k in ("%@ · %@", "%@: %@")}
    s = json.dumps({"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}, ensure_ascii=False, indent=2) + "\n"
    if "--check" in sys.argv: bad += [] if OUT.exists() and OUT.read_text() == s else ["Localizable.xcstrings is not up to date: run tools/strings.py"]
    else: OUT.write_text(s)
print(f"{len(en)} texts in {len(data)} of {len(LANGS)} languages, {len(bad)} problems"); print("\n".join(bad[:60])); sys.exit(bool(bad))
