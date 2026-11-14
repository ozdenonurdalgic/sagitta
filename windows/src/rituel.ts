// Ritual.swift + Murekkep.swift karşılığı: Yarın için tek satır, Eşik, Temmet, İleri mod zili,
// Yaprak, Vakit ışığı, Mürekkep izi. Hepsi yerel, tokensiz; her biri kendi özellik anahtarıyla açılır.
import { EditorSelection } from "@codemirror/state";
import { Ayar } from "./ayarlar.ts";
import { Depo } from "./depo.ts";
import { type Aralik, type Change, locate, son } from "./diff.ts";
import { DilAyar, L } from "./dil.ts";
import { boyaEkle, boyaTemizle, icIslem } from "./editor.ts";
import { kalici } from "./kalici.ts";
import { acik, type Ozellik, paketAcik } from "./ozellikler.ts";
import { Zil } from "./ses.ts";
import * as T from "./takvim.ts";
import { vakitTonunuAyarla } from "./tema.ts";
import { el } from "./ui/parcalar.ts";
import { sor } from "./ui/pencere.ts";
import { yerel } from "./yerel.ts";
import type { Denetci, Oturum } from "./denetci.ts";

type Kayitlar = Record<string, Record<string, string>>;

async function jsonOku(ad: string): Promise<Kayitlar> {
  try {
    const s = await kalici.oku(ad);
    const o = s ? JSON.parse(s) : {};
    return o && typeof o === "object" ? o : {};
  } catch {
    return {};
  }
}
/** mac gibi: anahtarlar sıralı, girintili. */
function sirali(v: unknown): unknown {
  if (!v || typeof v !== "object" || Array.isArray(v)) return v;
  return Object.fromEntries(Object.keys(v).sort().map((k) => [k, sirali((v as Record<string, unknown>)[k])]));
}
const jsonYaz = (o: Kayitlar, ad: string) => kalici.yaz(ad, JSON.stringify(sirali(o), null, 2));

/** Bitiş satırının tarih/sayı biçimi, arayüz diline göre. Önekler ("Temmet · ", "Son · ") çevrilmez. */
export function temmetBicimi(): T.TarihBicimi {
  const b = T.turkceBicim();
  if (DilAyar.arayuz === "en") {
    b.aylar = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    b.hicriAylar = ["Muharram", "Safar", "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Akhirah", "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"];
    b.ayOnce = true;
    b.kelime = "words";
    b.kelimeTekil = "word";
    b.binlik = ",";
  } else if (DilAyar.arayuz === "az") {
    b.aylar = ["Yanvar", "Fevral", "Mart", "Aprel", "May", "İyun", "İyul", "Avqust", "Sentyabr", "Oktyabr", "Noyabr", "Dekabr"];
    b.hicriAylar = ["Məhərrəm", "Səfər", "Rəbiüləvvəl", "Rəbiülaxır", "Cəmadiyələvvəl", "Cəmadiyəlaxır", "Rəcəb", "Şaban", "Ramazan", "Şəvval", "Zilqədə", "Zilhiccə"];
    b.kelime = "söz";
  }
  return b;
}

// MARK: - Temmet satırının korunması (denetci.ts kullanır)

/** Düzeltme bölgesinden Temmet satırını çıkarır (Claude oraya hiç bakmaz). */
export function excludingTemmet(reg: Aralik, ns: string): Aralik {
  if (!acik("temmet")) return reg;
  const t = T.temmetAraligi(ns);
  if (!t || Math.min(son(reg), son(t)) <= Math.max(reg.loc, t.loc)) return reg;
  if (reg.loc < t.loc) {
    let end = t.loc;
    while (end > reg.loc && /\s/u.test(ns[end - 1])) end--;
    return { loc: reg.loc, len: end - reg.loc };
  }
  const start = Math.min(son(reg), son(t));
  return { loc: start, len: son(reg) - start };
}

/** Temmet satırına değecek değişiklikleri atar (son güvence). */
export function sparingTemmet(changes: Change[], text: string): Change[] {
  if (!acik("temmet")) return changes;
  const t = T.temmetAraligi(text);
  if (!t) return changes;
  return changes.filter((c) => {
    const r = locate(c, text, text.length);
    if (!r) return true;
    const kesisim = Math.min(son(r), son(t)) - Math.max(r.loc, t.loc);
    return kesisim <= 0 && !(r.loc > t.loc && r.loc < son(t));
  });
}

