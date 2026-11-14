#!/bin/sh
# Müzik mantığı: mac (Swift) ile Windows (TS) aynı çıktıyı vermeli (yalnızca mac'te: swiftc gerekir).
set -e
cd "$(dirname "$0")"
S=../../../../Sources/Yazi
mkdir -p .derleme
npx tsx vakalar.ts > .derleme/girdi.json
swiftc -O -o .derleme/muzik main.swift $S/MuzikDesen.swift $S/MuzikDuygu.swift $S/MuzikTidal.swift $S/MuzikUretici.swift 2>&1 | grep -v warning || true
./.derleme/muzik < .derleme/girdi.json > .derleme/swift.json
npx tsx harness.ts < .derleme/girdi.json > .derleme/ts.json
python3 - <<'PY'
import json
s=json.load(open('.derleme/swift.json')); t=json.load(open('.derleme/ts.json'))
fark=0
def kars(a,b,yol):
  global fark
  if isinstance(a,float) or isinstance(b,float):
    if isinstance(a,(int,float)) and isinstance(b,(int,float)) and abs(a-b)<1e-12: return
  if type(a)!=type(b) and not (isinstance(a,(int,float)) and isinstance(b,(int,float))):
    fark+=1; fark<=15 and print(yol, "\n  swift=",json.dumps(a,ensure_ascii=False)[:300],"\n  ts   =",json.dumps(b,ensure_ascii=False)[:300]); return
  if isinstance(a,dict):
    for k in sorted(set(a)|set(b)): kars(a.get(k),b.get(k),yol+"."+k)
  elif isinstance(a,list):
    if len(a)!=len(b):
      fark+=1; fark<=15 and print(yol,"uzunluk",len(a),len(b),"\n  swift=",json.dumps(a,ensure_ascii=False)[:300],"\n  ts   =",json.dumps(b,ensure_ascii=False)[:300]); return
    for i,(x,y) in enumerate(zip(a,b)): kars(x,y,f"{yol}[{i}]")
  elif a!=b:
    fark+=1; fark<=15 and print(yol,"\n  swift=",json.dumps(a,ensure_ascii=False)[:300],"\n  ts   =",json.dumps(b,ensure_ascii=False)[:300])
kars(s,t,"")
print(f"müzik: {fark} fark")
PY
