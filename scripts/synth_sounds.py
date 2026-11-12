#!/usr/bin/env python3
"""Yazı'nın kendi tuş seslerini yerelde sentezler (kayıt yok, lisans sorunu yok).

Kullanım: python3 -I synth_sounds.py <çıktı_klasörü>   (ör. Resources/Sounds)

Paketler (Mechvibes paketleriyle aynı dosya düzeni):
  daktilo-sentez  — eski bir el daktilosu: çekiç kâğıda vurur, gövde tok yankılanır
  yumusak-kece    — keçe üstünde tuş: alçak, boğuk, kısa
  damla           — tahtaya düşen küçük bir damla: neredeyse sessiz
Çıktı: <çıktı>/<paket>/{harf0..11,bosluk,enter,sil}_{d,u}.wav  (mono, 16 bit, 44.1 kHz)
Saf Python; tohumlu rastgelelik, her çalıştırmada aynı dosyalar çıkar.
"""
import array
import math
import os
import random
import sys
import wave

RATE = 44100


class Biquad:
    """RBJ tarif defterinden iki kutuplu süzgeç."""

    def __init__(self, kind, f, q):
        w = 2 * math.pi * f / RATE
        a = math.sin(w) / (2 * q)
        c = math.cos(w)
        if kind == "bp":
            b = (a, 0.0, -a)
        else:  # alçak geçiren
            b = ((1 - c) / 2, 1 - c, (1 - c) / 2)
        a0 = 1 + a
        self.b = [x / a0 for x in b]
        self.a = [-2 * c / a0, (1 - a) / a0]
        self.x1 = self.x2 = self.y1 = self.y2 = 0.0

    def __call__(self, x):
        y = self.b[0] * x + self.b[1] * self.x1 + self.b[2] * self.x2 - self.a[0] * self.y1 - self.a[1] * self.y2
        self.x2, self.x1, self.y2, self.y1 = self.x1, x, self.y1, y
        return y


def buf(ms):
    return [0.0] * int(RATE * ms / 1000)


def noise(out, rng, at_ms, tau_ms, amp, kind, f, q):
    """Üstel sönen gürültü patlaması, süzgeçten geçmiş."""
    flt = Biquad(kind, f, q)
    start = int(RATE * at_ms / 1000)
    tau = RATE * tau_ms / 1000
    for i in range(start, len(out)):
        t = i - start
        env = math.exp(-t / tau)
        if env < 1e-4 and t > tau:
            break
        out[i] += amp * env * flt(rng.uniform(-1, 1)) * (4 if kind == "bp" else 1)


def thump(out, at_ms, f0, f1, tau_ms, amp):
    """Perdesi düşen sinüs: tok gövde sesi."""
    start = int(RATE * at_ms / 1000)
    tau = RATE * tau_ms / 1000
    ph = 0.0
    for i in range(start, len(out)):
        t = i - start
        env = math.exp(-t / tau)
        if env < 1e-4:
            break
        f = f1 + (f0 - f1) * math.exp(-t / (tau * 0.6))
        ph += 2 * math.pi * f / RATE
        att = min(1.0, t / (RATE * 0.0007))
        out[i] += amp * env * att * math.sin(ph)


def ping(out, at_ms, freqs, tau_ms, amp):
    """Hafif metal tınısı (daktilo kolu)."""
    start = int(RATE * at_ms / 1000)
    tau = RATE * tau_ms / 1000
    for i in range(start, len(out)):
        t = i - start
        env = math.exp(-t / tau)
        if env < 1e-4:
            break
        out[i] += amp * env * sum(math.sin(2 * math.pi * f * t / RATE) / (k + 1) for k, f in enumerate(freqs))


def soften(out):
    """Başta/sonda tık olmasın diye kısa yumuşatma; sondaki sessizliği kırp."""
    end = len(out)
    while end > 64 and abs(out[end - 1]) < 1e-4:
        end -= 1
    out = out[:end]
    fin, fout = int(RATE * 0.0005), int(RATE * 0.006)
    for i in range(min(fin, len(out))):
        out[i] *= i / fin
    for i in range(min(fout, len(out))):
        out[-1 - i] *= i / fout
    return out


# MARK: - Paketler

