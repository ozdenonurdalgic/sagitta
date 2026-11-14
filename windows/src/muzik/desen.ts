// MuzikDesen.swift karşılığı: TidalCycles'ın mini-notasyonuna benzeyen küçük desen dili.
//   "0 2 4 ~" dizi · "0 [2 4] 7" alt bölüm · "<0 3 5>" döngü başına sıradaki · "hh*4" "0/2" hız
//   "0!3 2" tekrar · "4?" "4?0.3" olasılık · "[0, 4, 7]" katman · "bd(3,8)" "bd(3,8,2)" öklid
//   "0@3 2" "0 _ _ 2" pay · "[0 | 2 | 4]" her döngü rastgele biri
// Saf mantık; mac ile birebir (tests/esdeger/muzik). 64 bitlik karıştırma BigInt ile.

export type Desen =
  | { t: "atom"; v: string }
  | { t: "sus" }
  | { t: "dizi"; c: Desen[] }
  | { t: "sira"; c: Desen[] }
  | { t: "yigin"; c: Desen[] }
  | { t: "hizli"; c: Desen; n: number }
  | { t: "yavas"; c: Desen; n: number }
  | { t: "belki"; c: Desen; p: number }
  | { t: "agirlikli"; c: Desen[]; w: number[] }
  | { t: "secim"; c: Desen[] };

export interface Olay {
  /** Döngü içindeki başlangıç ve süre (0…1). */
  bas: number;
  sure: number;
  deger: string;
}

const M64 = (1n << 64n) - 1n;
export const u64 = (x: bigint) => x & M64;
/** Int → UInt64(bitPattern:). */
export const bit = (n: number) => u64(BigInt(Math.trunc(n)));

export function karistir(a: bigint, b: bigint): bigint {
  let x = u64(a * 0x9e3779b97f4a7c15n) ^ u64(b + 0x632be59bd9b4e019n);
  x ^= x >> 30n;
  x = u64(x * 0xbf58476d1ce4e5b9n);
  x ^= x >> 27n;
  x = u64(x * 0x94d049bb133111ebn);
  return x ^ (x >> 31n);
}

/** Oturum tohumu: ? ve | her açılışta başka sonuç versin (aynı oturumda belirlenimli). */
export const oturum = { deger: 0n };

export const tabanBol = (a: number, b: number) => (a >= 0 ? Math.floor(a / b) : -Math.floor((-a + b - 1) / b));
const mod = (a: number, n: number) => ((a % n) + n) % n;

/** Öklid ritmi (Bjorklund eşdeğeri, Tidal ile aynı yerleşim). */
export function oklid(k0: number, n: number, r = 0): boolean[] {
  if (n <= 0) return [];
  const k = Math.max(0, Math.min(n, k0));
  let a: boolean[][] = Array.from({ length: k }, () => [true]);
  let b: boolean[][] = Array.from({ length: n - k }, () => [false]);
  while (b.length > 1) {
    const m = Math.min(a.length, b.length);
    const yeni = Array.from({ length: m }, (_, i) => [...a[i], ...b[i]]);
    const kalan = a.length > m ? a.slice(m) : b.slice(m);
    a = yeni;
    b = kalan;
  }
  const d = [...a, ...b].flat();
  const rr = mod(r, n);
  return [...d.slice(rr), ...d.slice(0, rr)];
}

/** Ayrıştır; hatalıysa sus (çalarken çökmesin). */
export function coz(s: string): Desen {
  return new Ayristirici([...s]).yigin(null);
}

/** `dongu` numaralı döngünün olayları, başlangıca göre sıralı. */
export function olaylar(d: Desen, dongu: number): Olay[] {
  const out: Olay[] = [];
  topla(d, dongu, 0, 1, 0n, out);
  return siraliBas(out);
}

/** Swift'in sorted(by:) kararlı değildir ama eşit başlangıçlarda sırayı korur gibi davranmaz; JS sort kararlı. */
export function siraliBas<T extends { bas: number }>(a: T[]): T[] {
  return a.sort((x, y) => x.bas - y.bas);
}

