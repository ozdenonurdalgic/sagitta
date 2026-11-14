// MuzikUretici.swift karşılığı: üretken besteci. Aynı duygu her seferinde tanınır kalır ama müzik tekrarlamaz.
// Bölüm (8 ya da 16 ölçü): akor dizisi, motif, katman çeşitleri, arpej şekli. Ezgi dört ölçülük cümleler:
// motif → çeşitleme → karşıtlık → kapanış. Çıktı Tidal kodudur. Saf mantık; mac ile birebir: Zar, Swift'in
// SplitMix64'ü ve Double/Int.random(using:) algoritmalarının aynısıdır (tests/esdeger/muzik).
import { u64 } from "./desen.ts";
import type { TidalProgram } from "./tidal.ts";

const M64 = 1n << 64n;

/** Küçük, hızlı, tohumlanabilir rastgele sayı üreteci (SplitMix64; Swift'teki Zar). */
export class Zar {
  constructor(public durum: bigint) {}
  next(): bigint {
    this.durum = u64(this.durum + 0x9e3779b97f4a7c15n);
    let z = this.durum;
    z = u64((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n);
    z = u64((z ^ (z >> 27n)) * 0x94d049bb133111ebn);
    return z ^ (z >> 31n);
  }
  /** Swift: next(upperBound:) (Lemire, yanlılıksız). */
  ust(upper: bigint): bigint {
    let m = this.next() * upper;
    if (m % M64 < upper) {
      const t = (M64 - upper) % upper;
      while (m % M64 < t) m = this.next() * upper;
    }
    return m / M64;
  }
  /** Swift: Int.random(in: a..<b, using:) */
  tam(a: number, b: number): number {
    return a + Number(this.ust(BigInt(b - a)));
  }
  /** Swift: Double.random(in: a..<b, using:) */
  kesir(a = 0, b = 1): number {
    for (;;) {
      const r = Number(this.next() & ((1n << 53n) - 1n)) * 2 ** -53;
      const v = (b - a) * r + a;
      if (v !== b) return v;
    }
  }
  /** Swift: Double.random(in: a...b, using:) */
  kapali(a: number, b: number): number {
    if (b === a) return a;
    const max = 1n << 53n;
    const r = this.ust(max + 1n);
    if (r === max) return b;
    return (b - a) * (Number(r) * 2 ** -53) + a;
  }
  olasilik(p: number): boolean {
    return this.kesir() < p;
  }
  sec<T>(a: readonly T[]): T {
    return a[this.tam(0, a.length)];
  }
}

/** 64 bitlik rastgele tohum. */
export const yeniTohum = () => BigInt.asUintN(64, (BigInt(Math.floor(Math.random() * 2 ** 32)) << 32n) | BigInt(Math.floor(Math.random() * 2 ** 32))) || 1n;

/** Bir motif: 8 sekizlik adım, her biri akor kökünden gam derecesi ya da sus (null). */
export type Motif = (number | null)[];

/** Akor sesleri (kökten derece): güçlü zamanlarda bunlara çekilir. */
const akorSesleri = [0, 2, 4, 7, 9];
const ritimler = ["x.xx.x..", "x..x..x.", "x.x.x...", "..x.xx.x", "x...x.x.", "xx.x..x.", "x..xx...", ".x.x.xx.", "x.x..xx.", "x....x.x"];

export function motif(z: Zar, aralik: [number, number] = [-2, 9]): Motif {
  const r = [...z.sec(ritimler)];
  let d = z.sec([0, 2, 4, 4, 7]);
  const m: Motif = [];
  r.forEach((c, i) => {
    if (c !== "x") {
      m.push(null);
      return;
    }
    if (m.length) {
      d += z.sec([-2, -1, -1, 1, 1, 2, 2, 3, -3, 0]);
      if (i % 4 === 0 && !akorSesleri.includes(d)) d = akorSesleri.reduce((en, x) => (Math.abs(x - d) < Math.abs(en - d) ? x : en));
    }
    d = Math.min(aralik[1], Math.max(aralik[0], d));
    m.push(d);
  });
  return m;
}

/** Cümlenin p. ölçüsü (0…3) için ezgi deseni. */
export function olcu(m: Motif, p: number, enerji: number, z: Zar): string {
  let a = [...m];
  switch (p % 4) {
    case 0:
      break;
    case 1:
      switch (z.tam(0, 3)) {
        case 0:
          a = a.map((x) => (x === null ? null : x + 2));
          break;
        case 1: {
          let d = a.find((x) => x !== null) ?? 0;
          for (let i = 4; i < 8; i++)
            if (a[i] !== null) {
              d += z.sec([-1, 1, 2, -2]);
              a[i] = Math.max(-2, Math.min(9, d));
            }
          break;
        }
        default: {
          const ilk = a.find((x) => x !== null) ?? 0;
          a = a.map((x) => (x === null ? null : Math.max(-2, Math.min(9, 2 * ilk - x))));
        }
      }
      break;
    case 2: {
      const y = motif(z);
      const ilk = a.find((x) => x !== null);
      const i = y.findIndex((x) => x !== null);
      if (ilk !== undefined && ilk !== null && i >= 0) y[i] = ilk;
      a = y;
      break;
    }
    default:
      for (let i = 4; i < 8; i++) a[i] = null;
      a[4] = z.olasilik(0.7) ? 0 : 2;
  }
  const parca: string[] = [];
  for (let i = 0; i < 8; i++) {
    const v = a[i];
    if (v === null) {
      parca.push("~");
      continue;
    }
    if (i % 2 === 1 && enerji < 0.3 && z.olasilik(0.45)) {
      parca.push("~");
      continue;
    }
    if (enerji > 0.55 && i < 7 && a[i + 1] === null && z.olasilik(0.35 * enerji)) parca.push(`[${v} ${v + z.sec([-1, 1])}]`);
    else parca.push(`${v}`);
  }
  return parca.join(" ");
}

/** Arpej şekli: akor seslerinden 8 adım. */
export function arpej(z: Zar): string {
  const sesler = z.sec([[0, 2, 4, 7], [0, 4, 7, 9], [0, 2, 4, 6], [-3, 0, 2, 4], [0, 4, 6, 9]]);
  let sekil: number[];
  switch (z.tam(0, 4)) {
    case 0: sekil = [0, 1, 2, 3, 2, 1, 0, 1]; break;
    case 1: sekil = [0, 2, 1, 3, 0, 2, 1, 3]; break;
    case 2: sekil = [0, 1, 2, 3, 3, 2, 1, 0]; break;
    default: sekil = [0, 2, 3, 1, 2, 0, 3, 2];
  }
  return sekil.map((k, i) => {
    const v = `${sesler[k]}`;
    return i % 2 === 1 && z.olasilik(0.25) ? v + "?" : v;
  }).join(" ");
}

/** Bir bölümün kararları. */
export interface Bolum {
  bas: number;
  uzunluk: number;
  ilerleyis: number[];
  transpoz: number;
  bpm: number;
  program: TidalProgram;
  kaynak: string;
}

/** Ruh hâlinin malzemesi: canlı kodlayıcı her bölümde bunlardan Tidal kodu yazar. */
export interface Palet {
  ezgiSes: string[];
  ezgiOktav: number;
  ezgiLegato?: number;
  arpejSes: string[];
  arpejOktav: number;
  arpejEnerji?: number;
  padAkor: string[];
  padOktav: number;
  bas: string[];
  basEnerji?: number;
  eslik?: string[];
  ritim?: string[][];
  ezgiDonusum: string[];
  oklidHh?: boolean;
}

const f = (x: number) => x.toFixed(2);

/** Bölümün Tidal programı. `yerel`: dışarıdan önerilen ezgi satırı (gövde). */
export function program(p: Palet, uzunluk: number, z: Zar, yerel: string | null): string {
  const satir: string[] = [];
  satir.push(`d1 $ n "${z.sec(p.padAkor)}" # s "pad" # octave ${p.padOktav} # legato 1.15 # gain 0.5`);
  const ses = z.sec(p.ezgiSes);
  let m = motif(z);
  const olculer: string[] = [];
  for (let c = 0; c < 2; c++) {
    if (c === 1 && z.olasilik(0.5)) m = m.map((x) => (x === null ? null : x + z.sec([0, 2, -2])));
    for (let k = 0; k < 4; k++) olculer.push("[" + olcu(m, k, 0.5, z) + "]");
  }
  const govde = `n "<${olculer.join(" ")}>" # s "${ses}" # octave ${p.ezgiOktav}` + ` # legato ${f(p.ezgiLegato ?? 2)} # gain 0.55 # delay 0.25`;
  const ezgi = yerel ?? z.sec(p.ezgiDonusum) + govde;
  satir.push(`d2 $ ${ezgi}  -- enerji 0.3`);
  satir.push(`d3 $ degradeBy 0.4 $ ${govde}  -- enerji 0-0.3`);
  const a1 = arpej(z),
    a2 = z.olasilik(0.5) ? arpej(z) : a1;
  const arpSar = z.sec(["", "sometimesBy 0.2 (ply 2) $ ", "every 4 rev $ ", "rarely (0.125 ~>) $ "]);
  const arpSes = z.sec(p.arpejSes);
  satir.push(`d4 $ ${arpSar}n "<[${a1}] [${a2}]>" # s "${arpSes}" # octave ${p.arpejOktav}` + ` # legato 1.5 # gain 0.32 # pan ${f(0.3 + 0.4 * z.kapali(0, 1))} # delay 0.2  -- enerji ${f(p.arpejEnerji ?? 0.35)}`);
  if (p.eslik?.length) satir.push("d5 $ " + z.sec(p.eslik));
  satir.push(`d6 $ n "${z.sec(p.bas)}" # s "bas" # octave 3 # legato 0.9 # gain 0.45 # delay 0  -- enerji ${f(p.basEnerji ?? 0.5)}`);
  (p.ritim ?? []).forEach((grup, i) => {
    if (grup.length) satir.push(`d${7 + i} $ ` + z.sec(grup));
  });
  if (p.oklidHh) {
    const k = z.sec([3, 5, 5, 7]),
      r = z.tam(0, 4);
    satir.push(`d12 $ sometimesBy 0.25 (fast 2) $ s "hh(${k},8,${r})" # gain 0.35 # pan 0.7  -- enerji 0.7`);
  }
  void uzunluk;
  return satir.join("\n");
}