// MARK: - Mürekkep izi (kenar çubuğunun altında son 21 günün suluboya lekeleri)

class MurekkepIzi {
  static gunSayisi = 21;
  readonly kok = el("div", "murekkep");
  private gecmis = el("canvas", "murekkep-gecmis");
  /** Bugünün lekesi ayrı (nefes alabilsin diye). */
  private bugun = el("canvas", "murekkep-bugun");
  private counts: Record<string, number> = {};
  private liveToday = 0;
  private lastBucket = -1;
  private loading = false;
  private idle: ReturnType<typeof setTimeout> | null = null;

  constructor() {
    this.kok.append(this.gecmis, this.bugun);
  }

  private static key(d: Date) {
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
  }
  private get days(): Date[] {
    const t = new Date();
    return Array.from({ length: MurekkepIzi.gunSayisi }, (_, i) => new Date(t.getFullYear(), t.getMonth(), t.getDate() - (MurekkepIzi.gunSayisi - 1 - i)));
  }

  /** git günlüğünü okur (ucuz: son 22 gün, yalnızca eklenen satırlar). */
  async reload() {
    if (this.loading) return;
    this.loading = true;
    const since = new Date(Date.now() - (MurekkepIzi.gunSayisi + 1) * 86400e3);
    const out = await yerel.gitCikti(Depo.kok, [
      "-c", "core.quotepath=off", "log", `--since=${MurekkepIzi.key(since)} 00:00`, "-p", "--unified=0", "--no-color",
      "--no-ext-diff", "--no-renames", "--format=gün:%ad", "--date=short", "--", "*.txt",
    ]);
    this.loading = false;
    this.counts = T.murekkepSay(out);
    this.liveToday = 0;
    this.draw();
  }

  /** Yazarken: bugünkü leke biraz büyür ve yavaşça nefes alır. */
  typed(n: number) {
    this.liveToday += Math.max(0, n);
    this.drawToday(false);
    this.bugun.classList.add("nefes");
    if (this.idle) clearTimeout(this.idle);
    this.idle = setTimeout(() => this.bugun.classList.remove("nefes"), 6000);
  }

  /** Güne bağlı sabit "rastgele" (her açılışta aynı leke). */
  private static rng(d: Date) {
    const M = (1n << 64n) - 1n;
    let s = (BigInt(Math.max(1, Math.floor(d.getTime() / 86400e3))) * 0x9e3779b97f4a7c15n) & M;
    return () => {
      s ^= s >> 12n;
      s ^= (s << 25n) & M;
      s ^= s >> 27n;
      return Number(((s * 2685821657736338717n) & M) >> 11n) / 2 ** 53;
    };
  }

  private renkler() {
    const css = getComputedStyle(document.documentElement);
    const hex = (v: string) => {
      const n = parseInt(css.getPropertyValue(v).trim().slice(1), 16);
      return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
    };
    return { ink: hex("--vurgu"), sage: hex("--taze") };
  }

  private blot(g: CanvasRenderingContext2D, cx: number, cy: number, harf: number, day: Date, rk: { ink: number[]; sage: number[] }) {
    const l = T.leke(harf);
    if (!l) return;
    const rand = MurekkepIzi.rng(day);
    const f = rand() * 0.6;
    const col = rk.ink.map((v, k) => Math.round(v + (rk.sage[k] - v) * f)).join(",");
    const r = l.radius;
    // Üst üste binen üç yumuşak damla + soluk kenar: suluboya gibi.
    for (let k = 0; k < 3; k++) {
      const rr = r * (0.7 + rand() * 0.45);
      const dx = (rand() - 0.5) * r * 0.6,
        dy = (rand() - 0.5) * r * 0.5;
      g.fillStyle = `rgba(${col},${l.alpha * 0.42})`;
      g.beginPath();
      g.ellipse(cx + dx, cy + dy, rr, rr * 0.9, 0, 0, Math.PI * 2);
      g.fill();
    }
    g.strokeStyle = `rgba(${col},${l.alpha * 0.35})`;
    g.lineWidth = 0.6;
    g.beginPath();
    g.ellipse(cx, cy, r, r * 0.88, 0, 0, Math.PI * 2);
    g.stroke();
  }

  private hazirla(c: HTMLCanvasElement): [CanvasRenderingContext2D, number, number] | null {
    const dpr = window.devicePixelRatio || 1;
    const w = c.clientWidth,
      h = c.clientHeight;
    if (!w || !h) return null;
    c.width = Math.round(w * dpr);
    c.height = Math.round(h * dpr);
    const g = c.getContext("2d")!;
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    g.clearRect(0, 0, w, h);
    return [g, w, h];
  }

