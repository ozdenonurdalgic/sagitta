// Takvim.swift karşılığı: ritüellerin saf hesapları (tarih satırı, son cümle, kelime sayısı,
// güneş vakitleri, vakit ışığı tonu, mürekkep izi sayımı). DOM yok; eşdeğerlik sınamasına girer.
import { paragraphRange } from "./diff.ts";
import type { Aralik } from "./diff.ts";

export const aylar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
export const hicriAylar = ["Muharrem", "Safer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"];

/** Bir tarihin belirli bir saat dilimindeki gün/ay/yıl (takvim: "gregory" ya da "islamic-umalqura"). */
function parcalar(d: Date, tz: string | undefined, takvim: string): { gun: number; ay: number; yil: number } {
  const f = new Intl.DateTimeFormat("en-US-u-ca-" + takvim + "-nu-latn", { timeZone: tz, day: "numeric", month: "numeric", year: "numeric" });
  const p = Object.fromEntries(f.formatToParts(d).map((x) => [x.type, x.value]));
  return { gun: parseInt(p.day, 10), ay: parseInt(p.month, 10), yil: parseInt(p.year ?? p.relatedYear, 10) };
}

/** "12 Kasım 2026"; `ayOnce` ile "November 12, 2026". */
export function miladi(d: Date, tz?: string, ay: string[] = aylar, ayOnce = false): string {
  const c = parcalar(d, tz, "gregory");
  const adi = (ay.length === 12 ? ay : aylar)[c.ay - 1];
  return ayOnce ? `${adi} ${c.gun}, ${c.yil}` : `${c.gun} ${adi} ${c.yil}`;
}

/** "21 Cemaziyelevvel 1448" (Ümmü'l-Kurâ takvimi). */
export function hicri(d: Date, tz?: string, ay: string[] = hicriAylar): string {
  try {
    const c = parcalar(d, tz, "islamic-umalqura");
    if (!(c.ay >= 1 && c.ay <= 12) || !c.gun || !c.yil) return "";
    return `${c.gun} ${(ay.length === 12 ? ay : hicriAylar)[c.ay - 1]} ${c.yil}`;
  } catch {
    return "";
  }
}

/** 1234 → "1.234" (`ayrac` ile "1,234"). */
export function sayi(n: number, ayrac = "."): string {
  const s = String(n);
  let out = "";
  [...s].reverse().forEach((ch, i) => {
    if (i > 0 && i % 3 === 0) out += ayrac;
    out += ch;
  });
  return [...out].reverse().join("");
}

/** Bitiş satırındaki tarih ve sayının dil biçimi (varsayılan Türkçe). */
export interface TarihBicimi {
  aylar: string[];
  hicriAylar: string[];
  ayOnce: boolean;
  kelime: string;
  kelimeTekil?: string;
  binlik: string;
}
export const turkceBicim = (): TarihBicimi => ({ aylar, hicriAylar, ayOnce: false, kelime: "kelime", binlik: "." });

// MARK: - Temmet (bitiş) satırı

export const temmetOneki = "Temmet · ";
/** Dinî paket kapalıyken bitiş satırı "Son" ile başlar, hicri tarih yer almaz. */
export const sadeOnek = "Son · ";
export const onekler = [temmetOneki, sadeOnek];

/** Önekler belgede saklanır ve satırı tanıtır: hiçbir dilde çevrilmez. */
export function temmetSatiri(date: Date, words: number, tz?: string, dini = true, b: TarihBicimi = turkceBicim()): string {
  const parts = [miladi(date, tz, b.aylar, b.ayOnce)];
  const h = dini ? hicri(date, tz, b.hicriAylar) : "";
  if (h) parts.push(h);
  const kelime = words === 1 ? (b.kelimeTekil ?? b.kelime) : b.kelime;
  parts.push(`${sayi(words, b.binlik)} ${kelime}`);
  return (dini ? temmetOneki : sadeOnek) + parts.join(" · ");
}