function topla(d: Desen, dongu: number, bas: number, sure: number, tohum: bigint, out: Olay[]) {
  switch (d.t) {
    case "atom":
      out.push({ bas, sure, deger: d.v });
      break;
    case "sus":
      break;
    case "dizi": {
      if (!d.c.length) return;
      const s = sure / d.c.length;
      d.c.forEach((c, i) => topla(c, dongu, bas + i * s, s, karistir(tohum, BigInt(i + 1)), out));
      break;
    }
    case "sira": {
      if (!d.c.length) return;
      const i = mod(dongu, d.c.length);
      topla(d.c[i], tabanBol(dongu, d.c.length), bas, sure, karistir(tohum, BigInt(i + 101)), out);
      break;
    }
    case "yigin":
      d.c.forEach((c, i) => topla(c, dongu, bas, sure, karistir(tohum, BigInt(i + 1001)), out));
      break;
    case "hizli": {
      if (d.n <= 0) return;
      const s = sure / d.n;
      for (let i = 0; i < d.n; i++) topla(d.c, dongu * d.n + i, bas + i * s, s, tohum, out);
      break;
    }
    case "yavas": {
      if (d.n <= 0) return;
      const parca = mod(dongu, d.n);
      const ic: Olay[] = [];
      topla(d.c, tabanBol(dongu, d.n), bas - parca * sure, sure * d.n, tohum, ic);
      const son = bas + sure;
      for (const o of ic) if (o.bas >= bas - 1e-9 && o.bas < son - 1e-9) out.push({ bas: o.bas, sure: Math.min(o.sure, son - o.bas), deger: o.deger });
      break;
    }
    case "agirlikli": {
      const top = d.w.reduce((a, b) => a + b, 0);
      if (!(top > 0)) return;
      let t = bas;
      d.c.forEach((c, i) => {
        const s = (sure * d.w[i]) / top;
        topla(c, dongu, t, s, karistir(tohum, BigInt(i + 1)), out);
        t += s;
      });
      break;
    }
    case "secim": {
      if (!d.c.length) return;
      const h = karistir(karistir(tohum, oturum.deger), u64(bit(dongu) + 0xc401n));
      topla(d.c[Number(h % BigInt(d.c.length))], dongu, bas, sure, tohum, out);
      break;
    }
    case "belki": {
      const h = karistir(karistir(tohum, oturum.deger), u64(bit(dongu) + 0x51edn));
      const r = Number(h % 10000n) / 10000;
      if (r < d.p) topla(d.c, dongu, bas, sure, tohum, out);
      break;
    }
  }
}

const harfMi = (c: string) => /\p{L}/u.test(c);
const rakamMi = (c: string) => /\p{N}/u.test(c);
const boslukMu = (c: string) => /\s/u.test(c);

class Ayristirici {
  i = 0;
  constructor(readonly c: string[]) {}

  bosluk() {
    while (this.i < this.c.length && boslukMu(this.c[this.i])) this.i++;
  }

  yigin(bitis: string | null): Desen {
    const parcalar = [this.dizi(bitis)];
    while (this.i < this.c.length && this.c[this.i] === ",") {
      this.i++;
      parcalar.push(this.dizi(bitis));
    }
    return parcalar.length === 1 ? parcalar[0] : { t: "yigin", c: parcalar };
  }

  dizi(bitis: string | null): Desen {
    const s = [this.tekDizi(bitis)];
    while (this.i < this.c.length && this.c[this.i] === "|") {
      this.i++;
      s.push(this.tekDizi(bitis));
    }
    return s.length === 1 ? s[0] : { t: "secim", c: s };
  }

