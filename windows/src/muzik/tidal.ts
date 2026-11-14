// MuzikTidal.swift karşılığı: TidalCycles'ın küçük bir yorumlayıcısı. Müzik Tidal koduyla yazılır:
//   d1 $ n "k7" # s "pad" # legato 1.15 # gain 0.55
//   d2 $ every 4 rev $ sometimesBy 0.2 (ply 2) $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"  -- enerji 0
// Saf mantık; mac ile birebir (tests/esdeger/muzik).
import { bit, coz, karistir, olaylar, oturum, siraliBas, swiftDouble, tabanBol, u64 } from "./desen.ts";

export interface Kontrol {
  n?: number;
  akor?: string;
  s?: string;
  gain?: number;
  pan?: number;
  legato?: number;
  octave?: number;
  delay?: number;
}
const alanlar = ["n", "gain", "pan", "legato", "octave", "delay"] as const;

/** Sağdakinin değerleri soldakini ezer (Tidal'ın # işleci). */
export function ustune(a: Kontrol, o: Kontrol): Kontrol {
  const r: Kontrol = { ...a };
  for (const k of [...alanlar, "akor", "s"] as const) if (o[k] !== undefined) (r as Record<string, unknown>)[k] = o[k];
  return r;
}

/** Sayısal alanları topla (|+). Akor ve ses adı soldan kalır. */
export function topla(a: Kontrol, o: Kontrol, isaret: number): Kontrol {
  const r: Kontrol = {};
  for (const k of alanlar) {
    const b = o[k];
    const v = b !== undefined ? (a[k] ?? 0) + isaret * b : a[k];
    if (v !== undefined) r[k] = v;
  }
  const akor = a.akor ?? o.akor,
    s = a.s ?? o.s;
  if (akor !== undefined) r.akor = akor;
  if (s !== undefined) r.s = s;
  return r;
}

export interface TOlay {
  bas: number;
  sure: number;
  k: Kontrol;
}

const mod = (a: number, n: number) => ((a % n) + n) % n;

/** Bir desen: döngü numarası → o döngüde başlayan olaylar. */
export class Pat {
  constructor(readonly sorgu: (c: number) => TOlay[]) {}

  static readonly sessiz = new Pat(() => []);
  static sabit(k: Kontrol) {
    return new Pat(() => [{ bas: 0, sure: 1, k }]);
  }

  /** Mini-notasyondan; her atom `cevir` ile denetime dönüşür (dönüşmeyen atlanır). */
  static mini(s: string, cevir: (a: string) => Kontrol | null): Pat {
    const d = coz(s);
    return new Pat((c) => {
      const out: TOlay[] = [];
      for (const o of olaylar(d, c)) {
        const k = cevir(o.deger);
        if (k) out.push({ bas: o.bas, sure: o.sure, k });
      }
      return out;
    });
  }

  /** Mutlak zaman ölçekle: k > 1 hızlı, k < 1 yavaş. */
  hizli(k: number): Pat {
    if (!(k > 0) || !Number.isFinite(k)) return Pat.sessiz;
    if (k === 1) return this;
    return new Pat((c) => {
      const a = c * k,
        b = (c + 1) * k;
      const out: TOlay[] = [];
      let sc = Math.floor(a);
      while (sc < b - 1e-9) {
        for (const o of this.sorgu(sc)) {
          const t = sc + o.bas;
          if (t >= a - 1e-9 && t < b - 1e-9) out.push({ bas: Math.max(0, (t - a) / k), sure: o.sure / k, k: o.k });
        }
        sc++;
        if (sc - Math.floor(a) > 64) break;
      }
      return out;
    });
  }

  /** İleri kaydır (t ~> p). */
  kaydir(t: number): Pat {
    if (!Number.isFinite(t)) return Pat.sessiz;
    if (t === 0) return this;
    return new Pat((c) => {
      const out: TOlay[] = [];
      const a = c - t,
        b = a + 1;
      let sc = Math.floor(a);
      while (sc < b - 1e-9) {
        for (const o of this.sorgu(sc)) {
          const u = sc + o.bas;
          if (u >= a - 1e-9 && u < b - 1e-9) out.push({ bas: Math.max(0, u - a), sure: o.sure, k: o.k });
        }
        sc++;
      }
      return out;
    });
  }

