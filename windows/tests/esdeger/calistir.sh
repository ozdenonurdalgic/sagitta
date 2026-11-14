#!/bin/sh
# Mac ile Windows düzeltme mantığını karşılaştırır (yalnızca mac'te çalışır: swiftc gerekir).
set -e
cd "$(dirname "$0")"
S=../../../Sources/Yazi
python3 vakalar.py >/dev/null
mkdir -p .derleme
swiftc -O -o .derleme/harness main.swift $S/Diff.swift $S/Notes.swift $S/QuickNotes.swift $S/ReadingLogic.swift $S/Takvim.swift 2>&1 | grep -v warning || true
./.derleme/harness < vakalar.json | python3 -c 'import json,sys;print(json.dumps(json.load(sys.stdin),sort_keys=True,ensure_ascii=False))' > .derleme/swift.json
npx tsx harness.ts < vakalar.json | python3 -c 'import json,sys;print(json.dumps(json.load(sys.stdin),sort_keys=True,ensure_ascii=False))' > .derleme/ts.json
python3 - <<'PY'
import json
s=json.load(open('.derleme/swift.json')); t=json.load(open('.derleme/ts.json'))
fark=0
for i,(a,b) in enumerate(zip(s,t)):
  for k in sorted(set(a)|set(b)):
    if a.get(k)!=b.get(k):
      fark+=1
      if fark<=12: print(f"vaka {i} {k}:\n  swift={json.dumps(a.get(k),ensure_ascii=False)[:300]}\n  ts   ={json.dumps(b.get(k),ensure_ascii=False)[:300]}")
print(f"{len(s)} vaka, {fark} fark")
PY