def daktilo(rng, name, down):
    v = lambda x, d=0.08: x * rng.uniform(1 - d, 1 + d)
    if name.startswith("harf"):
        if down:
            o = buf(140)
            noise(o, rng, 0, 1.5, 0.18, "bp", v(3800), 1.5)          # tuşun dibe inişi
            at = v(11, 0.15)                                           # çekiç kâğıda varır
            noise(o, rng, at, v(3.5), 0.55, "bp", v(2300), 1.1)
            noise(o, rng, at, v(16), 0.35, "bp", v(650), 3.5)
            thump(o, at, v(150), 80, v(22), 0.45)
            ping(o, at + 1, [v(3150, 0.04), v(4870, 0.04)], v(28), 0.05)
            noise(o, rng, at + v(9, 0.2), 2.0, 0.12, "bp", v(2800), 2)  # geri sekme
            return o
        o = buf(60)
        noise(o, rng, 0, 2.0, 0.22, "bp", v(3000), 2.0)
        noise(o, rng, 0, 7.0, 0.12, "bp", v(850), 3.0)
        return o
    if name == "bosluk":
        if down:
            o = buf(200)
            noise(o, rng, 0, 3, 0.30, "bp", 1800, 1.2)
            thump(o, 0, 120, 60, 34, 0.65)
            noise(o, rng, 0, 30, 0.25, "bp", 420, 3.0)
            noise(o, rng, 24, 2.5, 0.10, "bp", 2600, 2)               # şaryonun bir diş kayışı
            return o
        o = buf(80)
        noise(o, rng, 0, 3, 0.18, "bp", 2200, 1.5)
        thump(o, 0, 160, 90, 10, 0.15)
        return o
    if name == "enter":
        if down:
            o = buf(340)
            for k in range(6):                                         # dönüş kolunun cırcırı
                noise(o, rng, 8 + k * 26 + rng.uniform(-3, 3), 2.2, 0.20 - k * 0.015, "bp", 3200 + k * 60, 2.0)
            thump(o, 175, 110, 55, 40, 0.55)
            noise(o, rng, 175, 30, 0.25, "bp", 380, 3)
            return o
        o = buf(90)
        noise(o, rng, 0, 3, 0.20, "bp", 2400, 1.5)
        thump(o, 0, 140, 80, 16, 0.25)
        return o
    # sil
    if down:
        o = buf(110)
        noise(o, rng, 0, 2.0, 0.35, "bp", 2900, 1.4)
        noise(o, rng, 0, 12, 0.22, "bp", 700, 3.0)
        noise(o, rng, 30, 1.8, 0.15, "bp", 3300, 2.0)
        return o
    o = buf(50)
    noise(o, rng, 0, 2.0, 0.18, "bp", 3100, 2.0)
    return o


def yumusak(rng, name, down):
    v = lambda x, d=0.08: x * rng.uniform(1 - d, 1 + d)
    big = name in ("bosluk", "enter")
    if down:
        o = buf(110 if big else 80)
        noise(o, rng, 0, v(9 if big else 6), 0.9, "lp", v(900 if big else 1300), 0.7)
        thump(o, 0, v(170 if big else 230), v(95 if big else 140), v(22 if big else 14), 0.55)
        return o
    o = buf(60)
    noise(o, rng, 0, v(4), 0.35, "lp", v(1100), 0.7)
    thump(o, 0, v(260), 170, 7, 0.12)
    return o


def damla(rng, name, down):
    v = lambda x, d=0.06: x * rng.uniform(1 - d, 1 + d)
    big = name in ("bosluk", "enter")
    if down:
        o = buf(90)
        thump(o, 0, v(1150 if not big else 760), v(620 if not big else 430), v(11 if not big else 15), 0.5)
        noise(o, rng, 0, 1.5, 0.15, "lp", 2500, 0.7)
        return o
    o = buf(40)
    thump(o, 0, v(1500), 900, 4, 0.08)
    return o


# İkinci değer: harflerin ortalama RMS hedefi (16 bit). Mechvibes EG Oreo harfleri ≈ 650;
# sinüs ağırlıklı sesler kulağa daha yüksek geldiği için yumuşaklar daha alçakta.
PACKS = {"daktilo-sentez": (daktilo, 800), "yumusak-kece": (yumusak, 520), "damla": (damla, 380)}
NAMES = [f"harf{i}" for i in range(12)] + ["bosluk", "enter", "sil"]


def main():
    out = sys.argv[1]
    for pack, (fn, level) in PACKS.items():
        rng = random.Random(pack)
        clips = {}
        for n in NAMES:
            for down in (True, False):
                clips[f"{n}_{'d' if down else 'u'}"] = soften(fn(rng, n, down))
        # Ses düzeyi: harf basışlarının ortalama RMS'i hedefe; tepe -2 dB'yi geçmesin.
        rms = [math.sqrt(sum(x * x for x in c) / len(c)) for k, c in clips.items() if k.startswith("harf") and k.endswith("_d")]
        peak = max(max(abs(x) for x in c) for c in clips.values()) or 1
        gain = min(level / (sum(rms) / len(rms)), 32767 * 0.8 / peak)
        d = os.path.join(out, pack)
        os.makedirs(d, exist_ok=True)
        for n, c in clips.items():
            w = wave.open(os.path.join(d, n + ".wav"), "wb")
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(array.array("h", (max(-32768, min(32767, int(x * gain))) for x in c)).tobytes())
            w.close()
        print(pack, len(clips), "ses")


if __name__ == "__main__":
    main()
