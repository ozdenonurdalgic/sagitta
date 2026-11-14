// Zemin.swift, Otostereogram.swift, MolaKarti.swift karşılığı: yazının arkasında çok yavaş akan
// pastel zemin, Derinlik zemininin bakış anı ve Mola: Derinlik Kartı. Çizim zemin-cizim.ts'te.
import { Ayar } from "./ayarlar.ts";
import { L } from "./dil.ts";
import { acik } from "./ozellikler.ts";
import { Tema } from "./tema.ts";
import { el } from "./ui/parcalar.ts";
import { dugme, pencereAcik, PastelPencere } from "./ui/pencere.ts";
import { RGB, type Zemin, ZeminCizici, zeminMi, ZeminRenk } from "./zemin-cizim.ts";

export const KAPALI_ZEMIN = "kapali";
const sinirla = (v: number, a: number, b: number) => Math.min(b, Math.max(a, v));

/** Ayarlar (mac ile aynı anahtarlar: zemin, zeminYogunluk, zeminHiz). */
export const ZeminAyar = {
  /** Seçili zemin; null: kapalı. Varsayılan Bulut. */
  get secili(): Zemin | null {
    const v = Ayar.str("zemin") ?? "bulut";
    return zeminMi(v) ? v : null;
  },
  set secili(z: Zemin | null) {
    Ayar.set("zemin", z ?? KAPALI_ZEMIN);
  },
  get seciliID(): string {
    return this.secili ?? KAPALI_ZEMIN;
  },
  get yogunluk(): number {
    const v = Ayar.num("zeminYogunluk") ?? 0;
    return v > 0 ? sinirla(v, 0.3, 1.6) : 1;
  },
  set yogunluk(v: number) {
    Ayar.set("zeminYogunluk", sinirla(v, 0.3, 1.6));
  },
  get hiz(): number {
    const v = Ayar.num("zeminHiz") ?? 0;
    return v > 0 ? sinirla(v, 0.3, 2.5) : 1;
  },
  set hiz(v: number) {
    Ayar.set("zeminHiz", sinirla(v, 0.3, 2.5));
  },
};

/** O anki temadan (vakit ışığı dahil kâğıt rengiyle) renkler. */
export function zeminRengi(): ZeminRenk {
  const p = Tema.palet;
  const kagit = getComputedStyle(document.documentElement).getPropertyValue("--kagit").trim();
  const paper = /^#[0-9a-f]{3,6}$/i.test(kagit) ? RGB.hex(kagit) : RGB.hex(p.paper);
  return new ZeminRenk(paper, RGB.hex(p.ink), RGB.hex(p.accent), RGB.hex(p.fresh), RGB.hex(p.card), p.dark);
}

export interface ZeminBaglanti {
  /** Okur Gözü açık mı (zemin yarı yarıya solar). */
  okur(): boolean;
  /** Derin okuma açık mı (bakış anı o sırada durur). */
  derin(): boolean;
  /** Bakış anında soluklaşan yazı (CodeMirror). */
  yazi: HTMLElement;
}

interface Katman {
  kap: HTMLElement;
  cizici: ZeminCizici;
}

/** Metnin arkasındaki canlı zemin. Etkinken editör arka plan çizmez; kâğıdı ve etkiyi bu boyar. */
export class ZeminGorunumu {
  readonly kok = el("div", "zemin");
  /** Okur Gözü'nde soluklaşan kap. */
  private fx = el("div", "zemin-fx");
  private ipucu = el("div", "zemin-ipucu", L("iki nokta üç olana dek şaşı bak · bir tuşa bas, yazıya dön"));
  private katman: Katman | null = null;
  private clock = 20;
  private last = 0;
  private readerMix = 0;
  private token = 0;
  private k = ZeminAyar.yogunluk;
  private hiz = ZeminAyar.hiz;
  private azalt = window.matchMedia("(prefers-reduced-motion: reduce)");
  private odak = 0;
  private sonEtkinlik = performance.now();
  private kare = 0;
  static readonly bakisBekleme = 30;

