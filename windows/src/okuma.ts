// ReadingLogic.swift karşılığı: okuma özelliklerinin saf mantığı (DOM yok; testlerle sınanır).
// Konumlar UTF-16 birimleriyle (NSString ile aynı).
import type { Aralik } from "./diff.ts";
import { isBismillahSatiri } from "./tema.ts";

const NOT_AC = 0x27e6; // ⟦
const NOT_KAPA = 0x27e7; // ⟧

/** Bismillah paragrafının bittiği yer. */
export function bodyStart(ns: string): number {
  if (!ns.length) return 0;
  let b = ns.indexOf("\n");
  b = b < 0 ? ns.length : b + 1;
  return isBismillahSatiri(ns.slice(0, b)) ? b : 0;
}

/** ⟦notlar⟧ çıkarılmış metin (açık not sona kadar sayılır). */
export function stripNotes(s: string): string {
  let out = "",
    depth = 0;
  for (const ch of s) {
    if (ch === "⟦") {
      depth++;
      continue;
    }
    if (ch === "⟧") {
      depth = Math.max(0, depth - 1);
      continue;
    }
    if (depth === 0) out += ch;
  }
  return out;
}

/** true = not içi. */
export function noteMask(ns: string): boolean[] {
  const mask: boolean[] = new Array(ns.length).fill(false);
  let inNote = false;
  for (let i = 0; i < ns.length; i++) {
    const c = ns.charCodeAt(i);
    if (c === NOT_AC) inNote = true;
    mask[i] = inNote;
    if (c === NOT_KAPA) inNote = false;
  }
  return mask;
}

// MARK: - Cümleler

export const isSentenceEnd = (c: number) => c === 46 || c === 33 || c === 63 || c === 0x2026;
export const isSpace = (c: number) => c === 32 || c === 9 || c === 10 || c === 13 || c === 0xa0 || c === 0x2028;
const kapanan = (d: number) => isSentenceEnd(d) || d === 34 || d === 39 || d === 41 || d === 0x201d || d === 0x2019 || d === 0xbb;

/** Bir paragrafın cümleleri (baştaki/sondaki boşluklar hariç). */
export function sentences(ns: string, para: Aralik): Aralik[] {
  const out: Aralik[] = [];
  let start = para.loc;
  const end = para.loc + para.len;
  let i = para.loc;
  let inNote = false;
  const push = (a: number, b: number) => {
    while (a < b && isSpace(ns.charCodeAt(a))) a++;
    while (b > a && isSpace(ns.charCodeAt(b - 1))) b--;
    if (b > a) out.push({ loc: a, len: b - a });
  };
  while (i < end) {
    const c = ns.charCodeAt(i);
    if (c === NOT_AC) inNote = true;
    else if (c === NOT_KAPA) inNote = false;
    if (!inNote && isSentenceEnd(c)) {
      let j = i + 1;
      while (j < end && kapanan(ns.charCodeAt(j))) j++;
      if (j >= end || isSpace(ns.charCodeAt(j))) {
        push(start, j);
        start = j;
        i = j;
        continue;
      }
    }
    i++;
  }
  push(start, end);
  return out;
}

const paragrafAyiraci = (c: number) => c === 10 || c === 13 || c === 0x2029 || c === 0x85;

/** Paragraflar (bismillah ve boşlar hariç), içerik aralığı olarak (ayıraç dahil değil). */
export function paragraphs(ns: string, from = 0): Aralik[] {
  const out: Aralik[] = [];
  const start = Math.max(from, bodyStart(ns));
  if (start >= ns.length) return [];
  let a = start;
  for (let i = start; i <= ns.length; i++) {
    if (i === ns.length || paragrafAyiraci(ns.charCodeAt(i))) {
      const r = { loc: a, len: i - a };
      if (stripNotes(ns.slice(a, i)).trim()) out.push(r);
      // \r\n tek ayıraç
      if (i < ns.length && ns.charCodeAt(i) === 13 && ns.charCodeAt(i + 1) === 10) i++;
      a = i + 1;
    }
  }
  return out;
}

// MARK: - İskelet

export interface OutlineItem {
  range: Aralik;
  first: string;
  words: number;
}

const harfVar = (s: string) => /[\p{L}\p{N}]/u.test(s);

export function wordCount(s: string): number {
  return s.split(/\s+/u).filter((w) => w && harfVar(w)).length;
}

export function outline(text: string, maxFirst = 140): OutlineItem[] {
  const out: OutlineItem[] = [];
  for (const p of paragraphs(text)) {
    const body = stripNotes(text.slice(p.loc, p.loc + p.len));
    const words = wordCount(body);
    if (words === 0) continue;
    let first = body;
    for (const s of sentences(text, p)) {
      const t = stripNotes(text.slice(s.loc, s.loc + s.len)).trim();
      if (t) {
        first = t;
        break;
      }
    }
    first = first.replaceAll("  ", " ");
    const harfler = [...first];
    if (harfler.length > maxFirst) first = harfler.slice(0, maxFirst - 1).join("").trim() + "…";
    out.push({ range: p, first, words });
  }
  return out;
}

// MARK: - Sesli okuma

/** `from` konumunun paragrafından başlayarak okunacak cümleler: [aralık, söylenecek metin]. */
export function speechQueue(text: string, from: number): [Aralik, string][] {
  const loc = Math.max(0, Math.min(from, text.length));
  let pStart = 0;
  if (text.length) {
    let a = Math.min(loc, Math.max(0, text.length - 1));
    while (a > 0 && text.charCodeAt(a - 1) !== 10) a--;
    pStart = a;
  }
  const out: [Aralik, string][] = [];
  for (const p of paragraphs(text, loc >= text.length ? text.length : pStart)) {
    for (const s of sentences(text, p)) {
      const spoken = stripNotes(text.slice(s.loc, s.loc + s.len))
        .split(/\s+/u)
        .filter(Boolean)
        .join(" ");
      if (harfVar(spoken)) out.push([s, spoken]);
    }
  }
  return out;
}

