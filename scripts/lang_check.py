#!/usr/bin/env python3
"""Çeviri denetimi: Sources içindeki L("…") metinlerini bulur, verilen JSON'larda eksik olanları yazar.
Kullanım: python3 scripts/lang_check.py [dosya.swift ...] --json Resources/Lang/az.json [--json ...]
Dosya verilmezse Sources/Yazi/*.swift taranır. Ayrıca L("…\\(…)…") gibi hatalı kullanımı bildirir."""
import re, sys, json, glob
args = sys.argv[1:]
jsons = [args[i+1] for i, a in enumerate(args) if a == "--json"]
files = [a for i, a in enumerate(args) if a != "--json" and (i == 0 or args[i-1] != "--json")] or sorted(glob.glob("Sources/Yazi/*.swift"))
lit = re.compile(r'\bL\(\s*"((?:[^"\\]|\\.)*)"')
keys, bad = {}, []
for f in files:
    for n, line in enumerate(open(f, encoding="utf-8"), 1):
        if line.lstrip().startswith("//"): continue
        for m in lit.finditer(line):
            raw = m.group(1)
            if "\\(" in raw: bad.append(f"{f}:{n}: L() içinde \\( ) var, %@ kullan")
            keys[bytes(raw, "utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8")] = f"{f}:{n}"
print(f"{len(keys)} L() metni")
for b in bad: print("HATA", b)
for j in jsons:
    t = {}
    for p in glob.glob(j): t.update(json.load(open(p, encoding="utf-8")))
    miss = [k for k in keys if k not in t]
    print(f"{j}: {len(miss)} eksik")
    for k in miss[:40]: print("  -", keys[k], repr(k[:70]))
    for k, v in t.items():
        if k.count("%@") != v.count("%@") or k.count("%d") != v.count("%d"):
            print("  ! biçim uyuşmuyor:", repr(k[:50]))