  constructor(private b: ZeminBaglanti) {
    this.kok.append(this.fx, this.ipucu);
    Ayar.dinle((a) => {
      if (a === "zemin" || a === "zeminYogunluk" || a === "zeminHiz") this.settingsChanged();
    });
    new ResizeObserver(() => {
      if (!this.kare && this.katman) this.drawFrame(0);
    }).observe(this.kok);
    // Pencere görünmüyorsa ya da arka plandaysa dur.
    document.addEventListener("visibilitychange", () => this.updateRunning());
    window.addEventListener("focus", () => this.updateRunning());
    window.addEventListener("blur", () => this.updateRunning());
    // Her dokunuş bakış anını bitirir (olay yutulmaz).
    for (const t of ["keydown", "mousedown", "wheel"]) window.addEventListener(t, () => (this.sonEtkinlik = performance.now()), { capture: true, passive: true });
    this.apply(false);
  }

  /** Temanın renkleri değişince (tema, vakit ışığı) duraklamışken de yeniden çiz. */
  temaDegisti() {
    if (this.katman && !this.kare) this.drawFrame(0);
  }

  /** Her tuş vuruşunda. */
  nudge() {
    this.katman?.cizici.nudge();
  }

  private settingsChanged() {
    this.k = ZeminAyar.yogunluk;
    this.hiz = ZeminAyar.hiz;
    this.apply(true);
    if (!this.kare) this.drawFrame(0);
  }

  /** Seçili zemine geçer: eskisi ~1 saniyede söner, yenisi belirir. "Kapalı"da her şey eski hâline döner. */
  private apply(animated: boolean) {
    const want = ZeminAyar.secili;
    if (want === (this.katman?.cizici.tur ?? null)) return;
    if (this.odak > 0) {
      this.odak = 0;
      this.b.yazi.style.opacity = "";
      this.ipucu.style.opacity = "0";
    }
    const my = ++this.token;
    const old = this.katman;
    this.katman = null;
    const dur = animated ? 1000 : 0;
    const sondur = (k: HTMLElement) => {
      k.style.transition = `opacity ${dur}ms ease-in-out`;
      k.style.opacity = "0";
      setTimeout(() => k.remove(), dur + 50);
    };
    if (want) {
      document.documentElement.classList.add("zemin-acik");
      const cizici = new ZeminCizici(want);
      const kap = el("div", "zemin-kap");
      cizici.low.className = "zemin-low";
      cizici.high.className = "zemin-high";
      kap.append(cizici.low, cizici.high);
      kap.style.opacity = "0";
      this.fx.append(kap);
      this.katman = { kap, cizici };
      this.drawFrame(0);
      if (dur) {
        void kap.offsetWidth;
        kap.style.transition = `opacity ${dur}ms ease-in-out`;
      }
      kap.style.opacity = "1";
      if (old) sondur(old.kap);
    } else {
      if (old) sondur(old.kap);
      setTimeout(() => {
        if (this.token === my) document.documentElement.classList.remove("zemin-acik");
      }, dur + 50);
    }
    this.updateRunning();
  }

  private updateRunning() {
    const run = !document.hidden && document.hasFocus() && !!this.katman;
    if (run && !this.kare) {
      this.last = performance.now();
      this.kare = requestAnimationFrame((t) => this.tick(t));
    } else if (!run && this.kare) {
      cancelAnimationFrame(this.kare);
      this.kare = 0;
    }
  }

  private tick(now: number) {
    this.kare = requestAnimationFrame((t) => this.tick(t));
    const real = Math.min(0.1, (now - this.last) / 1000);
    if (real < 0.025) return; // en çok ~30 kare/sn
    this.last = now;
    this.drawFrame(real);
  }

  /** Derinlik: 30 sn dokunulmazsa yazı yavaşça (~3 sn) çekilir; ilk dokunuşta hızla geri gelir. */
  private bakisAni(z: ZeminCizici, real: number) {
    const aktif =
      z.tur === "derinlik" && !this.b.okur() && !this.b.derin() && !acik("derinOkuma") && !pencereAcik() && document.hasFocus() && performance.now() - this.sonEtkinlik > ZeminGorunumu.bakisBekleme * 1000;
    const hedef = aktif ? 1 : 0;
    const once = this.odak;
    const hiz = hedef > this.odak ? 0.35 : 2.5;
    this.odak += (hedef - this.odak) * (real > 0 ? Math.min(1, real * hiz) : 0);
    if (Math.abs(hedef - this.odak) < 0.003) this.odak = hedef;
    z.odak = this.odak;
    if (this.odak === once) return;
    this.b.yazi.style.opacity = this.odak > 0 ? String(1 - 0.94 * this.odak) : "";
    this.ipucu.style.opacity = String(Math.max(0, this.odak - 0.5) * 2 * 0.9);
  }