export const isTemmet = (paragraf: string) => onekler.some((p) => paragraf.startsWith(p));

/** Metindeki (son) Temmet paragrafının aralığı, satır sonu dahil. */
export function temmetAraligi(ns: string): Aralik | null {
  let found: Aralik | null = null;
  for (const pfx of onekler) {
    let i = ns.indexOf(pfx);
    while (i >= 0) {
      if (i === 0 || ns.charCodeAt(i - 1) === 10) {
        const p = paragraphRange(ns, i);
        if (!found || p.loc > found.loc) found = p;
      }
      i = ns.indexOf(pfx, i + pfx.length);
    }
  }
  return found;
}

// MARK: - Metin

export const bismillahOneki = "بِسْمِ";

/** Bismillah, Temmet ve ⟦notlar⟧ dışındaki gövde. */
export function govde(text: string): string {
  let paras = text.split("\n");
  if (paras[0]?.startsWith(bismillahOneki)) paras = paras.slice(1);
  paras = paras.filter((p) => !isTemmet(p));
  let s = paras.join("\n");
  // Notlar (kapanmamış olan da) okunacak metin değil.
  for (let a = s.indexOf("⟦"); a >= 0; a = s.indexOf("⟦")) {
    const b = s.indexOf("⟧", a + 1);
    s = s.slice(0, a) + (b < 0 ? "" : s.slice(b + 1));
  }
  return s;
}

export function kelimeSayisi(text: string): number {
  return govde(text)
    .split(/\s+/u)
    .filter((w) => w && /[\p{L}\p{N}]/u.test(w)).length;
}

const bitirenler = new Set([".", "!", "?", "…", "\n"]);
const kapayanlar = new Set(['"', "'", "”", "’", ")", "»"]);
const bosluk = (c: string) => /\s/u.test(c);

/** Yazının son cümlesi: yarım kalan varsa o, yoksa son tamamlanan. Çok uzunsa sonu, "…" ile. */
export function sonCumle(text: string, limit = 160): string | null {
  // Swift Character dizisi gibi: birleşik harfler tek parça.
  const chars = [...new Intl.Segmenter("tr", { granularity: "grapheme" }).segment(govde(text))].map((x) => x.segment);
  let end = chars.length;
  while (end > 0 && bosluk(chars[end - 1])) end--;
  if (end === 0) return null;
  let tailEnd = end;
  while (tailEnd > 0 && (kapayanlar.has(chars[tailEnd - 1]) || (bitirenler.has(chars[tailEnd - 1]) && chars[tailEnd - 1] !== "\n"))) tailEnd--;
  let start = tailEnd;
  while (start > 0 && !bitirenler.has(chars[start - 1])) start--;
  let s = chars
    .slice(start, end)
    .join("")
    .split(" ")
    .filter((x) => x !== "")
    .join(" ")
    .trim();
  if (!/\p{L}/u.test(s)) return null;
  const g = [...new Intl.Segmenter("tr", { granularity: "grapheme" }).segment(s)].map((x) => x.segment);
  if (g.length > limit) {
    const cut = g.slice(g.length - limit).join("");
    const sp = cut.indexOf(" ");
    s = "…" + (sp >= 0 ? cut.slice(sp + 1) : cut);
  }
  return s;
}

// MARK: - Güneş ve vakitler

export interface Vakitler {
  imsak: number;
  gunes: number;
  ogle: number;
  ikindi: number;
  aksam: number;
  yatsi: number;
  /** Yerel gece yarısı. Hepsi ms (Date.getTime). */
  gunBasi: number;
}

const rad = (d: number) => (d * Math.PI) / 180;
const deg = (r: number) => (r * 180) / Math.PI;
const fix = (a: number, b: number) => {
  const x = a % b;
  return x < 0 ? x + b : x;
};

