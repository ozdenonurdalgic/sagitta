// KeySound.swift + Zil.swift karşılığı (Web Audio): tuş sesi paketleri (Mechvibes, MIT; Sagitta'nın kendi
// sentezleri) ve İleri modda satır sonu zili ile şaryo sesi (burada sentezlenir, indirme yok).
import { Ayar } from "./ayarlar.ts";
import { L } from "./dil.ts";

export type Kategori = "Mekanik" | "Daktilo" | "Yumuşak";
export const kategoriAdi = (k: Kategori) => L(k);

export interface Paket {
  id: string;
  title: string;
  category: Kategori;
}

// Kimlikler ayarlarda saklanır ve kaynak/Sounds/ altındaki klasör adlarıdır.
export const paketler = (): Paket[] => [
  { id: "eg-oreo", title: L("EG Oreo — tok, derin (thock)"), category: "Mekanik" },
  { id: "topre-purple-hybrid-pbt", title: L("Topre — kremsi, yumuşak"), category: "Mekanik" },
  { id: "cherrymx-brown-pbt", title: L("Cherry MX Brown — hafif tıkırtı"), category: "Mekanik" },
  { id: "cherrymx-brown-abs", title: L("Cherry MX Brown (ABS) — daha parlak tıkırtı"), category: "Mekanik" },
  { id: "cherrymx-black-abs", title: L("Cherry MX Black — ağır, lineer"), category: "Mekanik" },
  { id: "cherrymx-black-pbt", title: L("Cherry MX Black (PBT) — ağır, daha tok"), category: "Mekanik" },
  { id: "cherrymx-red-abs", title: L("Cherry MX Red — hafif, lineer"), category: "Mekanik" },
  { id: "eg-crystal-purple", title: L("EG Crystal Purple — parlak"), category: "Mekanik" },
  { id: "cherrymx-blue-pbt", title: L("Cherry MX Blue — tıklamalı, belirgin"), category: "Mekanik" },
  { id: "cherrymx-blue-abs", title: L("Cherry MX Blue (ABS) — tıklamalı, keskin"), category: "Mekanik" },
  { id: "daktilo-sentez", title: L("Eski daktilo — çekiç kâğıda"), category: "Daktilo" },
  { id: "yumusak-kece", title: L("Keçe — alçak, boğuk"), category: "Yumuşak" },
  { id: "damla", title: L("Damla — neredeyse sessiz"), category: "Yumuşak" },
];

export const KAPALI = "kapali";
/** Düzey adları ayarlarda Türkçe saklanır (mac ile ortak); gösterirken `duzeyAdi`. */
export const duzeyler: [string, number][] = [
  ["Fısıltı", 0.18],
  ["Kısık", 0.35],
  ["Orta", 0.6],
  ["Yüksek", 0.9],
];
export const duzeyAdi = (ad: string) => L(ad);

let baglam: AudioContext | null = null;
function ses(): AudioContext {
  baglam ??= new AudioContext({ latencyHint: "interactive" });
  if (baglam.state === "suspended") void baglam.resume();
  return baglam;
}

const HARFLER = ["bosluk", "enter", "sil", ...Array.from({ length: 20 }, (_, i) => `harf${i}`)];

class TusSesiSinifi {
  private buffers = new Map<string, AudioBuffer>();
  private letters: number[] = [];
  private lastLetter = -1;
  private held = new Map<string, number>();
  private yuklenen = "";
  private kazanc: GainNode | null = null;

  get packID(): string {
    return Ayar.str("tusSesi") ?? "eg-oreo";
  }
  set packID(v: string) {
    Ayar.set("tusSesi", v);
    void this.load();
  }
  /** Her tuşta aynı tek ses (varsayılan açık: sakin bir dokunuş hissi). */
  get uniform(): boolean {
    return Ayar.bool("tusSesiTek", true);
  }
  set uniform(v: boolean) {
    Ayar.set("tusSesiTek", v);
  }
  get volumeName(): string {
    return Ayar.str("tusSesiDuzey") ?? "Kısık";
  }
  set volumeName(v: string) {
    Ayar.set("tusSesiDuzey", v);
    this.applyVolume();
  }
  /** Düzey; kapalıysa null (zil de buna uyar). */
  get volume(): number | null {
    if (this.packID === KAPALI) return null;
    return duzeyler.find(([a]) => a === this.volumeName)?.[1] ?? 0.35;
  }