  draw() {
    const h = this.hazirla(this.gecmis);
    if (!h) return;
    const [g, w, hh] = h;
    const rk = this.renkler();
    const pad = 18,
      step = (w - 2 * pad) / (MurekkepIzi.gunSayisi - 1);
    const ds = this.days;
    ds.forEach((d, i) => {
      if (i < ds.length - 1) this.blot(g, pad + step * i, hh / 2 + 2, this.counts[MurekkepIzi.key(d)] ?? 0, d, rk);
    });
    this.bugun.style.left = `${pad + step * (ds.length - 1) - 11}px`;
    this.drawToday(true);
  }

  private drawToday(force: boolean) {
    const d = this.days[MurekkepIzi.gunSayisi - 1];
    const harf = (this.counts[MurekkepIzi.key(d)] ?? 0) + this.liveToday;
    const bucket = Math.floor(harf / 40);
    if (!force && bucket === this.lastBucket) return;
    this.lastBucket = bucket;
    const h = this.hazirla(this.bugun);
    if (!h) return;
    this.blot(h[0], 11, 11, harf, d, this.renkler());
  }
}

// MARK: - Ritüeller

export class Rituel {
  askedTomorrow = false;
  private esikAcik = false;
  private esikEtiket: HTMLElement | null = null;
  private esikSonu: (() => void) | null = null;
  // Zil ve yaprak
  private lastYol: string | null = null;
  private bellLine = -1;
  private pages = new Map<string, number>();
  private dimmed: { yol: string; end: number } | null = null;
  private readonly yaprakEtiket = el("div", "yaprak-etiket");
  // Vakit ışığı
  private ton: T.Ton = T.tonYok;
  private vakitJeton = 0;
  // Mürekkep izi
  readonly murekkep = new MurekkepIzi();
  private durum: Kayitlar | null = null;

  constructor(private d: Denetci) {}

  async kur() {
    this.d.sayfa.append(this.yaprakEtiket);
    this.d.kenar.kok.append(this.murekkep.kok);
    Ayar.dinle((k) => {
      if (k.startsWith("ozellik.")) this.featureChanged(k.slice(8) as Ozellik);
      if (k === "daktilo") this.refreshYaprak();
      if (k === "tema" || k === "otomatikAcik" || k === "otomatikKoyu") setTimeout(() => this.murekkep.draw(), 900);
    });
    this.durum = await jsonOku("durum.json");
    this.applyVakit(false);
    // Birkaç dakikalık adımda renk farkı gözle seçilmez.
    setInterval(() => this.applyVakit(false), 240_000);
    setInterval(() => acik("murekkepIzi") && void this.murekkep.reload(), 20 * 60_000);
    this.showMurekkep(acik("murekkepIzi"));
    window.addEventListener("resize", () => acik("murekkepIzi") && this.murekkep.draw());
  }

  private featureChanged(f: Ozellik) {
    switch (f) {
      case "esik":
        if (!acik(f)) this.endThreshold();
        break;
      case "temmet":
        this.d.yenidenBicimle();
        void this.d.kenariYenile();
        break;
      case "yaprak":
        this.refreshYaprak();
        break;
      case "vakitIsigi":
        this.applyVakit(true, 9);
        break;
      case "murekkepIzi":
        this.showMurekkep(acik(f));
        break;
    }
  }

  // MARK: Yazarken (zil, yaprak, mürekkep nefesi)

  /** Yazarın her değişikliğinde (denetci.ts çağırır); `delta`: yazarın eklediği − sildiği. */
  textChanged(delta: number) {
    const s = this.d.current;
    if (!s) return;
    const ns = this.d.view.state.doc.toString();
    const len = ns.length;
    if (s.yol !== this.lastYol) {
      this.lastYol = s.yol;
      this.bellLine = -1;
    }
    if (delta > 0 && acik("murekkepIzi")) this.murekkep.typed(delta);
    this.refreshYaprak();
    if (!this.d.typewriter || delta <= 0 || delta > 2 || len === 0) return;
    const last = ns.charCodeAt(len - 1);
    if (acik("sayoZili")) this.ring(last);
    if (acik("yaprak") && (last === 10 || last === 32)) this.countPage(s, ns);
  }