  ters(): Pat {
    return new Pat((c) => siraliBas(this.sorgu(c).map((o) => ({ bas: Math.max(0, 1 - o.bas - o.sure), sure: o.sure, k: o.k }))));
  }

  ply(n: number): Pat {
    if (n <= 1) return this;
    return new Pat((c) => this.sorgu(c).flatMap((o) => Array.from({ length: n }, (_, i) => ({ bas: o.bas + (i * o.sure) / n, sure: o.sure / n, k: o.k }))));
  }

  birlestir(q: Pat, f: (a: Kontrol, b: Kontrol) => Kontrol): Pat {
    return new Pat((c) => {
      const qs = q.sorgu(c);
      const out: TOlay[] = [];
      for (const o of this.sorgu(c)) {
        const e = qs.find((x) => o.bas >= x.bas - 1e-9 && o.bas < x.bas + x.sure - 1e-9);
        if (e) out.push({ bas: o.bas, sure: o.sure, k: f(o.k, e.k) });
      }
      return out;
    });
  }

  /** Olay başına belirlenimli zar (oturum tohumu + döngü + başlangıç + tuz). */
  static zar(c: number, bas: number, tuz: bigint): number {
    const h = karistir(karistir(oturum.deger ^ tuz, bit(c)), u64(BigInt(Math.trunc(bas * 1_000_003))));
    return Number(h % 1_000_000n) / 1_000_000;
  }

  /** Olayların p kadarını g'den, kalanını kendisinden al. */
  secerek(p: number, g: Pat, tuz: bigint): Pat {
    return new Pat((c) => {
      const a = this.sorgu(c).filter((o) => Pat.zar(c, o.bas, tuz) >= p);
      const b = g.sorgu(c).filter((o) => Pat.zar(c, o.bas, tuz) < p);
      return siraliBas([...a, ...b]);
    });
  }

  seyrelt(p: number, tuz: bigint): Pat {
    return new Pat((c) => this.sorgu(c).filter((o) => Pat.zar(c, o.bas, tuz ^ 0xde6n) >= p));
  }

  static yigin(ps: Pat[]): Pat {
    return new Pat((c) => siraliBas(ps.flatMap((p) => p.sorgu(c))));
  }

  /** Her döngüde sıradaki (slowcat). */
  static sira(ps: Pat[]): Pat {
    if (!ps.length) return Pat.sessiz;
    return new Pat((c) => ps[mod(c, ps.length)].sorgu(tabanBol(c, ps.length)));
  }
}

// MARK: - Değerler ve yorumlayıcı

export class TidalHata extends Error {}

type Fn = (x: TDeger) => TDeger;
export type TDeger = { t: "sayi"; v: number } | { t: "yazi"; v: string } | { t: "desen"; v: Pat } | { t: "fn"; v: Fn } | { t: "liste"; v: TDeger[] };

const sayiD = (v: number): TDeger => ({ t: "sayi", v });
const desenD = (v: Pat): TDeger => ({ t: "desen", v });
const fnD = (v: Fn): TDeger => ({ t: "fn", v });

function sayiOl(x: TDeger): number {
  if (x.t === "sayi") return x.v;
  if (x.t === "yazi") {
    const v = swiftDouble(x.v);
    if (v !== null) return v;
  }
  throw new TidalHata("sayı bekleniyordu");
}

function desenOl(x: TDeger): Pat {
  switch (x.t) {
    case "desen":
      return x.v;
    case "yazi":
      return Pat.mini(x.v, (a) => nKontrol(a) ?? { s: a });
    case "sayi":
      return Pat.sabit({ n: x.v });
    case "liste":
      return Pat.yigin(x.v.map(desenOl));
    case "fn":
      throw new TidalHata("desen yerine fonksiyon");
  }
}

function fnOl(x: TDeger): Fn {
  if (x.t === "fn") return x.v;
  throw new TidalHata("fonksiyon bekleniyordu");
}
const cagir = (f: TDeger, x: TDeger) => fnOl(f)(x);

/** "0", "-2", "3.5", "k7" → n denetimi. */
export function nKontrol(s: string): Kontrol | null {
  const x = swiftDouble(s);
  if (x !== null) return { n: x };
  if (s.startsWith("k") || s.startsWith("c'")) {
    const i = s.indexOf("'");
    const parca = i < 0 ? [s] : [s.slice(0, i), s.slice(i + 1)];
    const ust = parca.length > 1 ? (swiftDouble(parca[1]) ?? 0) : 0;
    if (!["k", "k7", "k9", "k6", "k4"].includes(parca[0])) return null;
    return { n: ust, akor: parca[0] };
  }
  return null;
}

