#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Parses the day pages of the Orthodox Synaxaristis (saint.gr), kept in build/sources/saintgr/MM-DD.html,
into (name, saint page) pairs: the saints the Church of Greece commemorates on that day."""
import html, pathlib, re
C = pathlib.Path(__file__).resolve().parent.parent / "build/sources/saintgr"
def day(m, d):
    f = C / f"{m:02d}-{d:02d}.html"
    if not f.exists(): return None
    s = f.read_text(errors="replace"); i = s.find("εορτάζουν"); j = s.find("Προηγούμενη ημέρα", i)
    part = s[i:j] if i > 0 else s
    return [(re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", t))).strip(), "https://www.saint.gr" + u) for u, t in re.findall(r'href="(/\d+/saint\.aspx)"[^>]*>(.*?)</a>', part, re.S) if t.strip()]