  private applyVolume() {
    if (this.kazanc) this.kazanc.gain.value = this.volume ?? 0;
  }

  /** Paketin seslerini yükler (ilk tuşta; ses motoru kullanıcı etkileşimi ister). */
  async load() {
    const id = this.packID;
    if (id === this.yuklenen) return;
    this.yuklenen = id;
    this.buffers = new Map();
    this.letters = [];
    if (id === KAPALI) return;
    const c = ses();
    const yeni = new Map<string, AudioBuffer>();
    await Promise.all(
      HARFLER.flatMap((h) =>
        ["_d", "_u"].map(async (u) => {
          try {
            const r = await fetch(`/kaynak/Sounds/${id}/${h}${u}.wav`);
            if (!r.ok) return;
            yeni.set(h + u, await c.decodeAudioData(await r.arrayBuffer()));
          } catch {
            /* eksik ses: atla */
          }
        }),
      ),
    );
    if (this.yuklenen !== id) return; // bu arada başka paket seçildi
    this.buffers = yeni;
    this.letters = Array.from({ length: 20 }, (_, i) => i).filter((i) => yeni.has(`harf${i}_d`));
  }

  private name(code: string, down: boolean): string | null {
    if (code === "Space") return "bosluk";
    if (code === "Enter" || code === "NumpadEnter") return "enter";
    if (code === "Backspace" || code === "Delete") return "sil";
    if (!this.letters.length) return null;
    if (down) {
      let i = this.letters[Math.floor(Math.random() * this.letters.length)];
      if (this.letters.length > 1) while (i === this.lastLetter) i = this.letters[Math.floor(Math.random() * this.letters.length)];
      this.lastLetter = i;
      this.held.set(code, i);
      return `harf${i}`;
    }
    const i = this.held.get(code);
    this.held.delete(code);
    return i === undefined ? null : `harf${i}`;
  }

  private ilkBasis(): AudioBuffer | undefined {
    return this.buffers.get("harf0_d") ?? [...this.buffers.entries()].find(([k]) => k.endsWith("_d"))?.[1];
  }

  /** Klavye olayında çağrılır. */
  handle(code: string, down: boolean, repeat: boolean) {
    if (this.packID === KAPALI) return;
    if (this.yuklenen !== this.packID) void this.load();
    if (!this.buffers.size || (down && repeat)) return;
    if (this.uniform) {
      const b = down ? this.ilkBasis() : undefined;
      if (b) this.play(b, 1);
      return;
    }
    const base = this.name(code, down);
    const b = base ? this.buffers.get(base + (down ? "_d" : "_u")) : undefined;
    if (b) this.play(b, down ? 1 : 0.7);
  }

  private play(b: AudioBuffer, gain: number) {
    const c = ses();
    if (!this.kazanc) {
      this.kazanc = c.createGain();
      this.kazanc.connect(c.destination);
      this.applyVolume();
    }
    const src = c.createBufferSource();
    src.buffer = b;
    const g = c.createGain();
    g.gain.value = gain;
    src.connect(g).connect(this.kazanc);
    src.start();
  }

  /** Paket seçilince kısa bir örnek: birkaç harf, boşluk, birkaç harf. */
  async preview() {
    await this.load();
    const seq: [string, number][] = [["KeyA", 0], ["KeyS", 0.13], ["KeyD", 0.24], ["Space", 0.4], ["KeyF", 0.58], ["KeyG", 0.69], ["KeyH", 0.82], ["Enter", 1.05]];
    for (const [code, t] of seq) {
      setTimeout(() => {
        this.handle(code, true, false);
        setTimeout(() => this.handle(code, false, false), 70);
      }, t * 1000);
    }
  }
}