const f1 = (g: (a: TDeger) => TDeger) => fnD(g);
const f2 = (g: (a: TDeger, b: TDeger) => TDeger) => fnD((a) => fnD((b) => g(a, b)));
const f3 = (g: (a: TDeger, b: TDeger, c: TDeger) => TDeger) => fnD((a) => fnD((b) => fnD((c) => g(a, b, c))));
const pd = (g: (p: Pat) => Pat) => f1((x) => desenD(g(desenOl(x))));
const fp = (f: TDeger) => (p: Pat) => desenOl(cagir(f, desenD(p)));

/** Sayısal denetim: sayı ya da mini-notasyon dizesi. */
function denetim(yaz: (x: number) => Kontrol): TDeger {
  return f1((v) => {
    switch (v.t) {
      case "sayi":
        return desenD(Pat.sabit(yaz(v.v)));
      case "yazi":
        return desenD(
          Pat.mini(v.v, (a) => {
            const x = swiftDouble(a);
            return x === null ? null : yaz(x);
          }),
        );
      case "desen":
        return v;
      default:
        throw new TidalHata("denetim değeri");
    }
  });
}

let tuzSayac = 0n;
const tuz = () => (tuzSayac = u64(tuzSayac + 0x9e37n));
/** Sınama için: tuz sayacını sıfırla (mac'te her süreç sıfırdan başlar). */
export const tuzuSifirla = () => (tuzSayac = 0n);

function yerlesikler(): Record<string, TDeger> {
  const y: Record<string, TDeger> = {};
  const nf = f1((v) => {
    switch (v.t) {
      case "sayi":
        return desenD(Pat.sabit({ n: v.v }));
      case "yazi":
        return desenD(Pat.mini(v.v, nKontrol));
      case "desen":
        return v;
      default:
        throw new TidalHata("n değeri");
    }
  });
  y.n = nf;
  y.note = nf;
  const sf = f1((v) => {
    if (v.t !== "yazi") throw new TidalHata("s bir dize ister");
    return desenD(Pat.mini(v.v, (a) => ({ s: a })));
  });
  y.s = sf;
  y.sound = sf;
  y.gain = denetim((x) => ({ gain: x }));
  y.pan = denetim((x) => ({ pan: x }));
  y.legato = denetim((x) => ({ legato: x }));
  y.octave = denetim((x) => ({ octave: x }));
  y.delay = denetim((x) => ({ delay: x }));
  y.room = y.delay;

  y.silence = desenD(Pat.sessiz);
  y.id = f1((x) => x);
  y.rev = pd((p) => p.ters());
  y.palindrome = pd((p) => {
    const r = p.ters();
    return new Pat((c) => (c % 2 === 0 ? p : r).sorgu(c));
  });
  y.fast = f2((k, p) => desenD(desenOl(p).hizli(sayiOl(k))));
  y.density = y.fast;
  y.hurry = y.fast;
  y.slow = f2((k, p) => {
    const x = sayiOl(k);
    return desenD(desenOl(p).hizli(x === 0 ? 0 : 1 / x));
  });
  y.ply = f2((k, p) => desenD(desenOl(p).ply(Math.trunc(sayiOl(k)))));
  y.iter = f2((k, p) => {
    const n = Math.max(1, Math.trunc(sayiOl(k))),
      q = desenOl(p);
    const parcalar = Array.from({ length: n }, (_, i) => q.kaydir(-i / n));
    return desenD(new Pat((c) => parcalar[mod(c, n)].sorgu(c)));
  });
  y.degradeBy = f2((a, p) => {
    const t = tuz();
    return desenD(desenOl(p).seyrelt(sayiOl(a), t));
  });
  y.degrade = pd((p) => p.seyrelt(0.5, tuz()));
  y.sometimesBy = f3((a, f, p) => {
    const t = tuz(),
      q = desenOl(p);
    return desenD(q.secerek(sayiOl(a), fp(f)(q), t));
  });
  for (const [ad, olas] of [["sometimes", 0.5], ["often", 0.75], ["rarely", 0.25], ["almostNever", 0.1], ["almostAlways", 0.9], ["always", 1], ["never", 0]] as const) {
    y[ad] = f2((f, p) => {
      const t = tuz(),
        q = desenOl(p);
      return desenD(q.secerek(olas, fp(f)(q), t));
    });
  }
  y.every = f3((n, f, p) => {
    const k = Math.max(1, Math.trunc(sayiOl(n))),
      q = desenOl(p),
      g = fp(f)(q);
    return desenD(new Pat((c) => (c % k === 0 ? g : q).sorgu(c)));
  });
  y.whenmod = fnD((a) =>
    fnD((b) =>
      fnD((f) =>
        fnD((p) => {
          const x = Math.max(1, Math.trunc(sayiOl(a))),
            z = Math.trunc(sayiOl(b));
          const q = desenOl(p),
            g = fp(f)(q);
          return desenD(new Pat((c) => (mod(c, x) >= z ? g : q).sorgu(c)));
        }),
      ),
    ),
  );
  y.off = f3((t, f, p) => {
    const q = desenOl(p);
    return desenD(Pat.yigin([q, fp(f)(q.kaydir(sayiOl(t)))]));
  });
  y.superimpose = f2((f, p) => {
    const q = desenOl(p);
    return desenD(Pat.yigin([q, fp(f)(q)]));
  });
  y.jux = f2((f, p) => {
    const q = desenOl(p);
    const sol = q.birlestir(Pat.sabit({ pan: 0.15 }), ustune);
    const sag = fp(f)(q).birlestir(Pat.sabit({ pan: 0.85 }), ustune);
    return desenD(Pat.yigin([sol, sag]));
  });
  y.chunk = f3((n, f, p) => {
    const k = Math.max(1, Math.trunc(sayiOl(n))),
      q = desenOl(p),
      g = fp(f)(q);
    return desenD(
      new Pat((c) => {
        const i = mod(c, k) / k,
          j = i + 1 / k;
        const ic = (o: TOlay) => o.bas >= i - 1e-9 && o.bas < j - 1e-9;
        return siraliBas([...q.sorgu(c).filter((o) => !ic(o)), ...g.sorgu(c).filter(ic)]);
      }),
    );
  });
  y.stack = f1((l) => (l.t === "liste" ? desenD(Pat.yigin(l.v.map(desenOl))) : desenD(desenOl(l))));
  y.cat = f1((l) => (l.t === "liste" ? desenD(Pat.sira(l.v.map(desenOl))) : desenD(desenOl(l))));
  y.slowcat = y.cat;
  y.fastcat = f1((l) => (l.t === "liste" ? desenD(Pat.sira(l.v.map(desenOl)).hizli(Math.max(1, l.v.length))) : desenD(desenOl(l))));
  return y;
}