// MARK: - Yankı haritası

/** Türkçe harfleri sadeleştirir ve küçültür: "Işığı" → "isigi". */
export function fold(s: string): string {
  const tablo: Record<string, string> = { ç: "c", ğ: "g", ı: "i", î: "i", ö: "o", ş: "s", ü: "u", û: "u", â: "a" };
  let out = "";
  for (const ch of s.toLocaleLowerCase("tr")) out += tablo[ch] ?? ch;
  return out.replace(/̇/g, "");
}

export const stopwords = new Set([
  "acaba", "ancak", "artik", "aslinda", "bana", "bazen", "bazi", "belki", "ben", "beni", "benim",
  "bile", "bir", "biraz", "birlikte", "biri", "birsey", "bize", "biz", "bizim", "boyle", "bu",
  "buna", "bunu", "bunun", "bunlar", "bunlari", "burada", "cok", "cunku", "daha", "dahi", "diye",
  "gibi", "gore", "hangi", "hala", "hem", "hep", "hepsi", "her", "herkes", "hic", "icin", "ile",
  "ise", "iste", "kadar", "kendi", "kendini", "kendisi", "kim", "kimse", "neden", "nasil", "nerede",
  "niye", "olan", "olarak", "oldu", "oldugu", "olmak", "olur", "ona", "onu", "onun", "onlar",
  "orada", "oyle", "sana", "sanki", "seni", "senin", "sey", "seyi", "seyler", "simdi", "siz",
  "sonra", "sadece", "tum", "uzere", "yani", "yine", "zaten", "degil", "var", "yok", "ama",
  "fakat", "veya", "ya", "da", "de", "ki", "mi", "mu", "ne", "ve", "en", "pek", "bile", "once",
  "kez", "bir", "iki", "uc", "dort", "bes", "ilk", "son", "diger", "baska", "boylece", "ayni",
  "beri", "dogru", "karsi", "ait", "arasinda", "icinde", "uzerine", "zaman", "ister", "kendine",
  "olsun", "olsa", "olmus", "olacak", "olmadi", "oluyor", "geliyor", "diyor", "dedi", "etti",
  "etmek", "eden", "yapti", "bunlarin", "onlarin", "bizi", "sizi", "iken", "ayrica", "elbette",
]);

/** Kaba kök: sadeleştirilmiş ilk 5 harf; kısa ya da sık kelimelerde null. */
export function stem(word: string): string | null {
  const letters = [...fold(word)].filter((c) => /\p{L}/u.test(c)).join("");
  if ([...letters].length < 4 || stopwords.has(letters)) return null;
  return [...letters].slice(0, 5).join("");
}

let bolucu: Intl.Segmenter | null = null;
/** Kelimeler (Intl.Segmenter; mac: enumerateSubstrings .byWords). */
export function words(s: string, from: number): [string, Aralik][] {
  bolucu ??= new Intl.Segmenter("tr", { granularity: "word" });
  const out: [string, Aralik][] = [];
  for (const p of bolucu.segment(s.slice(from))) if (p.isWordLike) out.push([p.segment, { loc: from + p.index, len: p.segment.length }]);
  return out;
}

/** Kökü ~`pencere` karakter içinde tekrar eden kelimelerin aralıkları (bismillah ve notlar hariç). */
export function echoes(text: string, pencere = 300): Aralik[] {
  const start = bodyStart(text);
  if (start >= text.length) return [];
  const mask = noteMask(text);
  const last = new Map<string, Aralik>();
  const marked = new Set<number>();
  const out: Aralik[] = [];
  for (const [w, r] of words(text, start)) {
    if (mask[r.loc]) continue;
    const st = stem(w);
    if (!st) continue;
    const prev = last.get(st);
    if (prev && r.loc - (prev.loc + prev.len) <= pencere) {
      if (!marked.has(prev.loc)) {
        marked.add(prev.loc);
        out.push(prev);
      }
      if (!marked.has(r.loc)) {
        marked.add(r.loc);
        out.push(r);
      }
    }
    last.set(st, r);
  }
  return out.sort((a, b) => a.loc - b.loc);
}

// MARK: - Kesikler defteri

const aylar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
const iki = (n: number) => String(n).padStart(2, "0");

/** mac ile aynı biçim: "=== 14 Kasım 2026, 09.05 ===" (tarih hep Türkçe; dosya ortak). */
export function cutEntry(text: string, d: Date): string {
  return `=== ${d.getDate()} ${aylar[d.getMonth()]} ${d.getFullYear()}, ${iki(d.getHours())}.${iki(d.getMinutes())} ===\n${text}\n\n`;
}

/** Defter dosyasından kesikler (en yenisi başta): [tarih, metin]. */
export function parseCuts(file: string): [string, string][] {
  const out: [string, string][] = [];
  let date: string | null = null;
  let lines: string[] = [];
  const flush = () => {
    if (date !== null) {
      const t = lines.join("\n").trim();
      if (t) out.push([date, t]);
    }
    lines = [];
  };
  for (const line of file.split("\n")) {
    if (line.startsWith("=== ") && line.endsWith(" ===") && line.length > 8) {
      flush();
      date = line.slice(4, -4);
    } else lines.push(line);
  }
  flush();
  return out.reverse();
}
