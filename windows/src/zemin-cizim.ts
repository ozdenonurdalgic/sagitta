// ZeminCizim.swift karşılığı: yazının arkasında akan zeminlerin çizimi (yalnızca Canvas 2D).
// Sayılar mac sürümüyle aynı (oradaki önizleme sayfasından gelir); CoreGraphics çağrıları birebir
// karşılıklarıyla değiştirildi. Her kare iki tuval bırakır: `low` (96 piksel genişliğinde,
// büyütülünce kendiliğinden yumuşayan "gölgelendirici") ve `high` (parçacıklar, çizgiler).
import { L } from "./dil.ts";

/** Zemin türleri. Kimlikler ayarlarda saklanır (mac ile ortak): değiştirme. */
export const zeminler = [
  "bulut", "dalga", "ebru", "su", "ipek", "yaprak", "murekkep", "kum", "yildiz", "samanyolu",
  "cini", "yagmur", "atesbocegi", "kar", "mum", "kuzey", "derinlik",
] as const;
export type Zemin = (typeof zeminler)[number];
export const zeminMi = (s: string | null): s is Zemin => !!s && (zeminler as readonly string[]).includes(s);

export function zeminBasligi(z: Zemin): string {
  switch (z) {
    case "bulut": return L("Bulut");
    case "dalga": return L("Kabaran dalga");
    case "ebru": return L("Ebru");
    case "su": return L("Su yüzeyi");
    case "ipek": return L("İpek");
    case "yaprak": return L("Yaprak gölgesi");
    case "murekkep": return L("Mürekkep damlası");
    case "kum": return L("Kum");
    case "yildiz": return L("Gece göğü");
    case "samanyolu": return L("Samanyolu");
    case "cini": return L("Çini");
    case "yagmur": return L("Yağmurlu cam");
    case "atesbocegi": return L("Ateşböcekleri");
    case "kar": return L("Kar");
    case "mum": return L("Mum ışığı");
    case "kuzey": return L("Kuzey ışığı");
    case "derinlik": return L("Derinlik");
  }
}

export function zeminNotu(z: Zemin): string {
  switch (z) {
    case "bulut": return L("Büyük, yumuşak kenarlı pastel lekeler çok yavaş sürüklenip birbirine karışır. Sabah sisi gibi; yazarken fark edilmez, durunca hissedilir.");
    case "dalga": return L("Sayfanın altında üç katman yumuşak dalga nefes alır. Yazdıkça hafifçe kabarır, durunca yavaşça durulur.");
    case "ebru": return L("Su üstünde kıvrılan boya damarları gibi, çok yavaş akan renk çizgileri. Türk ebru sanatına bir selam.");
    case "su": return L("Her tuşa basışta sayfada neredeyse görünmez bir halka açılıp söner. Ara ara kendiliğinden bir damla düşer.");
    case "ipek": return L("Zemin ince bir kumaş gibi çok hafif dalgalanır; ışık kıvrımların üstünde yavaşça kayar.");
    case "yaprak": return L("Yaprakların arasından süzülen ışık gibi; sayfada hafifçe sallanan, soluk ışık benekleri.");
    case "murekkep": return L("Suya düşmüş hat mürekkebi gibi ara ara açılıp yavaşça dağılan lekeler. Yazdıkça bir damla daha düşer.");
    case "kum": return L("Rüzgârın kumda bıraktığı ince, kıvrımlı çizgiler; çok yavaş kayarak yer değiştirir.");
    case "yildiz": return L("Çok soluk, yavaşça göz kırpan yıldız tozu. En güzel koyu temalarda durur; açıkta kurşun kalem noktaları gibi.");
    case "samanyolu": return L("Sayfayı çapraz kesen sütlü, puslu bir yıldız kuşağı. Kuşak boyunca yıldız tozu yoğunlaşır, arasıra bir yıldız yumuşakça parlayıp söner.");
    case "cini": return L("Sekiz köşeli yıldızlardan oluşan ince bir çini deseni. Üstünden yavaşça bir ışık dalgası geçer.");
    case "yagmur": return L("Pencere camında duran damlalar; arada biri ince bir iz bırakarak aşağı kayar.");
    case "atesbocegi": return L("Sayfada başıboş dolaşan, yavaşça yanıp sönen birkaç küçük ışık.");
    case "kar": return L("Çok yavaş, sallanarak düşen yumuşak kar taneleri. Yakındakiler biraz daha büyük ve bulanık.");
    case "mum": return L("Alt köşeden sayfaya vuran, hafifçe titreyen sıcak bir ışık. Gece yazıları için.");
    case "kuzey": return L("Sayfanın üst kısmında perde perde süzülen soluk adaçayı ve lavanta ışıkları.");
    case "derinlik": return L("Yan yana iki pencerede yavaş süzülen ışıklar. Yarım dakika yazmayınca yazı çekilir, pencereler öne çıkar: gözlerini hafifçe şaşılaştırıp üstteki iki noktayı üçe indirince ortada derinlik belirir. Bir tuşa basınca yazı geri gelir.");
  }
}

// MARK: Renk