// MARK: İşleçler

/** (öncelik, sağa bağlı) */
const oncelik: Record<string, [number, boolean]> = {
  $: [0, true], "#": [1, false], "|>": [1, false], "|<": [1, false],
  "~>": [5, false], "<~": [5, false],
  "+": [6, false], "-": [6, false], "|+": [6, false], "|-": [6, false], "|+|": [6, false], "+|": [6, false],
  "*": [7, false], "/": [7, false], ".": [9, true],
};

function islec(op: string, a: TDeger, b: TDeger): TDeger {
  switch (op) {
    case "$":
      return cagir(a, b);
    case ".": {
      const f = fnOl(a),
        g = fnOl(b);
      return fnD((x) => f(g(x)));
    }
    case "#":
    case "|>":
      return desenD(desenOl(a).birlestir(desenOl(b), ustune));
    case "|<":
      return desenD(desenOl(a).birlestir(desenOl(b), (x, y) => ustune(y, x)));
    case "~>":
    case "<~": {
      const isaret = op === "~>" ? 1 : -1;
      const p = desenOl(b);
      return desenD(p.kaydir(isaret * sayiOl(a)));
    }
    case "+":
    case "-":
    case "|+":
    case "|-":
    case "|+|":
    case "+|": {
      const isaret = op.includes("-") ? -1 : 1;
      if (a.t === "sayi" && b.t === "sayi") return sayiD(a.v + isaret * b.v);
      return desenD(desenOl(a).birlestir(desenOl(b), (x, y) => topla(x, y, isaret)));
    }
    case "*":
      if (a.t === "sayi" && b.t === "sayi") return sayiD(a.v * b.v);
      throw new TidalHata("* yalnızca sayılarda");
    case "/":
      if (a.t === "sayi" && b.t === "sayi" && b.v !== 0) return sayiD(a.v / b.v);
      throw new TidalHata("/ yalnızca sayılarda");
    default:
      throw new TidalHata(`bilinmeyen işleç ${op}`);
  }
}