  private drawFrame(real: number) {
    const lay = this.katman;
    const w = this.kok.clientWidth,
      h = this.kok.clientHeight;
    if (!lay || w <= 1 || h <= 1) return;
    const z = lay.cizici;
    const speed = this.hiz * (this.azalt.matches ? 0.125 : 1);
    const dt = real * speed;
    this.clock += dt;
    const renk = zeminRengi();
    // Okur Gözü'nde zemin yarı yarıya soluklaşır (yaklaşık bir saniyede).
    const target = this.b.okur() ? 1 : 0;
    this.readerMix += (target - this.readerMix) * (real > 0 ? Math.min(1, real * 2.5) : 0);
    if (real === 0) this.readerMix = target;
    this.bakisAni(z, real);
    z.render(w, h, this.clock, this.k, dt, real, renk);
    this.fx.style.opacity = String(1 - 0.5 * this.readerMix);
    z.low.hidden = !z.lowVar;
    z.high.hidden = !z.highVar;
  }
}

// MARK: - Otostereogram

/** Küçük, tekrarlanabilir rastgele sayı üreteci (desen için; mac'teki SplitMix'in yerine). */
function mulberry(seed: number) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return (t ^ (t >>> 14)) >>> 0;
  };
}

/** Derinlik haritası: Sagitta oku (sağa-yukarı), kenarları yumuşak. 0 = zemin, 1 = en yakın. */
export function okHaritasi(w: number, h: number): Float32Array {
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  const g = c.getContext("2d", { willReadFrequently: true })!;
  g.fillStyle = "#000";
  g.fillRect(0, 0, w, h);
  // mac'te bağlam y yukarı: aynısı için çevir.
  g.translate(0, h);
  g.scale(1, -1);
  const S = Math.min(w, h);
  const d = [Math.SQRT1_2, Math.SQRT1_2],
    n = [-d[1], d[0]];
  const p = (t: number, s = 0): [number, number] => [w / 2 + (d[0] * t + n[0] * s) * S, h / 2 + (d[1] * t + n[1] * s) * S];
  const gri = (v: number) => {
    const k = Math.round(v * 255);
    return `rgb(${k},${k},${k})`;
  };
  // Gövde: arkadan öne doğru yükselir.
  const adim = 24;
  g.lineCap = "round";
  g.lineWidth = S * 0.045;
  for (let i = 0; i < adim; i++) {
    const a = i / adim,
      b = (i + 1) / adim;
    g.strokeStyle = gri(0.45 + 0.4 * a);
    g.beginPath();
    g.moveTo(...p(-0.36 + 0.5 * a));
    g.lineTo(...p(-0.36 + 0.5 * b));
    g.stroke();
  }
  // Uç: kalem ucu biçimi, en yakın.
  g.fillStyle = "#fff";
  g.beginPath();
  g.moveTo(...p(0.33));
  g.bezierCurveTo(...p(0.27, 0.035), ...p(0.17, 0.1), ...p(0.12, 0.11));
  g.lineTo(...p(0.12, -0.11));
  g.bezierCurveTo(...p(0.17, -0.1), ...p(0.27, -0.035), ...p(0.33));
  g.closePath();
  g.fill();
  // Tüyler: biraz geride.
  g.strokeStyle = gri(0.5);
  g.lineWidth = S * 0.03;
  g.lineCap = "butt";
  for (const side of [1, -1]) {
    for (const k of [0, 0.07]) {
      g.beginPath();
      g.moveTo(...p(-0.33 + k));
      g.lineTo(...p(-0.41 + k, side * 0.09));
      g.stroke();
    }
  }
  g.setTransform(1, 0, 0, 1, 0, 0);
  const sharp = g.getImageData(0, 0, w, h).data;
  // Yumuşatma: küçültüp büyüterek.
  const sw = Math.max(8, Math.floor(w / 10)),
    sh = Math.max(8, Math.floor(h / 10));
  const kucuk = document.createElement("canvas");
  kucuk.width = sw;
  kucuk.height = sh;
  const kg = kucuk.getContext("2d")!;
  kg.imageSmoothingQuality = "high";
  kg.drawImage(c, 0, 0, sw, sh);
  g.imageSmoothingQuality = "high";
  g.drawImage(kucuk, 0, 0, w, h);
  const soft = g.getImageData(0, 0, w, h).data;
  const out = new Float32Array(w * h);
  for (let i = 0; i < w * h; i++) out[i] = (soft[i * 4] * 0.55 + sharp[i * 4] * 0.45) / 255;
  return out;
}

