#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Puts screenshots side by side: sheet.py out.png height picture picture ..."""
import sys
from PIL import Image
out, h, *files = sys.argv[1:]; h = int(h)
ims = [(i := Image.open(f).convert("RGB")).resize((i.width * h // i.height, h), Image.LANCZOS) for f in files]
s = Image.new("RGB", (sum(i.width for i in ims) + 16 * (len(ims) + 1), h + 32), (20, 32, 52)); x = 16
for i in ims: s.paste(i, (x, 16)); x += i.width + 16
s.save(out)