  /** Satır sonuna ~6 harf kala zil (satır başına bir kez), Enter'da şaryo. */
  private ring(last: number) {
    if (last === 10) {
      this.bellLine = -1;
      Zil.carriage();
      return;
    }
    // Düzen yalnızca ölçüm evresinde okunabilir (güncelleme sırasında değil).
    const v = this.d.view;
    v.requestMeasure({
      read: () => {
        const k = v.coordsAtPos(v.state.doc.length);
        const icerik = v.contentDOM.getBoundingClientRect();
        const sag = icerik.right - parseFloat(getComputedStyle(v.contentDOM).paddingRight || "0");
        return k ? { kalan: (sag - k.right) / Math.max(4, v.defaultCharacterWidth), satir: Math.round(k.top + v.scrollDOM.scrollTop) } : null;
      },
      write: (m) => {
        if (m && m.kalan <= 6 && m.satir !== this.bellLine) {
          this.bellLine = m.satir;
          Zil.bell();
        }
      },
    });
  }

  // MARK: Yaprak

  static wordsPerLeaf = 250;

  private countPage(s: Oturum, ns: string) {
    const page = Math.floor(T.kelimeSayisi(ns) / Rituel.wordsPerLeaf) + 1;
    const old = this.pages.get(s.yol);
    this.pages.set(s.yol, page);
    if (old !== undefined && page > old) this.turnLeaf(s, ns, page);
  }

  /** Yeni yaprak: kâğıt yumuşakça kayar, eski yazı biraz söner, köşede "3. yaprak" belirip kaybolur. */
  private turnLeaf(s: Oturum, ns: string, page: number) {
    const v = this.d.view;
    const start = this.d.korunanSon(ns);
    const end = ns.length;
    if (end <= start) return;
    this.d.editorKap.classList.add("yaprak-bosluk");
    const blok = v.lineBlockAt(Math.max(0, end - 1));
    v.requestMeasure({
      read: () => blok.top,
      write: (ust) => v.scrollDOM.scrollTo({ top: Math.max(0, ust + v.documentPadding.top - 70), behavior: "smooth" }),
    });
    // Önceki yapraklar zaten sönük; yalnızca biten yaprak söner.
    const from = this.dimmed?.yol === s.yol ? Math.min(this.dimmed.end, end) : start;
    this.dimmed = { yol: s.yol, end };
    v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-yaprak-yeni" }) });
    v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-yaprak" }) });
    const ekle = [];
    if (from > start) ekle.push({ from: start, to: from, sinif: "cm-yaprak" });
    ekle.push({ from, to: end, sinif: "cm-yaprak-yeni" });
    v.dispatch({ effects: boyaEkle.of(ekle) });
    this.yaprakEtiket.textContent = L("%d. yaprak", page);
    this.yaprakEtiket.classList.add("gorunur");
    setTimeout(() => this.yaprakEtiket.classList.remove("gorunur"), 3600);
  }

