// DerinOkumaMantik.swift karşılığı: Derin okuma (fn 3) için saf mantık; metnin hangi parçası ne kadar önde.
// Konumlar UTF-16 birimleriyle (NSString ile aynı). Sınama: tests/derin.test.ts (scripts/test/derin_test.swift'in eşi).
//
// Derinlik anlamdan gelir: şu anki cümle (İleri modda son cümle; serbest modda imlecin cümlesi) en önde,
// onun paragrafı biraz geride, eski paragraflar giderek daha geride, ⟦notlar⟧ metnin önünde ayrı katmanda.
// z: 0 ekran düzlemi, artı öne, eksi geriye.
import type { Aralik } from "./diff.ts";
import { bodyStart, sentences } from "./okuma.ts";

export type Tur = "metin" | "simdiki" | "not";
export interface Parca {
  range: Aralik;
  z: number;
  tur: Tur;
}

export const simdikiZ = 1.0;
export const paragrafZ = 0.45;
export const notZ = 1.35;
export const adim = 0.3;
export const enGeri = -0.75;

const son = (r: Aralik) => r.loc + r.len;
const NOT_AC = 0x27e6;
const NOT_KAPA = 0x27e7;
const paragrafAyiraci = (c: number) => c === 10 || c === 13 || c === 0x2029 || c === 0x85;

/** Paragraf derinliği: şu anki paragraf `paragrafZ`; her uzak paragraf `adim` kadar geride, en çok `enGeri`. */
export function paragrafDerinligi(uzaklik: number): number {
  return Math.max(enGeri, paragrafZ - adim * Math.abs(uzaklik));
}

/** Gösterilecek paragraflar: bismillahtan sonra, boş olmayan (yalnızca nottan oluşanlar dahil). */
export function paragraflar(ns: string): Aralik[] {
  const out: Aralik[] = [];
  const start = bodyStart(ns);
  if (start >= ns.length) return [];
  let a = start;
  for (let i = start; i <= ns.length; i++) {
    if (i === ns.length || paragrafAyiraci(ns.charCodeAt(i))) {
      if (ns.slice(a, i).trim()) out.push({ loc: a, len: i - a });
      if (i < ns.length && ns.charCodeAt(i) === 13 && ns.charCodeAt(i + 1) === 10) i++;
      a = i + 1;
    }
  }
  return out;
}

/** Paragraf içindeki kapalı ⟦notlar⟧. */
export function notlar(ns: string, p: Aralik): Aralik[] {
  const out: Aralik[] = [];
  let start: number | null = null;
  for (let i = p.loc; i < son(p); i++) {
    const c = ns.charCodeAt(i);
    if (c === NOT_AC) start = i;
    else if (c === NOT_KAPA && start !== null) {
      out.push({ loc: start, len: i + 1 - start });
      start = null;
    }
  }
  return out;
}

/** `p` aralığını taban derinlikte bırakır; `ustune` aralıkları (sonraki öncekinin üstüne yazar) kendi derinliğinde. */
export function bol(p: Aralik, z: number, ustune: [Aralik, number, Tur][]): Parca[] {
  if (p.len <= 0) return [];
  const zs = new Array<number>(p.len).fill(z);
  const ts = new Array<Tur>(p.len).fill("metin");
  for (const [r, zz, t] of ustune) {
    const a = Math.max(r.loc, p.loc),
      b = Math.min(son(r), son(p));
    for (let i = a; i < b; i++) {
      zs[i - p.loc] = zz;
      ts[i - p.loc] = t;
    }
  }
  const out: Parca[] = [];
  let s = 0;
  for (let i = 1; i <= p.len; i++) {
    if (i === p.len || zs[i] !== zs[s] || ts[i] !== ts[s]) {
      out.push({ range: { loc: p.loc + s, len: i - s }, z: zs[s], tur: ts[s] });
      s = i;
    }
  }
  return out;
}

/** Metni derinlik parçalarına böler. `imlec`: şu anki cümleyi belirleyen konum (İleri modda metnin sonu). */
export function parcalar(ns: string, imlec: number): Parca[] {
  const paras = paragraflar(ns);
  if (!paras.length) return [];
  const loc = Math.min(Math.max(0, imlec), ns.length);
  let cur = paras.length - 1;
  for (let i = 0; i < paras.length; i++) {
    const p = paras[i];
    if (loc < p.loc) {
      cur = Math.max(0, i - 1);
      break;
    }
    if (loc <= son(p)) {
      cur = i;
      break;
    }
  }
  const sents = sentences(ns, paras[cur]);
  let simdiki: Aralik | undefined;
  for (const s of sents) if (s.loc <= loc) simdiki = s;
  if (!simdiki) simdiki = sents[0];

  const out: Parca[] = [];
  paras.forEach((p, i) => {
    const kesik: [Aralik, number, Tur][] = [];
    if (i === cur && simdiki) kesik.push([simdiki, simdikiZ, "simdiki"]);
    for (const n of notlar(ns, p)) kesik.push([n, notZ, "not"]);
    out.push(...bol(p, paragrafDerinligi(i - cur), kesik));
  });
  return out;
}

/** Claude'un düzelttiği kelimenin öne çıkışı: `t` saniyede 0 → 1 → 0 (0,35 sn'de tepe, ~2,5 sn'de oturur). */
export function sicrama(t: number): number {
  if (t <= 0) return 0;
  if (t < 0.35) {
    const u = t / 0.35;
    return u * u * (3 - 2 * u);
  }
  const u = (t - 0.35) / 2.2;
  if (u >= 1) return 0;
  return 1 - u * u * (3 - 2 * u);
}

/** Sıçrayan aralıkları parçalara ekler: kesişen yer `dz` kadar öne çıkar. Parçalar bölünür; sıra korunur. */
export function sicrat(ps: Parca[], pops: { range: Aralik; dz: number }[]): Parca[] {
  const pp = pops.filter((q) => q.dz !== 0 && q.range.len > 0);
  if (!pp.length) return ps;
  const out: Parca[] = [];
  for (const p of ps) {
    const cuts = new Set([p.range.loc, son(p.range)]);
    for (const q of pp)
      for (const c of [q.range.loc, son(q.range)]) if (c > p.range.loc && c < son(p.range)) cuts.add(c);
    const sorted = [...cuts].sort((a, b) => a - b);
    for (let k = 0; k + 1 < sorted.length; k++) {
      const a = sorted[k],
        b = sorted[k + 1];
      const dzs = pp.filter((q) => q.range.loc <= a && b <= son(q.range)).map((q) => q.dz);
      const dz = dzs.length ? Math.max(...dzs) : 0;
      out.push({ range: { loc: a, len: b - a }, z: p.z + dz, tur: p.tur });
    }
  }
  return out;
}

/** Şaşı bakış için yatay kayma: öndeki parça iki kopyada birbirinden uzaklaşır (solda sola, sağda sağa). */
export function kayma(z: number, birim: number, sag: boolean): number {
  return ((sag ? 1 : -1) * z * birim) / 2;
}