/** Eğim (derece) ve zaman denklemi (saat), J2000'den gün sayısıyla. */
export function position(n: number): { decl: number; eqt: number } {
  const g = fix(357.529 + 0.98560028 * n, 360);
  const q = fix(280.459 + 0.98564736 * n, 360);
  const l = fix(q + 1.915 * Math.sin(rad(g)) + 0.02 * Math.sin(rad(2 * g)), 360);
  const e = 23.439 - 0.00000036 * n;
  const ra = fix(deg(Math.atan2(Math.cos(rad(e)) * Math.sin(rad(l)), Math.cos(rad(l)))) / 15, 24);
  const d = deg(Math.asin(Math.sin(rad(e)) * Math.sin(rad(l))));
  let eqt = q / 15 - ra;
  if (eqt > 12) eqt -= 24;
  if (eqt < -12) eqt += 24;
  return { decl: d, eqt };
}

/** Bir saat dilimindeki yerel gece yarısının anı (ms). */
function yerelGeceYarisi(y: number, m: number, d: number, tz?: string): number {
  // UTC gece yarısından başla, o dilimdeki farkı iki adımda düzelt (yaz saati geçişlerinde de doğru).
  const utc = Date.UTC(y, m - 1, d);
  const fark = (t: number) => {
    const f = new Intl.DateTimeFormat("en-US", { timeZone: tz, hourCycle: "h23", year: "numeric", month: "numeric", day: "numeric", hour: "numeric", minute: "numeric", second: "numeric" });
    const p = Object.fromEntries(f.formatToParts(new Date(t)).map((x) => [x.type, x.value]));
    return Date.UTC(+p.year, +p.month - 1, +p.day, +p.hour, +p.minute, +p.second) - t;
  };
  let t = utc - fark(utc);
  t = utc - fark(t);
  return t;
}

export function vakitler(date: Date, lat: number, lon: number, tz?: string): Vakitler {
  const c = parcalar(date, tz, "gregory");
  const base = Date.UTC(c.yil, c.ay - 1, c.gun); // o günün 00.00 UTC'si
  const gunBasi = yerelGeceYarisi(c.yil, c.ay, c.gun, tz);
  const n = base / 1000 / 86400 + 2440587.5 - 2451545.0 + 0.5 - lon / 360;
  const { decl, eqt } = position(n);
  const noon = 12 - lon / 15 - eqt; // UTC saati
  const arc = (alt: number) => {
    const v = (Math.sin(rad(alt)) - Math.sin(rad(decl)) * Math.sin(rad(lat))) / (Math.cos(rad(decl)) * Math.cos(rad(lat)));
    return deg(Math.acos(Math.min(1, Math.max(-1, v)))) / 15;
  };
  const asrAlt = deg(Math.atan(1 / (1 + Math.tan(rad(Math.abs(lat - decl))))));
  const at = (h: number) => base + h * 3600 * 1000;
  return {
    imsak: at(noon - arc(-18)),
    gunes: at(noon - arc(-0.833)),
    ogle: at(noon),
    ikindi: at(noon + arc(asrAlt)),
    aksam: at(noon + arc(-0.833)),
    yatsi: at(noon + arc(-17)),
    gunBasi,
  };
}

/** Konum: ayarlarda "enlem"/"boylam"; yoksa saat diliminden tahmin, enlem 41 (İstanbul). */
export function konum(enlem: number | null, boylam: number | null, tz = Intl.DateTimeFormat().resolvedOptions().timeZone): { lat: number; lon: number } {
  if (enlem !== null && boylam !== null) return { lat: enlem, lon: boylam };
  if (tz === "Europe/Istanbul") return { lat: enlem ?? 41.0, lon: boylam ?? 28.98 };
  // Standart saat farkı (yaz saati hariç): ocak ve temmuzun küçüğü.
  const y = new Date().getFullYear();
  const off = (m: number) => -new Date(y, m, 1).getTimezoneOffset();
  const std = Math.min(off(0), off(6));
  return { lat: enlem ?? 41.0, lon: boylam ?? (std / 60) * 15 };
}

// MARK: - Vakit ışığı

