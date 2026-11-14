// MuzikDuygu.swift karşılığı: müziğin ruh hâli. Otomatik modda son dakikada yazılandan yerel bir sözlükle
// tahmin edilir (isteğe bağlı: Claude haiku). Saf mantık; mac ile birebir (tests/esdeger/muzik).
import { L } from "../dil.ts";

export const duygular = ["sakin", "huzunlu", "umutlu", "coskulu", "gergin"] as const;
export type Duygu = (typeof duygular)[number];
export const duyguMu = (s: string | null): s is Duygu => !!s && (duygular as readonly string[]).includes(s);

/** Türkçe başlık (Çalan Kod'un durum satırı için; mac'teki Duygu.baslik). */
export const duyguBasligi: Record<Duygu, string> = { sakin: "Sakin", huzunlu: "Hüzünlü", umutlu: "Umutlu", coskulu: "Coşkulu", gergin: "Derin, gergin" };
/** Arayüz dilindeki ad. */
export function duyguAdi(d: Duygu): string {
  switch (d) {
    case "sakin": return L("Sakin");
    case "huzunlu": return L("Hüzünlü");
    case "umutlu": return L("Umutlu");
    case "coskulu": return L("Coşkulu");
    case "gergin": return L("Derin, gergin");
  }
}

/** Kelime kökleri (sadeleştirilmiş). Kelimenin başı köke uyarsa sayılır. */
export const sozluk: Record<Duygu, string[]> = {
  huzunlu: ["huzun", "uzgun", "uzul", "agla", "gozyas", "kayip", "kaybet", "olum", "oldu ", "vefat", "yalniz",
    "ozle", "hasret", "keder", "veda", "ayrilik", "ayril", "gitti", "karanlik", "soguk", "yorgun",
    "kirik", "kirgin", "pisman", "eksik", "bos ", "sessizce", "yitir", "matem", "aci ", "acili", "yas ",
    "garip", "gurbet", "sizla", "inle", "sold", "hazan", "son kez", "artik yok", "keske"],
  umutlu: ["umut", "yarin", "sabah", "gunes", "isik", "bahar", "cicek", "filiz", "basla", "yeni", "insallah",
    "dua", "sukur", "elhamdulillah", "rahmet", "sefkat", "sevgi", "sev", "tebessum", "guven", "inan",
    "kavus", "doga", "tohum", "sifa", "kurtul", "aydin", "safak", "nur ", "nurlu", "bereket", "hayir"],
  coskulu: ["mutlu", "sevin", "gul", "kahkaha", "cos", "dans", "sarki", "heyecan", "harika", "muhtesem",
    "kos", "ucu", "ucmak", "kutla", "bayram", "dugun", "zafer", "kazan", "eglen", "oyun", "hizli",
    "parla", "yasasin", "bravo", "super", "mukemmel", "neses", "nesel", "canli", "atesli"],
  sakin: ["sessiz", "huzur", "deniz", "ruzgar", "yavas", "dinlen", "sukun", "nefes", "agac", "bulut", "dere",
    "orman", "cay", "kahve", "kitap", "pencere", "yagmur", "kar ", "aksam", "sakin", "dingin", "durgun",
    "uyku", "ruya", "hafif", "ilik", "yumusak", "sukunet", "tefekkur", "zikir", "kuran", "namaz"],
  gergin: ["korku", "kork", "kaygi", "endise", "ofke", "kizgin", "kizdi", "sinir", "savas", "tehlike", "gergin",
    "kavga", "bagir", "panik", "kac", "titre", "zulum", "kan ", "kanli", "dusman", "tehdit", "felaket",
    "kriz", "baski", "ihanet", "yalan", "nefret", "isyan", "firtina", "deprem", "carpis", "gizem"],
};

/** Küçük harf, Türkçe harfler ASCII'ye; harf ve boşluk dışı karakterler boşluk. */
export function sadelestir(s: string): string {
  const tablo: Record<string, string> = { ç: "c", ğ: "g", ı: "i", i: "i", î: "i", ö: "o", ş: "s", ü: "u", û: "u", â: "a" };
  let out = "";
  // Swift Character = grafem kümesi: "i̇" (i + nokta) tek karakterdir ve ASCII değildir → boşluk.
  for (const { segment: ch } of grafem().segment(s.toLocaleLowerCase("tr-TR"))) {
    const t = tablo[ch];
    if (t) out += t;
    else out += /^[A-Za-z]$/.test(ch) ? ch : " ";
  }
  return out;
}
let _g: Intl.Segmenter | null = null;
const grafem = () => (_g ??= new Intl.Segmenter("tr", { granularity: "grapheme" }));

export function puanlar(metin: string): Partial<Record<Duygu, number>> {
  const u = " " + sadelestir(metin) + " ";
  const puan: Partial<Record<Duygu, number>> = {};
  const basla: number[] = [];
  for (let i = 1; i < u.length; i++) if (u[i] !== " " && u[i - 1] === " ") basla.push(i);
  for (const d of duygular) {
    let n = 0;
    for (const b of basla) {
      for (const k of sozluk[d]) {
        if (b + k.length <= u.length && u.startsWith(k, b)) {
          n++;
          break;
        }
      }
    }
    if (n > 0) puan[d] = n;
  }
  // Noktalama da bir ipucu: ünlemler coşku, üç nokta hüzün.
  const say = (c: string) => [...metin].filter((x) => x === c).length;
  const unlem = say("!");
  if (unlem >= 2) puan.coskulu = (puan.coskulu ?? 0) + Math.min(2, unlem / 2);
  const ucNokta = metin.split("...").length - 1 + say("…");
  if (ucNokta >= 2) puan.huzunlu = (puan.huzunlu ?? 0) + 1;
  return puan;
}

/** Metinden ruh hâli; yeterli işaret yoksa null (müzik olduğu gibi kalır). */
export function tahmin(metin: string): Duygu | null {
  const p = puanlar(metin);
  const girdiler = Object.entries(p) as [Duygu, number][];
  if (!girdiler.length) return null;
  const enCok = Math.max(...girdiler.map(([, v]) => v));
  if (enCok < 2) return null;
  // Berabere en yüksekler varsa karar verme.
  const enler = girdiler.filter(([, v]) => v === enCok);
  return enler.length > 1 ? null : enler[0][0];
}

/** Son dakikanın yazısı: zaman damgalı karakterler (saniye). Yazma hızı ve duygu buradan. */
export class YazmaIzi {
  olaylar: { t: number; ch: string }[] = [];
  readonly pencere = 60;

  ekle(s: string, t: number) {
    for (const { segment } of grafem().segment(s)) this.olaylar.push({ t, ch: segment });
    this.kirp(t);
  }

  sil(t: number) {
    this.olaylar.pop();
    this.kirp(t);
  }

  kirp(t: number) {
    const i = this.olaylar.findIndex((o) => o.t >= t - this.pencere);
    if (i < 0) this.olaylar = [];
    else if (i > 0) this.olaylar.splice(0, i);
  }

  /** Son dakikada dakikada karakter. */
  hiz(t: number): number {
    return (this.olaylar.filter((o) => o.t >= t - this.pencere).length * 60) / this.pencere;
  }

  get metin(): string {
    return this.olaylar.map((o) => o.ch).join("");
  }

  /** Yazma hızından enerji (0…1): ~20 kar/dk altı durgun, ~260 üstü dolu. */
  static enerji(hiz: number): number {
    return Math.max(0, Math.min(1, (hiz - 20) / 240));
  }
}