// MARK: Ayrıştırıcı

type Simge = { t: "sayi"; v: number } | { t: "yazi"; v: string } | { t: "ad"; v: string } | { t: "islec"; v: string } | { t: "ac" } | { t: "kapa" } | { t: "kac" } | { t: "kkapa" } | { t: "virgul" };

const harfMi = (c: string) => /\p{L}/u.test(c);
const rakamMi = (c: string) => /\p{N}/u.test(c);
const islecHarf = new Set(["$", "#", "|", "+", "-", "*", "/", "~", ">", "<", "."]);

function simgeler(s: string): Simge[] {
  const c = [...s];
  let i = 0;
  const out: Simge[] = [];
  while (i < c.length) {
    const ch = c[i];
    if (/\s/u.test(ch)) {
      i++;
      continue;
    }
    if (ch === '"') {
      let j = i + 1;
      while (j < c.length && c[j] !== '"') j++;
      if (j >= c.length) throw new TidalHata("kapanmayan tırnak");
      out.push({ t: "yazi", v: c.slice(i + 1, j).join("") });
      i = j + 1;
      continue;
    }
    if (rakamMi(ch)) {
      let j = i;
      while (j < c.length && (rakamMi(c[j]) || (c[j] === "." && j + 1 < c.length && rakamMi(c[j + 1])))) j++;
      out.push({ t: "sayi", v: swiftDouble(c.slice(i, j).join("")) ?? 0 });
      i = j;
      continue;
    }
    if (harfMi(ch) || ch === "_") {
      let j = i;
      while (j < c.length && (harfMi(c[j]) || rakamMi(c[j]) || c[j] === "_" || c[j] === "'")) j++;
      out.push({ t: "ad", v: c.slice(i, j).join("") });
      i = j;
      continue;
    }
    const tek: Record<string, Simge> = { "(": { t: "ac" }, ")": { t: "kapa" }, "[": { t: "kac" }, "]": { t: "kkapa" }, ",": { t: "virgul" } };
    if (tek[ch]) {
      out.push(tek[ch]);
      i++;
      continue;
    }
    if (islecHarf.has(ch)) {
      let j = i;
      while (j < c.length && islecHarf.has(c[j])) j++;
      const op = c.slice(i, j).join("");
      if (!oncelik[op]) throw new TidalHata(`bilinmeyen işleç ${op}`);
      out.push({ t: "islec", v: op });
      i = j;
      continue;
    }
    throw new TidalHata(`beklenmeyen karakter ${ch}`);
  }
  return out;
}

class Ayristirici {
  i = 0;
  constructor(
    readonly s: Simge[],
    readonly ortam: Record<string, TDeger>,
  ) {}

  get bak(): Simge | undefined {
    return this.s[this.i];
  }
  get bakT(): string | undefined {
    return this.s[this.i]?.t;
  }
  private turu(k: number) {
    return this.s[k]?.t;
  }

  ifade(enAz = 0): TDeger {
    let sol = this.uygulama();
    for (;;) {
      const b = this.bak;
      if (b?.t !== "islec") break;
      const o = oncelik[b.v];
      if (!o || o[0] < enAz) break;
      if (this.turu(this.i + 1) === "kapa") break;
      this.i++;
      const r = this.ifade(o[1] ? o[0] : o[0] + 1);
      sol = islec(b.v, sol, r);
    }
    return sol;
  }

  atomBaslar(x: Simge | undefined) {
    return !!x && ["sayi", "yazi", "ad", "ac", "kac"].includes(x.t);
  }

  uygulama(): TDeger {
    let f = this.atom();
    while (this.atomBaslar(this.bak)) {
      const a = this.atom();
      f = cagir(f, a);
    }
    return f;
  }