/** Basit renk (0–255, sRGB). */
export class RGB {
  constructor(
    readonly r: number,
    readonly g: number,
    readonly b: number,
  ) {}
  static hex(s: string): RGB {
    let h = s.trim().replace("#", "");
    if (h.length === 3) h = [...h].map((c) => c + c).join("");
    const v = parseInt(h.slice(0, 6), 16) || 0;
    return new RGB((v >> 16) & 255, (v >> 8) & 255, v & 255);
  }
  mix(o: RGB, t: number): RGB {
    return new RGB(this.r + (o.r - this.r) * t, this.g + (o.g - this.g) * t, this.b + (o.b - this.b) * t);
  }
  css(a = 1): string {
    const k = (v: number) => Math.round(Math.max(0, Math.min(255, v)));
    return `rgba(${k(this.r)},${k(this.g)},${k(this.b)},${Math.max(0, Math.min(1, a))})`;
  }
  esit(o: RGB) {
    return this.r === o.r && this.g === o.g && this.b === o.b;
  }
  static readonly white = new RGB(255, 255, 255);
}

/** Zeminin kullandığı tema renkleri. */
export class ZeminRenk {
  readonly peach: RGB;
  readonly dark: boolean;
  constructor(
    readonly paper: RGB,
    readonly ink: RGB,
    readonly accent: RGB,
    readonly fresh: RGB,
    readonly card: RGB,
    dark: boolean,
  ) {
    this.dark = dark || paper.r < 100;
    // Şeftali paletlerde yok: kâğıda karışmış sıcak bir ton türetilir.
    this.peach = this.dark ? paper.mix(new RGB(230, 170, 150), 0.53) : paper.mix(new RGB(224, 160, 130), 0.5);
  }
  get anahtar(): string {
    return [this.paper, this.ink, this.accent, this.fresh, this.card].map((c) => c.css()).join() + this.dark;
  }
}

const rnd = Math.random;
const frac = (x: number) => x - Math.floor(x);
const tau = 6.283;
const PI = Math.PI;
const { sin, cos, exp, pow, min, max, abs, sqrt } = Math;

type Ctx = CanvasRenderingContext2D;
const tuval = (w = 1, h = 1) => {
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  return c;
};

interface Halka { x: number; y: number; age: number }
interface Damla { x: number; y: number; age: number; c: number; n: number; p: number }
interface Benek { x: number; y: number; r: number; p: number }
interface Yildiz { x: number; y: number; r: number; p: number; f: number }
interface Toz { u: number; d: number; r: number; p: number; f: number }
interface Parilti { i: number; age: number; life: number }
interface CamDamla { x: number; y: number; r: number; v: number; trail: [number, number][] }
interface Bocek { x: number; y: number; p: number; q: number; f: number }
interface Tane { x: number; y: number; z: number; p: number }

export class ZeminCizici {
  /** Büyütülerek gösterilen düşük çözünürlüklü katman (yoksa gizli). */
  readonly low = tuval();
  /** Parçacık katmanı (yoksa gizli). */
  readonly high = tuval();
  lowVar = false;
  highVar = false;

  constructor(readonly tur: Zemin) {}

  /** Yüksek katmanın çözünürlüğü (piksel / nokta). Yumuşak türler çok küçük çizilip büyütülür. */
  get scale(): number {
    switch (this.tur) {
      case "bulut": case "mum": return 0.2;
      case "murekkep": return 0.25;
      case "dalga": case "atesbocegi": case "kar": return 0.5;
      case "su": return 0.75;
      case "yildiz": case "samanyolu": case "cini": case "yagmur": case "derinlik": return 1;
      default: return 0;
    }
  }

  private readonly D = 0.55;
  private unit = (w: number, h: number) => min(min(w, h), 620);
  private countScale = (w: number, h: number) => max(1, min(3, sqrt((w * h) / 172_800)));

  // MARK: Durum
  private energy = 0;
  private pending = 0;
  private halkalar: Halka[] = [];
  private damlalar: Damla[] = [];
  private benekler: Benek[] = [];
  private yildizlar: Yildiz[] = [];
  private toz: Toz[] = [];
  private parilti: Parilti[] = [];
  private cam: CamDamla[] = [];
  private bocekler: Bocek[] = [];
  private taneler: Tane[] = [];
  private derin: Tane[] = [];
  /** Derinlik: bakış anı (0 = yazı önde, 1 = yazı çekildi). */
  odak = 0;
  private adet = 0;

  /** Her tuş vuruşunda: dalga kabarır, su halkası açılır, ara ara mürekkep damlar. */
  nudge() {
    this.energy = min(1, this.energy + 0.12);
    if (this.tur === "murekkep" && rnd() < 0.25) this.pending++;
    if (this.tur === "su" && this.halkalar.length < 60) this.halkalar.push({ x: 0.2 + rnd() * 0.6, y: 0.45 + rnd() * 0.35, age: 0 });
  }

  // MARK: Çizim yardımcıları
  private hiCtx: Ctx | null = null;
  private lowCtx: Ctx | null = null;
  private skipShade = false;
  private pixelScale: number | null = null;

  private beginHigh(w: number, h: number): Ctx {
    // Tarayıcı küçük tuvali çift doğrusal büyütür; çok küçük çizim ızgara izi bırakır: en az 0,5.
    const s = this.pixelScale ?? max(0.5, this.scale);
    const pw = max(1, Math.round(w * s)),
      ph = max(1, Math.round(h * s));
    if (this.high.width !== pw || this.high.height !== ph) {
      this.high.width = pw;
      this.high.height = ph;
    }
    this.hiCtx ??= this.high.getContext("2d")!;
    const g = this.hiCtx;
    g.setTransform(1, 0, 0, 1, 0, 0);
    g.globalAlpha = 1;
    g.globalCompositeOperation = "source-over";
    g.clearRect(0, 0, pw, ph);
    g.setTransform(pw / w, 0, 0, ph / h, 0, 0);
    g.imageSmoothingQuality = "medium";
    g.save();
    this.highVar = true;
    return g;
  }

