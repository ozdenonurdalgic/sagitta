#!/usr/bin/env python3
"""Theme.swift'teki paletlerin WCAG karşıtlık oranlarını denetler.

Kullanım: python3 -I scripts/check_contrast.py [Sources/Yazi/Theme.swift]
Hedef: mürekkep/kâğıt ve mürekkep/kenar ≥ 7:1, soluk/kâğıt ve soluk/kenar ≥ 3:1. Altındaysa çıkış kodu 1.
"""
import re
import sys

path = sys.argv[1] if len(sys.argv) > 1 else "Sources/Yazi/Theme.swift"
src = open(path, encoding="utf-8").read()


def lum(v):
    c = [((v >> s) & 255) / 255 for s in (16, 8, 0)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def cr(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


bad = 0
for m in re.finditer(r'Palette\(name: "([^"]+)"(.*?)\)(?:,|\n)', src, re.S):
    name, body = m.group(1), m.group(2)
    v = {k: int(x, 16) for k, x in re.findall(r"(\w+): 0x([0-9A-Fa-f]{6})", body)}
    ink = min(cr(v["ink"], v["paper"]), cr(v["ink"], v["sidebar"]))
    faint = min(cr(v["faint"], v["paper"]), cr(v["faint"], v["sidebar"]))
    ok = ink >= 7 and faint >= 3
    bad += not ok
    print(f"{'  ' if ok else '!!'} {name:14} mürekkep {cr(v['ink'], v['paper']):5.2f}  soluk {cr(v['faint'], v['paper']):4.2f}"
          f"  vurgu {cr(v['accent'], v['paper']):4.2f}  (kenarda en az: {ink:5.2f} / {faint:4.2f})")
sys.exit(1 if bad else 0)