  tekDizi(bitis: string | null): Desen {
    const c = this.c;
    const ogeler: Desen[] = [];
    const paylar: number[] = [];
    for (;;) {
      this.bosluk();
      if (this.i >= c.length) break;
      const ch = c[this.i];
      if (ch === "," || ch === "|" || ch === bitis || ch === "]" || ch === ">") break;
      if (ch === "_" && paylar.length) {
        this.i++;
        paylar[paylar.length - 1] += 1;
        continue;
      }
      let t = this.terim();
      if (!t) {
        this.i++;
        continue;
      }
      let tekrar = 1;
      let pay = 1;
      while (this.i < c.length) {
        const s = c[this.i];
        if (s === "*") {
          this.i++;
          t = { t: "hizli", c: t, n: Math.max(1, Math.trunc(this.sayi() ?? 1)) };
        } else if (s === "/") {
          this.i++;
          t = { t: "yavas", c: t, n: Math.max(1, Math.trunc(this.sayi() ?? 1)) };
        } else if (s === "?") {
          this.i++;
          t = { t: "belki", c: t, p: this.sayi() ?? 0.5 };
        } else if (s === "@") {
          this.i++;
          pay = Math.max(0.01, this.sayi() ?? 1);
        } else if (s === "(") {
          this.i++;
          const sayilar: number[] = [];
          while (this.i < c.length && c[this.i] !== ")") {
            this.bosluk();
            const neg = this.i < c.length && c[this.i] === "-";
            if (neg) this.i++;
            const v = this.sayi();
            if (v !== null) sayilar.push(neg ? -Math.trunc(v) : Math.trunc(v));
            else if (this.i < c.length && c[this.i] !== ")") this.i++;
            this.bosluk();
            if (this.i < c.length && c[this.i] === ",") this.i++;
          }
          if (this.i < c.length) this.i++;
          if (sayilar.length >= 2) {
            const tt: Desen = t;
            t = { t: "dizi", c: oklid(sayilar[0], sayilar[1], sayilar.length > 2 ? sayilar[2] : 0).map((x): Desen => (x ? tt : { t: "sus" })) };
          }
        } else if (s === "!") {
          this.i++;
          const n = this.sayi();
          if (n !== null) tekrar += Math.max(1, Math.trunc(n)) - 1;
          else tekrar += 1;
        } else break;
      }
      for (let k = 0; k < tekrar; k++) {
        ogeler.push(t);
        paylar.push(pay);
      }
    }
    if (ogeler.length === 1) return ogeler[0];
    if (paylar.some((p) => p !== 1)) return { t: "agirlikli", c: ogeler, w: paylar };
    return { t: "dizi", c: ogeler };
  }

  terim(): Desen | null {
    const c = this.c;
    const ch = c[this.i];
    if (ch === "[") {
      this.i++;
      const d = this.yigin("]");
      if (this.i < c.length && c[this.i] === "]") this.i++;
      return d;
    }
    if (ch === "<") {
      this.i++;
      const d = this.yigin(">");
      if (this.i < c.length && c[this.i] === ">") this.i++;
      return d.t === "dizi" ? { t: "sira", c: d.c } : { t: "sira", c: [d] };
    }
    if (ch === "~") {
      this.i++;
      return { t: "sus" };
    }
    let s = "";
    while (this.i < c.length && (harfMi(c[this.i]) || rakamMi(c[this.i]) || ".-#'".includes(c[this.i]))) s += c[this.i++];
    return s ? { t: "atom", v: s } : null;
  }

  sayi(): number | null {
    let s = "";
    while (this.i < this.c.length && (rakamMi(this.c[this.i]) || this.c[this.i] === ".")) s += this.c[this.i++];
    return swiftDouble(s);
  }
}

/** Swift'in Double(String) davranışı: boş ya da bozuksa nil. */
export function swiftDouble(s: string): number | null {
  if (!/^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(s) && !/^[+-]?(inf|infinity|nan)$/i.test(s)) return null;
  const v = Number(s);
  return Number.isNaN(v) && !/nan/i.test(s) ? null : v;
}