  private endHigh(g: Ctx) {
    g.restore();
  }

  private noHigh() {
    this.highVar = false;
  }

  private lowImg: ImageData | null = null;
  /** Düşük çözünürlüklü "gölgelendirici": 96 piksel genişliğinde piksel piksel hesaplanır. */
  private shade(w: number, h: number, fn: (u: number, v: number) => RGB) {
    if (this.skipShade) return;
    const lw = 96,
      lh = max(1, Math.round((96 * h) / w));
    if (this.low.width !== lw || this.low.height !== lh || !this.lowImg) {
      this.low.width = lw;
      this.low.height = lh;
      this.lowCtx = this.low.getContext("2d")!;
      this.lowImg = this.lowCtx.createImageData(lw, lh);
    }
    this.lowCtx ??= this.low.getContext("2d")!;
    const px = this.lowImg.data;
    for (let y = 0; y < lh; y++) {
      const v = y / lh;
      for (let x = 0; x < lw; x++) {
        const c = fn(x / lw, v);
        const i = (y * lw + x) * 4;
        px[i] = c.r;
        px[i + 1] = c.g;
        px[i + 2] = c.b;
        px[i + 3] = 255;
      }
    }
    this.lowCtx.putImageData(this.lowImg, 0, 0);
    this.lowVar = true;
  }

  /** Dikey degrade arka plan: düşük katmana küçük bir görüntü olarak. */
  private gradKey = "";
  private gradientLow(top: RGB, bottom: RGB) {
    const k = top.css() + bottom.css();
    if (this.gradKey === k && this.lowVar) return;
    this.gradKey = k;
    this.low.width = 4;
    this.low.height = 64;
    this.lowImg = null;
    const g = this.low.getContext("2d")!;
    this.lowCtx = g;
    const gr = g.createLinearGradient(0, 0, 0, 64);
    gr.addColorStop(0, top.css());
    gr.addColorStop(1, bottom.css());
    g.fillStyle = gr;
    g.fillRect(0, 0, 4, 64);
    this.lowVar = true;
  }

  private radial(g: Ctx, x: number, y: number, r: number, stops: [number, RGB, number][], r0 = 0, w = 0, h = 0) {
    if (!(r > 0)) return;
    const gr = g.createRadialGradient(x, y, r0, x, y, r);
    for (const [o, c, a] of stops) gr.addColorStop(o, c.css(a));
    g.fillStyle = gr;
    // CG yalnızca dairenin içini boyar; son durak saydamsa kare de olur.
    if (w > 0) g.fillRect(0, 0, w, h);
    else g.fillRect(x - r, y - r, 2 * r, 2 * r);
  }

  private linear(g: Ctx, y0: number, y1: number, c0: string, c1: string, w: number, h: number) {
    const gr = g.createLinearGradient(0, y0, 0, y1);
    gr.addColorStop(0, c0);
    gr.addColorStop(1, c1);
    g.fillStyle = gr;
    g.fillRect(0, 0, w, h);
  }

  /** Yumuşak nokta görüntüleri: bir kez çizilir, saydamlıkla basılır. */
  private sprites = new Map<string, HTMLCanvasElement>();
  private spriteRenk = "";
  private sprite(id: string, col: RGB, stops: [number, number][]): HTMLCanvasElement {
    const s = this.sprites.get(id);
    if (s) return s;
    const n = 64;
    const c = tuval(n, n);
    const g = c.getContext("2d")!;
    this.radial(g, n / 2, n / 2, n / 2, stops.map(([o, a]) => [o, col, a]));
    this.sprites.set(id, c);
    return c;
  }

  private stamp(g: Ctx, img: HTMLCanvasElement, x: number, y: number, r: number, a: number) {
    if (!(a > 0.002) || !(r > 0)) return;
    g.globalAlpha = min(1, a);
    g.drawImage(img, x - r, y - r, 2 * r, 2 * r);
  }

  private ellipse(g: Ctx, x: number, y: number, w: number, h: number) {
    g.beginPath();
    g.ellipse(x + w / 2, y + h / 2, abs(w / 2), abs(h / 2), 0, 0, 2 * PI);
  }

  // MARK: Kare