/** Stereogramı üretir. `period`: desen genişliği (piksel); `sasi`: şaşı bakış için (derinlik ters işler). */
export function stereogram(w: number, h: number, period: number, sasi: boolean, renk: ZeminRenk, seed: number): ImageData | null {
  const depth = okHaritasi(w, h);
  if (depth.length !== w * h || period <= 8) return null;
  const rng = mulberry(seed);
  const bases = [renk.accent, renk.fresh, renk.peach, renk.accent.mix(renk.fresh, 0.5)];
  const palette: RGB[] = [];
  for (const b of bases) for (const t of [0.35, 0.6, 0.9]) palette.push(renk.paper.mix(b, t));
  palette.push(renk.paper, renk.paper.mix(renk.ink, 0.35));
  const tile = new Uint8Array(period * h);
  for (let i = 0; i < tile.length; i++) tile[i] = rng() % palette.length;
  const tileIndex = (x: number, y: number) => Math.floor(y / 2) * 2 * period + ((Math.floor(x / 2) * 2) % period);
  const maxShift = period * 0.17;
  const img = new ImageData(w, h);
  const px = img.data;
  const row = new Uint8Array(w);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const shift = Math.round(depth[y * w + x] * maxShift);
      const sep = sasi ? period + shift : period - shift;
      row[x] = x >= sep ? row[x - sep] : tile[tileIndex(x, y)];
    }
    for (let x = 0; x < w; x++) {
      const c = palette[row[x]];
      const i = (y * w + x) * 4;
      px[i] = c.r;
      px[i + 1] = c.g;
      px[i + 2] = c.b;
      px[i + 3] = 255;
    }
  }
  return img;
}

// MARK: - Mola kartı

let molaPenceresi: PastelPencere | null = null;

/** Mola: içinden Sagitta okunun yükseldiği bir otostereogram. Kendiliğinden açılmaz. */
export function molaKartiniAc() {
  if (molaPenceresi?.acik) return;
  const BOY = { w: 640, h: 400 };
  /** Desen genişliği (nokta): paralel bakışta göz aralığından küçük olmalı. */
  const PERIOD = 84;
  let seed = (Math.random() * 2 ** 31) | 0;
  const p = new PastelPencere(L("Mola · Derinlik"), { genislik: 700, sinif: "mola" });
  molaPenceresi = p;
  const noktalar = el("div", "mola-noktalar", [el("span"), el("span")]);
  noktalar.style.setProperty("--aralik", `${PERIOD}px`);
  const gorsel = el("canvas", "mola-gorsel");
  gorsel.style.width = `${BOY.w}px`;
  gorsel.style.aspectRatio = `${BOY.w} / ${BOY.h}`;
  const bakis = el("div", "bolumlu");
  const sasiMi = () => Ayar.bool("molaSasi");
  const secenek = (ad: string, sasi: boolean) => {
    const b = el("button", "bolumlu-oge" + (sasiMi() === sasi ? " secili" : ""), ad);
    b.type = "button";
    b.addEventListener("click", () => {
      Ayar.set("molaSasi", sasi);
      for (const x of bakis.children) x.classList.toggle("secili", x === b);
      ciz();
    });
    return b;
  };
  bakis.append(secenek(L("Paralel bakış"), false), secenek(L("Şaşı bakış"), true));
  const ciz = () => {
    const s = window.devicePixelRatio || 1;
    const pw = Math.round(BOY.w * s),
      ph = Math.round(BOY.h * s);
    const img = stereogram(pw, ph, Math.round(PERIOD * s), sasiMi(), zeminRengi(), seed);
    if (!img) return;
    gorsel.width = pw;
    gorsel.height = ph;
    gorsel.getContext("2d")!.putImageData(img, 0, 0);
  };
  p.govde.append(
    el("div", "mola-baslik", L("Mola")),
    el(
      "p",
      "mola-metin",
      L("Gözlerini resmin arkasında uzak bir noktaya bırak (paralel) ya da hafifçe şaşılaştır. Üstteki iki nokta üç olunca beklemeye devam et: Sagitta'nın oku desenin içinden yükselir. Bir iki dakika yeter; göz yorulursa bırak."),
    ),
    noktalar,
    gorsel,
  );
  p.alt.append(
    bakis,
    dugme(L("Yeni desen"), "ikincil", () => {
      seed = (Math.random() * 2 ** 31) | 0;
      ciz();
    }),
    dugme(L("Kapat"), "sessiz", () => p.kapat()),
  );
  p.ac();
  ciz();
}