export const TusSesi = new TusSesiSinifi();

// MARK: - Zil ve şaryo (sentez; tuş sesinin düzeyine uyar, tuş sesi kapalıysa susar)

class ZilSinifi {
  private bellBuf: AudioBuffer | null = null;
  private carriageBuf: AudioBuffer | null = null;

  bell() {
    this.bellBuf ??= this.makeBell();
    this.play(this.bellBuf, 0.8);
  }
  carriage() {
    this.carriageBuf ??= this.makeCarriage();
    this.play(this.carriageBuf, 0.9);
  }

  private play(b: AudioBuffer, gain: number) {
    const v = TusSesi.volume;
    if (v === null) return;
    const c = ses();
    const src = c.createBufferSource();
    src.buffer = b;
    const g = c.createGain();
    g.gain.value = gain * v;
    src.connect(g).connect(c.destination);
    src.start();
  }

  private buffer(seconds: number, fill: (out: Float32Array, n: number, sr: number) => void): AudioBuffer {
    const c = ses();
    const sr = 44100;
    const n = Math.floor(seconds * sr);
    const b = c.createBuffer(1, n, sr);
    fill(b.getChannelData(0), n, sr);
    return b;
  }

  /** Yumuşak zil: birkaç sönümlenen sinüs kısmisi, yumuşak başlangıç. */
  private makeBell() {
    return this.buffer(1.8, (out, n, sr) => {
      const f0 = 1318.5; // Mi6
      const partials: [number, number, number][] = [[1.0, 1.0, 0.85], [2.0, 0.22, 0.45], [2.76, 0.16, 0.3], [5.4, 0.05, 0.12], [1.003, 0.35, 0.95]];
      for (let i = 0; i < n; i++) {
        const t = i / sr;
        const attack = t < 0.006 ? 0.5 - 0.5 * Math.cos((Math.PI * t) / 0.006) : 1;
        let s = 0;
        for (const [ratio, amp, tau] of partials) s += amp * Math.exp(-t / tau) * Math.sin(2 * Math.PI * f0 * ratio * t);
        out[i] = s * attack * 0.16;
      }
    });
  }

  /** Şaryo "zzzip": süzülmüş gürültü, yükselen bant, cırcır dokusu; sonda hafif bir tok vuruş. */
  private makeCarriage() {
    return this.buffer(0.55, (out, n, sr) => {
      let seed = 0x9e3779b9 >>> 0;
      const noise = () => {
        seed ^= seed << 13;
        seed >>>= 0;
        seed ^= seed >>> 17;
        seed ^= seed << 5;
        seed >>>= 0;
        return (seed / 0xffffffff) * 2 - 1;
      };
      let low = 0,
        band = 0;
      const sweep = 0.36;
      for (let i = 0; i < n; i++) {
        const t = i / sr;
        let s = 0;
        if (t < sweep) {
          const p = t / sweep;
          const fc = 520 + 1900 * p * p;
          const f = 2 * Math.sin((Math.PI * fc) / sr);
          const q = 0.35;
          low += f * band;
          const high = noise() - low - q * band;
          band += f * high;
          const env = Math.min(1, t / 0.03) * (1 - p * 0.55);
          const ratchet = 0.62 + 0.38 * Math.abs(Math.sin(Math.PI * t * 58));
          s += band * env * ratchet * 0.55;
        }
        const tt = t - sweep;
        if (tt >= 0) {
          s += 0.5 * Math.exp(-tt / 0.045) * Math.sin(2 * Math.PI * 150 * tt) * Math.min(1, tt / 0.003);
          s += 0.12 * Math.exp(-tt / 0.02) * noise();
        }
        out[i] = s * 0.3;
      }
    });
  }
}

export const Zil = new ZilSinifi();
