#!/usr/bin/env python3
"""Mechvibes ses paketlerinden kısa tuş seslerini keser.

Kullanım: python3 -I slice_sounds.py <indirilen_paketler_klasörü> <çıktı_klasörü> [paket ...]
(paket verilmezse PACKS listesindeki hepsi)

Her paket klasöründe config.json ve oggdec ile açılmış full.wav bulunmalı.
Çıktı: <çıktı>/<paket>/{harf0..N,bosluk,enter,sil}_{d,u}.wav  (mono, 16 bit)
Sesler: Mechvibes (MIT), https://github.com/hainguyents13/mechvibes
"""
import array
import json
import os
import sys
import wave

PACKS = [
    "cherrymx-black-abs",
    "cherrymx-black-pbt",
    "cherrymx-blue-abs",
    "cherrymx-blue-pbt",
    "cherrymx-brown-abs",
    "cherrymx-brown-pbt",
    "cherrymx-red-abs",
    "eg-oreo",
    "eg-crystal-purple",
    "topre-purple-hybrid-pbt",
]
LETTERS = ["KeyA", "KeyS", "KeyD", "KeyF", "KeyJ", "KeyK", "KeyL", "KeyE", "KeyR", "KeyU", "KeyI", "KeyO"]
SPECIAL = {"bosluk": "Space", "enter": "Enter", "sil": "Backspace"}


def load(path):
    w = wave.open(path)
    ch, rate, n = w.getnchannels(), w.getframerate(), w.getnframes()
    raw = array.array("h", w.readframes(n))
    if ch == 2:
        raw = array.array("h", ((raw[i] + raw[i + 1]) // 2 for i in range(0, len(raw), 2)))
    return raw, rate


def clip(samples, rate, start_ms, end_ms):
    a = int(start_ms * rate / 1000)
    b = int(end_ms * rate / 1000)
    c = [float(x) for x in samples[a:b]]
    fin = max(1, int(rate * 0.0005))
    fout = max(1, int(rate * 0.004))
    for i in range(min(fin, len(c))):
        c[i] *= i / fin
    for i in range(min(fout, len(c))):
        c[-1 - i] *= i / fout
    return c


def main():
    src, out = sys.argv[1], sys.argv[2]
    for pack in sys.argv[3:] or PACKS:
        cfg = json.load(open(os.path.join(src, pack, "config.json")))
        defs = cfg["definitions"]
        samples, rate = load(os.path.join(src, pack, "full.wav"))
        clips = {}
        names = [(f"harf{i}", k) for i, k in enumerate(LETTERS) if k in defs] + list(SPECIAL.items())
        for name, key in names:
            timing = defs[key]["timing"]
            clips[name + "_d"] = clip(samples, rate, *timing[0])
            if len(timing) > 1:
                clips[name + "_u"] = clip(samples, rate, *timing[1])
        # Paketler arası ses düzeyi eşit olsun: tepe değeri -4 dB'ye getir.
        peak = max(max((abs(x) for x in c), default=0) for c in clips.values()) or 1
        gain = 32767 * 0.63 / peak
        d = os.path.join(out, pack)
        os.makedirs(d, exist_ok=True)
        for name, c in clips.items():
            w = wave.open(os.path.join(d, name + ".wav"), "wb")
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(rate)
            w.writeframes(array.array("h", (max(-32768, min(32767, int(x * gain))) for x in c)).tobytes())
            w.close()
        print(pack, len(clips), "ses")


if __name__ == "__main__":
    main()