  /** İleri mod ya da Yaprak kapandıysa, ya da yazı değiştiyse sönükleştirmeyi ve boşluğu kaldır. */
  refreshYaprak() {
    const active = acik("yaprak") && this.d.typewriter;
    const v = this.d.view;
    if (!v) return;
    const baskaYazi = this.dimmed && this.dimmed.yol !== this.d.current?.yol;
    if (this.dimmed && (!active || baskaYazi)) {
      this.dimmed = null;
      v.dispatch({ effects: [boyaTemizle.of({ sinif: "cm-yaprak" }), boyaTemizle.of({ sinif: "cm-yaprak-yeni" })] });
      if (!baskaYazi) {
        const r = { from: this.d.korunanSon(v.state.doc.toString()), to: v.state.doc.length };
        if (r.to > r.from) {
          v.dispatch({ effects: boyaEkle.of([{ ...r, sinif: "cm-yaprak-don" }]) });
          setTimeout(() => v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-yaprak-don" }) }), 1100);
        }
      }
    }
    if (!active) this.d.editorKap.classList.remove("yaprak-bosluk");
  }

  // MARK: Vakit ışığı

  private targetTon(): T.Ton {
    if (!acik("vakitIsigi")) return T.tonYok;
    const now = new Date();
    const k = T.konum(Ayar.num("enlem"), Ayar.num("boylam"));
    return T.VakitIsigi.ton(now.getTime(), T.vakitler(now, k.lat, k.lon));
  }

  /** Kâğıdın tonu: birkaç dakikada bir yeniden hesaplanır, uzun ve sezilmez bir geçişle. */
  applyVakit(animated: boolean, duration = 30) {
    const target = this.targetTon();
    const from = this.ton;
    const my = ++this.vakitJeton;
    const ayni = from.amount === target.amount && from.r === target.r && from.g === target.g && from.b === target.b;
    if (!animated || ayni) return this.setTon(target);
    const t0 = performance.now();
    const adim = () => {
      if (this.vakitJeton !== my) return;
      const t = Math.min(1, (performance.now() - t0) / (duration * 1000));
      this.setTon(T.tonKaristir(from, target, t));
      if (t < 1) setTimeout(adim, 250); // saniyede birkaç kez yeter
    };
    adim();
  }

  private setTon(t: T.Ton) {
    this.ton = t;
    vakitTonunuAyarla(t);
  }

  // MARK: Mürekkep izi

  private showMurekkep(on: boolean) {
    document.documentElement.classList.toggle("murekkep-acik", on);
    if (on) void this.murekkep.reload();
  }

  // MARK: Kayıtlar (.yazi/yarin.json, .yazi/durum.json)

  async saveTomorrow(text: string, ad: string) {
    const o = await jsonOku("yarin.json");
    o[ad] = { metin: text, tarih: new Date().toISOString().replace(/\.\d{3}Z$/, "Z") };
    await jsonYaz(o, "yarin.json");
  }

  /** Son birkaç gün içinde bırakılmış "yarın" satırı. */
  async tomorrowLine(ad: string, days = 4): Promise<string | null> {
    const e = (await jsonOku("yarin.json"))[ad];
    const t = e?.metin;
    const d = e?.tarih ? Date.parse(e.tarih) : NaN;
    if (!t || isNaN(d) || Date.now() - d >= days * 86400e3) return null;
    return t;
  }

  async markFinished(ad: string) {
    const o = this.durum ?? (await jsonOku("durum.json"));
    o[ad] = { durum: "bitti", tarih: new Date().toISOString().replace(/\.\d{3}Z$/, "Z") };
    this.durum = o;
    await jsonYaz(o, "durum.json");
  }

  /** Kenar çubuğunda biten yazının yanında küçük, soluk bir işaret. */
  bitti(ad: string): boolean {
    return acik("temmet") && this.durum?.[ad]?.durum === "bitti";
  }

  // MARK: Yarın için tek satır

  /** Çıkışta sorulacaksa soruyu gösterir; cevap gelince (ya da beklemeden) çözülür. */
  askTomorrow(): Promise<void> | null {
    const s = this.d.current;
    if (!acik("yarinSatiri") || this.askedTomorrow || !s || document.visibilityState !== "visible") return null;
    if (this.d.metin(s) === s.acilisMetni) return null;
    this.askedTomorrow = true;
    this.endThreshold();
    void this.d.flushSave(s);
    this.d.card.hide();
    const ad = s.ad;
    return new Promise((coz) => {
      const kart = el("div", "kart yarin-kart");
      const soru = el("div", "yarin-soru", L("Yarın nereden devam edeceksin?"));
      const alan = el("input", "yarin-alan");
      alan.type = "text";
      alan.spellcheck = false;
      kart.append(soru, alan);
      this.d.sayfa.append(kart);
      requestAnimationFrame(() => kart.classList.add("gorunur"));
      const acilis = Date.now();
      let bitti = false;
      let idle: ReturnType<typeof setTimeout> | null = null;
      const finish = (t: string) => {
        if (bitti) return;
        bitti = true;
        if (idle) clearTimeout(idle);
        kart.classList.remove("gorunur");
        setTimeout(async () => {
          kart.remove();
          const m = t.trim();
          if (m) await this.saveTomorrow(m, ad);
          coz();
        }, 700);
      };
      // Bekletmez: bir süre dokunulmazsa yazılan (ya da boş) kabul edilir, kapanış sürer.
      const armIdle = () => {
        if (idle) clearTimeout(idle);
        const kalan = Math.max(1, 120 - (Date.now() - acilis) / 1000);
        idle = setTimeout(() => finish(alan.value), Math.min(20, kalan) * 1000);
      };
      alan.addEventListener("input", armIdle);
      alan.addEventListener("keydown", (e) => {
        if (e.key === "Enter") {
          e.preventDefault();
          finish(alan.value);
        } else if (e.key === "Escape") {
          e.preventDefault();
          e.stopPropagation();
          finish("");
        }
      });
      setTimeout(() => alan.focus(), 50);
      armIdle();
    });
  }

  // MARK: Eşik (açılış ritüeli)

  async startThreshold() {
    const s = this.d.current;
    if (!acik("esik") || this.esikAcik || !s) return;
    const text = this.d.metin(s);
    const bEnd = this.d.korunanSon(text);
    // Yeni ya da boş yazıda eşik yok.
    if (bEnd === 0 || !/\p{L}/u.test(T.govde(text))) return;
    const line = (await this.tomorrowLine(s.ad)) ?? T.sonCumle(text);
    this.esikAcik = true;
    const kap = this.d.editorKap;
    kap.classList.add("esik");
    this.d.view.scrollDOM.scrollTop = 0;
    // İlk tuş yutulmaz: olay yoluna devam eder, ritüel yalnızca çekilir.
    const bitir = () => this.endThreshold();
    for (const t of ["keydown", "mousedown", "wheel"]) window.addEventListener(t, bitir, { capture: true, once: true });
    this.esikSonu = () => {
      for (const t of ["keydown", "mousedown", "wheel"]) window.removeEventListener(t, bitir, { capture: true });
    };
    if (line) {
      const bism = this.d.view.contentDOM.querySelector(".cm-bismillah") as HTMLElement | null;
      const r = bism?.getBoundingClientRect();
      const sayfa = this.d.sayfa.getBoundingClientRect();
      const l = el("div", "esik-satiri", line);
      l.style.top = `${(r ? r.bottom - sayfa.top : 160) + 34}px`;
      this.d.sayfa.append(l);
      this.esikEtiket = l;
      setTimeout(() => this.esikAcik && l.classList.add("gorunur"), 1600);
    }
    setTimeout(() => this.endThreshold(), 8500);
  }

  /** Ritüel çekilir: bismillah yerinde kalır, yazı yavaşça belirir. */
  endThreshold() {
    if (!this.esikAcik) return;
    this.esikAcik = false;
    this.esikSonu?.();
    this.esikSonu = null;
    const l = this.esikEtiket;
    this.esikEtiket = null;
    if (l) {
      l.classList.remove("gorunur");
      setTimeout(() => l.remove(), 1400);
    }
    this.d.editorKap.classList.add("esik-bitis");
    this.d.editorKap.classList.remove("esik");
    setTimeout(() => this.d.editorKap.classList.remove("esik-bitis"), 1500);
    if (this.d.typewriter) this.d.imleciSonaKoy();
  }

  // MARK: Temmet

  async finishPiece() {
    const s = this.d.current;
    if (!acik("temmet") || !s) return;
    this.endThreshold();
    this.d.card.hide();
    const v = this.d.view;
    let ns = v.state.doc.toString();
    const old = T.temmetAraligi(ns);
    if (old) {
      const evet = await sor(L("Bu yazının zaten bir temmet satırı var."), L("Bugünün tarihi ve güncel kelime sayısıyla yenilensin mi?"), L("Yenile"));
      if (!evet) return;
      const before = ns;
      v.dispatch(icIslem({ changes: { from: old.loc, to: son(old) } }));
      ns = v.state.doc.toString();
      if (s.baseline === before) s.baseline = ns;
    }
    const words = T.kelimeSayisi(ns);
    const line = T.temmetSatiri(new Date(), words, undefined, paketAcik("dini"), temmetBicimi());
    const lead = ns.length === 0 || ns.endsWith("\n") ? "" : "\n";
    const insert = lead + line + "\n";
    const before = ns;
    const at = ns.length;
    v.dispatch(icIslem({ changes: { from: at, insert }, selection: EditorSelection.cursor(at + insert.length), scrollIntoView: true }));
    // Temmet satırı Claude'a gitmez: yazı zaten bakılmışsa "son bakılan hâl"e de eklenir.
    if (s.baseline === before) s.baseline = v.state.doc.toString();
    // Satır soluk mürekkeple yavaşça belirir.
    const from = at + lead.length;
    v.dispatch({ effects: boyaEkle.of([{ from, to: from + line.length, sinif: "cm-temmet-beliren" }]) });
    setTimeout(() => v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-temmet-beliren" }) }), 2000);
    await this.d.flushSave(s);
    Depo.commit("temmet");
    await this.markFinished(s.ad);
    void this.d.kenariYenile();
    this.d.status.show(L("temmet"), 3);
  }
}