export interface Ton {
  r: number;
  g: number;
  b: number;
  amount: number;
}
const ton = (hex: number, amount: number): Ton => ({ r: ((hex >> 16) & 0xff) / 255, g: ((hex >> 8) & 0xff) / 255, b: (hex & 0xff) / 255, amount });
export const tonYok: Ton = ton(0, 0);

/** İki ton arası: renkler oranlarıyla ağırlıklı karışır. */
export function tonKaristir(a: Ton, b: Ton, t: number): Ton {
  const wa = a.amount * (1 - t),
    wb = b.amount * t;
  const amt = wa + wb;
  if (amt <= 0.000001) return tonYok;
  return { r: (a.r * wa + b.r * wb) / amt, g: (a.g * wa + b.g * wb) / amt, b: (a.b * wa + b.b * wb) / amt, amount: amt };
}

export const VakitIsigi = {
  seher: ton(0x8a8cc4, 0.07), // soluk lacivert / lavanta
  kusluk: ton(0xf0b48e, 0.06), // şeftali
  ogle: tonYok, // nötr
  ikindi: ton(0xe4cc86, 0.06), // saman
  aksam: ton(0xd39aa6, 0.07), // tozlu gül
  yatsi: ton(0x6f6294, 0.06), // loş menekşe
  gece: ton(0x5a5180, 0.08), // gece yarısından sonra biraz daha loş

  anchors(v: Vakitler): [number, Ton][] {
    const raw: [number, Ton][] = [
      [v.gunBasi, this.gece],
      [v.imsak, this.seher],
      [v.gunes + 45 * 60e3, this.kusluk],
      [v.ogle - 75 * 60e3, this.ogle],
      [v.ogle + 60 * 60e3, this.ogle],
      [v.ikindi + 20 * 60e3, this.ikindi],
      [v.aksam, this.aksam],
      [v.yatsi + 30 * 60e3, this.yatsi],
      [v.gunBasi + 24 * 3600e3, this.gece],
    ];
    // Sıra bozulursa (kutuplara yakın yaz geceleri) bozan çapayı at.
    const out: [number, Ton][] = [];
    for (const a of raw) if (!out.length || a[0] > out[out.length - 1][0]) out.push(a);
    return out;
  },

  ton(date: number, v: Vakitler): Ton {
    const a = this.anchors(v);
    if (!a.length) return tonYok;
    if (date <= a[0][0]) return a[0][1];
    if (date >= a[a.length - 1][0]) return a[a.length - 1][1];
    for (let i = 1; i < a.length; i++) {
      if (date <= a[i][0]) {
        const t0 = a[i - 1][0],
          t1 = a[i][0];
        const p = (date - t0) / (t1 - t0);
        return tonKaristir(a[i - 1][1], a[i][1], p * p * (3 - 2 * p));
      }
    }
    return a[a.length - 1][1];
  },
};

// MARK: - Mürekkep izi

/** `git log -p --unified=0 --format=gün:%ad --date=short` çıktısından gün → eklenen harf sayısı. */
export function murekkepSay(log: string): Record<string, number> {
  const out: Record<string, number> = {};
  let day: string | null = null;
  for (const line of log.split(/\r?\n|\r/)) {
    if (line.startsWith("gün:")) day = line.slice(4).trim();
    else if (day !== null && line.startsWith("+") && !line.startsWith("+++") && !line.startsWith("+" + bismillahOneki)) {
      let n = 0;
      for (const ch of line.slice(1)) if (/\p{L}/u.test(ch)) n++;
      if (n > 0) out[day] = (out[day] ?? 0) + n;
    }
  }
  return out;
}

/** Bir günün lekesi: 0 → yok; yoksa yarıçap (pt) ve saydamlık. ~3000 harf "dolu" sayılır. */
export function leke(harf: number): { radius: number; alpha: number } | null {
  if (harf <= 0) return null;
  const s = Math.min(1, Math.sqrt(harf / 3000));
  return { radius: 2.6 + 5.4 * s, alpha: 0.16 + 0.38 * s };
}