  atom(): TDeger {
    const t = this.bak;
    if (!t) throw new TidalHata("ifade yarım kaldı");
    this.i++;
    switch (t.t) {
      case "sayi":
        return sayiD(t.v);
      case "yazi":
        return { t: "yazi", v: t.v };
      case "ad": {
        const v = Object.hasOwn(this.ortam, t.v) ? this.ortam[t.v] : undefined;
        if (!v) throw new TidalHata(`bilinmeyen: ${t.v}`);
        return v;
      }
      case "kac": {
        const l: TDeger[] = [];
        if (this.bakT === "kkapa") {
          this.i++;
          return { t: "liste", v: [] };
        }
        for (;;) {
          l.push(this.ifade());
          if (this.bakT === "virgul") {
            this.i++;
            continue;
          }
          if (this.bakT !== "kkapa") throw new TidalHata("] bekleniyordu");
          this.i++;
          break;
        }
        return { t: "liste", v: l };
      }
      case "ac": {
        // Sağ kesit: (# gain 0.8), (|+ n 7), (0.25 ~>) — ya da eksi sayı (-0.25).
        const b = this.bak;
        if (b?.t === "islec") {
          this.i++;
          const sonraki = this.bak;
          if (b.v === "-" && sonraki?.t === "sayi" && this.turu(this.i + 1) === "kapa") {
            this.i += 2;
            return sayiD(-sonraki.v);
          }
          const r = this.ifade((oncelik[b.v]?.[0] ?? 0) + 1);
          if (this.bakT !== "kapa") throw new TidalHata(") bekleniyordu");
          this.i++;
          return fnD((x) => islec(b.v, x, r));
        }
        const e = this.ifade();
        const c = this.bak;
        if (c?.t === "islec" && this.turu(this.i + 1) === "kapa") {
          this.i += 2;
          return fnD((y) => islec(c.v, e, y));
        }
        if (this.bakT !== "kapa") throw new TidalHata(") bekleniyordu");
        this.i++;
        return e;
      }
      default:
        throw new TidalHata("beklenmeyen simge");
    }
  }
}

export function degerlendir(kod: string): Pat {
  const a = new Ayristirici(simgeler(kod), yerlesikler());
  const v = a.ifade();
  if (a.i !== a.s.length) throw new TidalHata("fazladan simge");
  return desenOl(v);
}

// MARK: Program

export interface Satir {
  ad: string;
  kod: string;
  desen: Pat;
  /** Kapalı aralık [alt, üst]. */
  enerji: [number, number];
}

export interface TidalProgram {
  satirlar: Satir[];
  hatalar: string[];
}

/** Metni ayrıştır. Hatalı satır atlanır (hata listesine yazılır), gerisi çalar. */
export function programCoz(metin: string): TidalProgram {
  const p: TidalProgram = { satirlar: [], hatalar: [] };
  const bloklar: [string, string][] = [];
  for (const ham of metin.split(/\r\n|[\n\r\u2028\u2029\u0085\u000b\u000c]/)) {
    const t = ham.replace(/^[ \t]+|[ \t]+$/g, "");
    if (!t || t.startsWith("--") || t === "hush") continue;
    const m = /^d\d+\s*\$/.exec(t);
    if (m) {
      bloklar.push([m[0].slice(0, -1).replace(/^[ \t]+|[ \t]+$/g, ""), t.slice(m[0].length)]);
    } else if (bloklar.length && /^\s/.test(ham)) {
      bloklar[bloklar.length - 1][1] += " " + t;
    } else {
      p.hatalar.push(`dN $ ile başlamayan satır: ${[...t].slice(0, 40).join("")}`);
    }
  }
  for (const [ad, govde] of bloklar) {
    let kod = govde;
    let enerji: [number, number] = [0, 1];
    const r = kod.indexOf("--");
    if (r >= 0) {
      const yorum = kod.slice(r + 2).toLowerCase();
      kod = kod.slice(0, r);
      const m = /enerji\s*[0-9.]+(\s*-\s*[0-9.]+)?/.exec(yorum);
      if (m) {
        const sayilar = m[0]
          .split(/[^0-9.]+/)
          .filter(Boolean)
          .map(swiftDouble)
          .filter((x): x is number => x !== null);
        if (sayilar.length) {
          const a = sayilar[0];
          enerji = [a, sayilar.length > 1 ? Math.max(a, sayilar[1]) : 1];
        }
      }
    }
    try {
      const d = degerlendir(kod);
      p.satirlar.push({ ad, kod: govde.replace(/^[ \t]+|[ \t]+$/g, ""), desen: d, enerji });
    } catch (e) {
      p.hatalar.push(`${ad}: ${e instanceof Error ? e.message : String(e)}`);
    }
  }
  return p;
}

/** ClosedRange.contains */
export const enerjide = (r: [number, number], e: number) => e >= r[0] && e <= r[1];