  /** t: sahne saati (hızla çarpılmış), k: yoğunluk, dt: hızla çarpılmış adım, realDt: gerçek adım. */
  render(w0: number, h0: number, t: number, k: number, dt: number, realDt: number, c: ZeminRenk, pixelScale: number | null = null, skipShade = false) {
    const w = max(1, w0),
      h = max(1, h0);
    this.pixelScale = pixelScale;
    this.skipShade = skipShade;
    const rk = c.anahtar;
    if (this.spriteRenk !== rk) {
      this.sprites.clear();
      this.spriteRenk = rk;
    }
    const m = this.countScale(w, h);
    if (abs(m - this.adet) > 0.3) {
      this.adet = m;
      this.yildizlar = [];
      this.toz = [];
      this.parilti = [];
      this.cam = [];
      this.bocekler = [];
      this.taneler = [];
      this.derin = [];
    }
    const U = this.unit(w, h);
    const D = this.D;
    const doldur = (g: Ctx, col: RGB) => {
      g.fillStyle = col.css();
      g.fillRect(0, 0, w, h);
    };

    switch (this.tur) {
      case "bulut": {
        const g = this.beginHigh(w, h);
        doldur(g, c.paper);
        g.globalCompositeOperation = c.dark ? "screen" : "multiply";
        const blobs: [RGB, number, number, number][] = [
          [c.accent, 0.18, 0.7, 0], [c.fresh, 0.16, 0.9, 2.1], [c.peach, 0.14, 0.6, 4.2], [c.card, 0.3, 0.8, 1.3], [c.accent, 0.1, 1.1, 5.4],
        ];
        blobs.forEach((b, i) => {
          const x = w * (0.5 + 0.38 * sin(t * 0.05 * b[2] + b[3])),
            y = h * (0.5 + 0.34 * cos(t * 0.043 * b[2] + b[3] * 1.7));
          const r = max(w, h) * (0.42 + 0.08 * sin(t * 0.07 + i));
          const a = min(1, b[1] * k * (c.dark ? 0.55 : 1));
          this.radial(g, x, y, r, [[0, b[0], a], [1, b[0], 0]]);
        });
        g.globalCompositeOperation = "source-over";
        this.endHigh(g);
        break;
      }

      case "dalga": {
        const g = this.beginHigh(w, h);
        doldur(g, c.paper);
        this.energy *= pow(0.985, realDt * 60);
        const swell = 1 + this.energy * 1.6;
        const layers: [RGB, number, number, number, number][] = [
          [c.accent, 0.1, 0.62, 0.9, 0], [c.fresh, 0.11, 0.72, 1.3, 1.7], [c.card, 0.32, 0.82, 1.8, 3.1],
        ];
        for (const [col, a, base, f, p] of layers) {
          g.save();
          g.beginPath();
          g.moveTo(0, h);
          const amp = h * 0.045 * swell * (0.8 + 0.2 * sin(t * 0.2 + p));
          for (let i = 0; i <= 80; i++) {
            const x = (w * i) / 80,
              u = x / w;
            const y = h * base - (swell - 1) * h * 0.05 + amp * sin(u * PI * 2 * f + t * 0.35 + p) + amp * 0.5 * sin(u * PI * 5 * f - t * 0.22 + p);
            g.lineTo(x, y);
          }
          g.lineTo(w, h);
          g.closePath();
          g.clip();
          this.linear(g, h * base - h * 0.1, h, col.css(a * k * (c.dark ? 1.4 : 1)), col.css(a * k * 0.4), w, h);
          g.restore();
        }
        this.endHigh(g);
        break;
      }

      case "ebru": {
        this.noHigh();
        const s = 0.09 * k * (c.dark ? 1.3 : 1);
        this.shade(w, h, (u, v) => {
          const wx = u + 0.18 * sin(v * 5.1 + t * 0.09) + 0.07 * sin(v * 11 - t * 0.05);
          const wy = v + 0.12 * sin(u * 4.3 - t * 0.07);
          const band = sin((wx * 7 + wy * 3) * 2.2 + sin(wy * 6 + t * 0.06) * 2.4);
          const band2 = sin((wx * 3 - wy * 8) * 1.7 + t * 0.04);
          return c.paper
            .mix(c.accent, pow(max(0, band), 6) * s * 2.6)
            .mix(c.fresh, pow(max(0, -band), 8) * s * 2.2)
            .mix(c.peach, pow(max(0, band2), 10) * s * 1.8);
        });
        break;
      }

      case "su": {
        const g = this.beginHigh(w, h);
        doldur(g, c.paper);
        if (rnd() < dt * 0.25) this.halkalar.push({ x: rnd(), y: 0.3 + rnd() * 0.6, age: 0 });
        this.halkalar = this.halkalar.filter((r) => r.age < 6);
        const lw0 = max(0.6, (960 / 500) * D);
        for (const r of this.halkalar) {
          r.age += dt;
          for (let j = 0; j < 3; j++) {
            const a = r.age - j * 0.45;
            if (a <= 0) continue;
            const rad = a * min(w, h) * 0.16;
            const alpha = pow(max(0, 1 - a / 5.5), 2) * 0.22 * k * (c.dark ? 1.3 : 1);
            g.strokeStyle = (j === 1 ? c.fresh : c.accent).css(alpha);
            g.lineWidth = lw0 * (1.6 - j * 0.3);
            this.ellipse(g, r.x * w - rad, r.y * h - rad * 0.55, 2 * rad, 1.1 * rad);
            g.stroke();
          }
        }
        this.endHigh(g);
        break;
      }

      case "ipek": {
        this.noHigh();
        const s = k * (c.dark ? 0.9 : 1);
        const hi = c.dark ? c.paper.mix(c.ink, 0.16) : RGB.white;
        const lo = c.paper.mix(c.accent, 0.35);
        this.shade(w, h, (u, v) => {
          const fold = sin(u * 6 + v * 2.2 + t * 0.18 + sin(v * 3 - t * 0.11) * 1.4);
          const fold2 = sin(u * 2.1 - v * 4.4 - t * 0.13);
          const light = fold * 0.7 + fold2 * 0.3;
          return light > 0 ? c.paper.mix(hi, light * 0.32 * s) : c.paper.mix(lo, -light * 0.18 * s);
        });
        break;
      }

      case "yaprak": {
        this.noHigh();
        const s = k * (c.dark ? 0.8 : 1);
        const hi = c.dark ? c.paper.mix(c.peach, 0.5) : new RGB(255, 250, 236);
        const shadow = c.paper.mix(c.fresh, 0.45);
        if (!this.benekler.length) this.benekler = Array.from({ length: 22 }, () => ({ x: rnd(), y: rnd(), r: 0.04 + rnd() * 0.07, p: rnd() * 6.3 }));
        const sway = sin(t * 0.23) * 0.025 + sin(t * 0.51) * 0.01;
        const sp = this.benekler.map((b) => [b.x + sway * (1 - b.y), b.y + sin(t * 0.3 + b.p) * 0.01, 1 / (b.r * b.r * (0.85 + 0.15 * sin(t * 0.4 + b.p)))]);
        this.shade(w, h, (u, v) => {
          let l = 0;
          for (const [sx, sy, inv] of sp) {
            const dx = u - sx,
              dy = (v - sy) * 1.3;
            const d = (dx * dx + dy * dy) * inv;
            if (d < 8) l += exp(-d * 2.2);
          }
          l = min(1, l);
          return c.paper.mix(shadow, (1 - l) * 0.14 * s).mix(hi, l * 0.28 * s);
        });
        break;
      }

      case "murekkep": {
        const g = this.beginHigh(w, h);
        doldur(g, c.paper);
        if (rnd() < dt * 0.12 || !this.damlalar.length) {
          this.damlalar.push({ x: rnd(), y: 0.25 + rnd() * 0.65, age: 0, c: rnd() < 0.6 ? 0 : 1, n: 5 + Math.floor(rnd() * 4), p: rnd() * 6.3 });
        }
        for (let i = 0; i < this.pending; i++) this.damlalar.push({ x: 0.15 + rnd() * 0.7, y: 0.4 + rnd() * 0.45, age: 0, c: 0, n: 6, p: rnd() * 6.3 });
        this.pending = 0;
        this.damlalar = this.damlalar.filter((d) => d.age < 14);
        g.globalCompositeOperation = c.dark ? "screen" : "multiply";
        const stops: [number, number][] = [[0, 1], [0.7, 0.5], [1, 0]];
        const imgs = [this.sprite("m0", c.accent, stops), this.sprite("m1", c.fresh, stops)];
        for (const d of this.damlalar) {
          d.age += dt;
          const grow = 1 - exp(-d.age * 0.45);
          const R = min(w, h) * (0.06 + 0.3 * grow);
          const fade = max(0, 1 - d.age / 14);
          const a = 0.09 * k * fade * (c.dark ? 0.8 : 1);
          for (let j = 0; j < d.n; j++) {
            const ang = d.p + (j * tau) / d.n + sin(d.age * 0.2 + j) * 0.3;
            const off = R * 0.35 * grow;
            const x = d.x * w + cos(ang) * off,
              y = d.y * h + sin(ang) * off * 0.8;
            this.stamp(g, imgs[d.c], x, y, R * (0.7 + 0.2 * sin(j * 1.7)), a);
          }
        }
        g.globalAlpha = 1;
        g.globalCompositeOperation = "source-over";
        this.endHigh(g);
        break;
      }

      case "kum": {
        this.noHigh();
        const s = k * (c.dark ? 1.2 : 1);
        const crest = c.paper.mix(c.peach, 0.9),
          trough = c.paper.mix(c.ink, 0.25);
        this.shade(w, h, (u, v) => {
          const warp = sin(u * 3.1 + t * 0.04) * 1.6 + sin(u * 7.3 - v * 2 + t * 0.03) * 0.5;
          const r = sin(v * 46 + warp * 3 + t * 0.12);
          const ridge = pow(max(0, r), 3),
            valley = pow(max(0, -r), 4);
          const dune = 0.6 + 0.4 * sin(u * 1.4 + v * 2.2 + t * 0.02);
          return c.paper.mix(crest, ridge * 0.1 * s * dune).mix(trough, valley * 0.05 * s * dune);
        });
        break;
      }

      case "yildiz": {
        const g = this.beginHigh(w, h);
        const top = c.dark ? c.paper.mix(new RGB(20, 22, 40), 0.35) : c.paper;
        this.gradientLow(top, c.paper);
        if (!this.yildizlar.length) {
          this.yildizlar = Array.from({ length: Math.floor(140 * m) }, () => ({ x: rnd(), y: rnd(), r: pow(rnd(), 3), p: rnd() * 6.3, f: 0.3 + rnd() * 0.9 }));
        }
        const ink = c.dark ? new RGB(236, 232, 248) : c.accent;
        g.fillStyle = ink.css();
        for (const st of this.yildizlar) {
          const x = frac(st.x + t * 0.002 * st.f) * w,
            y = st.y * h;
          const tw = 0.5 + 0.5 * sin(t * st.f * 0.9 + st.p);
          const a = (c.dark ? 0.55 : 0.28) * k * (0.25 + 0.75 * tw) * (0.4 + st.r * 0.6);
          const rad = max(0.6, (960 / 900) * (0.8 + st.r * 2.2)) * D;
          g.globalAlpha = min(1, a);
          this.ellipse(g, x - rad, y - rad, 2 * rad, 2 * rad);
          g.fill();
        }
        g.globalAlpha = 1;
        this.endHigh(g);
        break;
      }

      case "samanyolu": {
        const s = k * (c.dark ? 1.25 : 1);
        const night = c.dark ? c.paper.mix(new RGB(18, 20, 38), 0.4) : c.paper;
        const milk = c.dark ? c.paper.mix(new RGB(226, 222, 244), 0.55) : c.paper.mix(c.accent, 0.55);
        const warm = c.dark ? c.paper.mix(c.peach, 0.8) : c.paper.mix(c.peach, 0.9);
        const base = c.paper.mix(night, 0.9);
        this.shade(w, h, (u, v) => {
          const d = (v - (0.95 - u * 0.75) - 0.05 * sin(u * 5 + t * 0.02)) / 0.2;
          const core = exp(-d * d * 1.6);
          const dust = 0.55 + 0.45 * sin(u * 17 + v * 9 + sin(u * 5 - t * 0.03) * 2) * sin(u * 7 - v * 13 + t * 0.02);
          const lane = exp(-((d + 0.15) * (d + 0.15)) * 18) * 0.55;
          const col = base.mix(milk, max(0, core * (0.75 + 0.25 * dust) - lane) * 0.32 * s);
          return col.mix(warm, exp(-d * d * 5) * 0.1 * s);
        });
        const g = this.beginHigh(w, h);
        if (!this.toz.length) {
          this.toz = Array.from({ length: Math.floor(260 * m) }, () => {
            const d = (rnd() + rnd() + rnd() - 1.5) * (rnd() < 0.7 ? 1.1 : 3.2);
            return { u: rnd(), d, r: pow(rnd(), 4), p: rnd() * 6.3, f: 0.2 + rnd() * 0.8 };
          });
        }
        const ink = c.dark ? new RGB(240, 238, 252) : c.ink.mix(c.accent, 0.5);
        const drift = t * 0.0015;
        const pos = (st: Toz): [number, number] => {
          const u = frac(st.u + drift);
          return [u * w, (0.95 - u * 0.75 + 0.05 * sin(u * 5 + t * 0.02) + st.d * 0.2) * h];
        };
        g.fillStyle = ink.css();
        for (const st of this.toz) {
          const [x, y] = pos(st);
          if (y < -4 || y > h + 4) continue;
          const tw = 0.55 + 0.45 * sin(t * st.f + st.p);
          const a = (c.dark ? 0.6 : 0.32) * k * tw * (0.3 + 0.7 * st.r) * exp(-st.d * st.d * 0.25);
          const rad = max(0.5, (960 / 1000) * (0.6 + st.r * 2)) * D;
          g.globalAlpha = min(1, a);
          this.ellipse(g, x - rad, y - rad, 2 * rad, 2 * rad);
          g.fill();
        }
        if (rnd() < dt * 0.3 && this.toz.length) this.parilti.push({ i: Math.floor(rnd() * this.toz.length), age: 0, life: 2.4 + rnd() * 1.6 });
        this.parilti = this.parilti.filter((f) => f.age < f.life && f.i < this.toz.length);
        const halo = this.sprite("hale", ink, [[0, 1], [0.25, 0.35], [1, 0]]);
        g.strokeStyle = ink.css();
        g.lineWidth = max(0.6, (960 / 1400) * D);
        for (const f of this.parilti) {
          f.age += dt;
          const q = pow(sin(PI * min(1, f.age / f.life)), 2);
          const [x, y] = pos(this.toz[f.i]);
          const R = U * 0.045 * (0.6 + 0.4 * q);
          const a = (c.dark ? 0.7 : 0.45) * k * q;
          this.stamp(g, halo, x, y, R, a);
          const Ln = R * 1.6;
          g.globalAlpha = min(1, a * 0.55);
          g.beginPath();
          g.moveTo(x - Ln, y);
          g.lineTo(x + Ln, y);
          g.moveTo(x, y - Ln);
          g.lineTo(x, y + Ln);
          g.stroke();
        }
        g.globalAlpha = 1;
        this.endHigh(g);
        break;
      }

      case "cini": {
        const g = this.beginHigh(w, h);
        doldur(g, c.paper);
        const S = min(max(w, h) / 7, 120),
          a0 = (c.dark ? 0.05 : 0.045) * k;
        const ang = 0.6,
          ca = cos(ang),
          sa = sin(ang);
        const span = w * ca + h * sa;
        const phase = (((t * 0.04) % 1.6) - 0.3) * span;
        g.lineWidth = max(0.8, (960 / 900) * D);
        const waveCol = c.accent.mix(c.fresh, 0.5);
        const r = S * 0.42;
        for (let gy = -1; gy <= h / S + 1; gy++) {
          for (let gx = -1; gx <= w / S + 1; gx++) {
            const cx = gx * S + (gy % 2 !== 0 ? S / 2 : 0),
              cy = gy * S;
            const p = cx * ca + cy * sa;
            const z = (p - phase) / (span * 0.12);
            const wave = exp(-z * z);
            const a = a0 + wave * 0.22 * k * (c.dark ? 1.1 : 1);
            g.strokeStyle = (wave > 0.2 ? waveCol : c.accent).css(a);
            g.beginPath();
            for (const rot of [0, PI / 4]) {
              for (let i = 0; i < 4; i++) {
                const q = rot + PI / 4 + (i * PI) / 2;
                const x = cx + cos(q) * r,
                  y = cy + sin(q) * r;
                if (i === 0) g.moveTo(x, y);
                else g.lineTo(x, y);
              }
              g.closePath();
            }
            g.moveTo(cx + r * 0.28, cy);
            g.ellipse(cx, cy, r * 0.28, r * 0.28, 0, 0, 2 * PI);
            g.stroke();
          }
        }
        this.endHigh(g);
        break;
      }

      case "yagmur": {
        const g = this.beginHigh(w, h);
        this.gradientLow(c.paper.mix(c.accent, 0.06 * k), c.paper);
        if (!this.cam.length) {
          this.cam = Array.from({ length: Math.floor(70 * m) }, () => ({ x: rnd() * w, y: rnd() * h, r: U * (0.004 + pow(rnd(), 2) * 0.014), v: 0, trail: [] }));
        }
        const hi = c.dark ? c.paper.mix(c.ink, 0.5) : RGB.white;
        const sh = c.paper.mix(c.ink, c.dark ? 0.05 : 0.22);
        const shTrail = sh.css(0.1 * k),
          shDrop = sh.css(0.22 * k),
          hiCol = hi.css(0.5 * k);
        const wiggle = min(2, dt * 60);
        g.lineCap = "butt";
        for (const d of this.cam) {
          if (d.v === 0 && d.r > U * 0.011 && rnd() < dt * 0.05) d.v = U * (0.05 + rnd() * 0.08);
          if (d.v > 0) {
            d.trail.push([d.x, d.y]);
            if (d.trail.length > 40) d.trail.shift();
            d.y += d.v * dt;
            d.x += sin(d.y * 0.05) * 0.2 * wiggle;
            d.v *= 1 - dt * 0.15;
            if (d.v < U * 0.01) d.v = 0;
            if (d.y > h + d.r) {
              d.y = -d.r;
              d.x = rnd() * w;
              d.trail = [];
              d.v = 0;
            }
          }
          if (d.trail.length > 1) {
            g.strokeStyle = shTrail;
            g.lineWidth = d.r * 0.5;
            g.beginPath();
            d.trail.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y)));
            g.stroke();
          }
          g.fillStyle = shDrop;
          this.ellipse(g, d.x - d.r, d.y + d.r * 0.15 - d.r * 1.1, 2 * d.r, 2.2 * d.r);
          g.fill();
          g.fillStyle = hiCol;
          const hr = d.r * 0.3;
          this.ellipse(g, d.x - d.r * 0.3 - hr, d.y - d.r * 0.35 - hr, 2 * hr, 2 * hr);
          g.fill();
        }
        this.endHigh(g);
        break;
      }

      case "atesbocegi": {
        const g = this.beginHigh(w, h);
        doldur(g, c.dark ? c.paper.mix(new RGB(16, 24, 22), 0.3) : c.paper);
        if (!this.bocekler.length) {
          this.bocekler = Array.from({ length: Math.floor(16 * min(1.5, m)) }, () => ({ x: rnd(), y: 0.2 + rnd() * 0.8, p: rnd() * 6.3, q: rnd() * 6.3, f: 0.5 + rnd() }));
        }
        const glow = c.dark ? new RGB(214, 236, 170) : c.fresh.mix(c.peach, 0.3);
        const img = this.sprite("isik", glow, [[0, 1], [0.15, 0.45], [1, 0]]);
        g.globalCompositeOperation = c.dark ? "screen" : "multiply";
        for (const f of this.bocekler) {
          f.x += sin(t * 0.3 * f.f + f.p) * dt * 0.015;
          f.y += cos(t * 0.23 * f.f + f.q) * dt * 0.012;
          f.x = frac(f.x + 1);
          f.y = min(1, max(0.1, f.y));
          const blink = pow(max(0, sin(t * 0.8 * f.f + f.p)), 3);
          this.stamp(g, img, f.x * w, f.y * h, U * 0.06, (c.dark ? 0.55 : 0.3) * k * blink);
        }
        g.globalAlpha = 1;
        g.globalCompositeOperation = "source-over";
        this.endHigh(g);
        break;
      }

      case "kar": {
        const g = this.beginHigh(w, h);
        this.gradientLow(c.paper.mix(c.accent, 0.05), c.paper);
        if (!this.taneler.length) this.taneler = Array.from({ length: Math.floor(110 * m) }, () => ({ x: rnd(), y: rnd(), z: pow(rnd(), 2), p: rnd() * 6.3 }));
        const snow = c.dark ? new RGB(236, 238, 246) : c.ink.mix(c.accent, 0.6);
        const img = this.sprite("kar", snow, [[0, 1], [0.5, 0.5], [1, 0]]);
        for (const f of this.taneler) {
          f.y += dt * (0.012 + f.z * 0.04);
          if (f.y > 1.03) {
            f.y = -0.03;
            f.x = rnd();
          }
          const x = (f.x + sin(t * 0.4 + f.p) * 0.01 * (1 + f.z * 2)) * w,
            y = f.y * h;
          const R = U * (0.002 + f.z * 0.009);
          this.stamp(g, img, x, y, R * 2, (c.dark ? 0.55 : 0.22) * k * (0.4 + 0.6 * f.z));
        }
        g.globalAlpha = 1;
        this.endHigh(g);
        break;
      }

      case "mum": {
        const g = this.beginHigh(w, h);
        doldur(g, c.dark ? c.paper.mix(new RGB(12, 10, 10), 0.25) : c.paper);
        const flick = 0.82 + 0.1 * sin(t * 2.1) + 0.05 * sin(t * 5.3 + 1) + 0.03 * sin(t * 11.7);
        const x = w * (0.1 + 0.006 * sin(t * 1.7)),
          y = h * 1.02,
          R = max(w, h) * 0.95 * flick;
        const warm = c.dark ? new RGB(240, 176, 112) : new RGB(236, 170, 120);
        const a = (c.dark ? 0.26 : 0.2) * k * flick;
        g.globalCompositeOperation = c.dark ? "screen" : "multiply";
        this.radial(g, x, y, R, [[0, warm, a], [0.35, warm, a * 0.45], [1, warm, 0]]);
        g.globalCompositeOperation = "source-over";
        // Uzak köşe hafifçe kararan bir vinyet.
        this.radial(g, x, y, Math.hypot(w, h), [[0, c.paper, 0], [1, c.paper.mix(c.ink, 0.5), 0.06 * k]], R * 0.3, w, h);
        this.endHigh(g);
        break;
      }

      case "derinlik": {
        // Şaşı bakış çifti: soldaki pencere sağ göz, sağdaki sol göz için. Yakın parçacık iki pencerede
        // birbirinden uzaklaşır; metin düz kalır, derinlik yalnızca arkada.
        const g = this.beginHigh(w, h);
        doldur(g, c.paper);
        const od = this.odak;
        const e = od * od * (3 - 2 * od);
        const Ps = max(80, min(w * 0.44, h * 0.72, 300));
        const margin = 28,
          topBand = 64,
          bottomBand = 44;
        const gapS = Ps * 0.1,
          gapF = 24;
        const gap = gapS + (gapF - gapS) * e;
        const PWf = max(80, (w - 2 * margin - gapF) / 2),
          PHf = max(80, h - topBand - bottomBand);
        const PW = Ps + (PWf - Ps) * e,
          PH = Ps + (PHf - Ps) * e;
        const topS = h * 0.5 - Ps / 2;
        const top = topS + (topBand - topS) * e;
        const xs = [w / 2 - gap / 2 - PW, w / 2 + gap / 2];
        const tint = c.paper.mix(c.card, c.dark ? 0.5 : 0.6);
        const kk = k + (1 - k) * od;
        const minSide = min(PW, PH);
        for (const x0 of xs) {
          g.fillStyle = tint.css(0.85 * min(1, kk + 0.2));
          g.beginPath();
          g.roundRect(x0, top, PW, PH, 18);
          g.fill();
          // Hizalama noktası: iki nokta üçe inince bakış oturmuştur.
          const nr = 3.5 + 2.5 * od;
          g.fillStyle = c.accent.css(0.45 + 0.5 * od);
          this.ellipse(g, x0 + PW / 2 - nr, top - 22 - nr, 2 * nr, 2 * nr);
          g.fill();
        }
        if (!this.derin.length) this.derin = Array.from({ length: Math.floor(80 * min(1.6, m)) }, () => ({ x: rnd(), y: rnd(), z: rnd(), p: rnd() * 6.3 }));
        for (const f of this.derin) {
          f.y -= dt * (0.004 + f.z * 0.01);
          f.x += sin(t * 0.17 + f.p) * dt * 0.004;
          if (f.y < -0.05) {
            f.y = 1.05;
            f.x = rnd();
          }
          f.x = frac(f.x + 1);
        }
        const order = [...this.derin].sort((a, b) => a.z - b.z);
        const durak: [number, number][] = [[0, 1], [0.5, 0.85], [0.72, 0.25], [1, 0]];
        const imgA = this.sprite("derinA", c.accent, durak);
        const imgF = this.sprite("derinF", c.fresh, durak);
        const maxOff = min(minSide * 0.075, 34);
        const boy = min(minSide, 420);
        xs.forEach((x0, side) => {
          const sign = side === 0 ? -1 : 1;
          g.save();
          g.beginPath();
          g.rect(x0, top, PW, PH);
          g.clip();
          for (const f of order) {
            const off = ((f.z - 0.4) * maxOff * sign) / 2;
            const x = x0 + PW * (0.04 + f.x * 0.92) + off;
            const y = top + PH * f.y;
            const R = boy * (0.012 + f.z * 0.03);
            const a = (0.25 + 0.55 * f.z) * kk * (c.dark ? 1 : 0.85);
            this.stamp(g, f.p > 3.15 ? imgA : imgF, x, y, R, a);
          }
          g.restore();
        });
        g.globalAlpha = 1;
        this.endHigh(g);
        break;
      }

      case "kuzey": {
        this.noHigh();
        const s = k * (c.dark ? 1.3 : 1);
        this.shade(w, h, (u, v) => {
          const center = 0.2 + 0.07 * sin(u * 3.2 + t * 0.09) + 0.04 * sin(u * 7.5 - t * 0.13);
          const band = exp(-((v - center) * (v - center)) / 0.012);
          const tail = v > center ? exp(-(v - center) * 5) : 0;
          const curtain = 0.55 + 0.45 * sin(u * 22 + sin(u * 3 + t * 0.1) * 3 + t * 0.17);
          const glow = min(1, (band * 0.9 + tail * 0.35) * curtain);
          const hue = 0.5 + 0.5 * sin(u * 2.4 + t * 0.05);
          return c.paper.mix(c.fresh.mix(c.accent, hue), glow * 0.22 * s);
        });
        break;
      }
    }
  }

  // MARK: Tek kare (Ayarlar önizlemesi)

  /** İki katmanı verilen tuvale birleştirir. */
  composite(hedef: HTMLCanvasElement) {
    const g = hedef.getContext("2d")!;
    g.imageSmoothingEnabled = true;
    g.imageSmoothingQuality = "high";
    g.clearRect(0, 0, hedef.width, hedef.height);
    if (this.lowVar) g.drawImage(this.low, 0, 0, hedef.width, hedef.height);
    if (this.highVar) g.drawImage(this.high, 0, 0, hedef.width, hedef.height);
  }

  /** Ayarlar'daki küçük önizleme: birkaç saniye ileri sarılmış tek kare. */
  static onizleme(tur: Zemin, renk: ZeminRenk, k: number, hedef: HTMLCanvasElement) {
    const z = new ZeminCizici(tur);
    const pw = 480,
      ph = (480 * hedef.height) / max(1, hedef.width);
    const s = hedef.width / pw;
    let t = 20;
    for (let i = 0; i < 24; i++) {
      z.render(pw, ph, t, k, 0.12, 0.12, renk, s, true);
      t += 0.12;
    }
    z.render(pw, ph, t, k, 0, 0, renk, s);
    z.composite(hedef);
  }
}
