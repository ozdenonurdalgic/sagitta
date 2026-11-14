// Mac sürümündeki Diff.swift'in birebir karşılığı. Bütün konumlar UTF-16 birimidir
// (JavaScript dizeleri de UTF-16 olduğundan NSString hesapları olduğu gibi taşındı).

/** Bir düzeltme: `from` → `to`. Metinde yerini bulmak için iki yanındaki küçük bağlamla
 * birlikte aranır; böylece 5 dakika içinde metin kaysa bile doğru yere uygulanır,
 * o kısım değiştiyse hiç dokunulmaz. */
export interface Change {
  before: string;
  from: string;
  to: string;
  after: string;
  /** Metinde beklenen yaklaşık konum (UTF-16). */
  hint: number;
  /** Aynı düzeltmenin ileri ve geri hâllerini eşleştirmek için. */
  id: number;
}

/** Bir aralık: [loc, loc+len). */
export interface Aralik {
  loc: number;
  len: number;
}

export const son = (r: Aralik) => r.loc + r.len;

export const contextLength = 14;

const kelimeHarfi = /[\p{L}\p{N}\p{M}]/u;

/** Metni kelime ve tek tek diğer karakterler olarak parçalar. */
export function tokenize(s: string): string[] {
  const out: string[] = [];
  let word = "";
  for (const ch of s) {
    if (kelimeHarfi.test(ch)) {
      word += ch;
    } else {
      if (word) {
        out.push(word);
        word = "";
      }
      out.push(ch);
    }
  }
  if (word) out.push(word);
  return out;
}

/** Değişen parça: o = eski metindeki, c = yeni metindeki UTF-16 aralığı [lo, hi). */
export interface Hunk {
  o: [number, number];
  c: [number, number];
}

type Blok = [[number, number], [number, number]];

/** LCS tablosu en fazla bu kadar hücre olsun. Daha büyükse cümle düzeyine inilir. */
export let maxCells = 2_000_000;
export function setMaxCells(n: number) {
  maxCells = n;
}

export const terminators = new Set([".", "!", "?", "…", "\n"].map((c) => c.charCodeAt(0)));

/** Kelime düzeyinde LCS ile farklı parçaları bulur. */
export function hunks(a: string, b: string): Hunk[] {
  const x = tokenize(a),
    y = tokenize(b);
  const ox = [0],
    oy = [0];
  for (const t of x) ox.push(ox[ox.length - 1] + t.length);
  for (const t of y) oy.push(oy[oy.length - 1] + t.length);
  return blocks(x, 0, x.length, y, 0, y.length, true).map(([i, j]) => ({
    o: [ox[i[0]], ox[i[1]]],
    c: [oy[j[0]], oy[j[1]]],
  }));
}

function blocks(x: string[], xs: number, xe: number, y: string[], ys: number, ye: number, coarse: boolean): Blok[] {
  let lx = xs,
    ly = ys;
  while (lx < xe && ly < ye && x[lx] === y[ly]) {
    lx++;
    ly++;
  }
  let hx = xe,
    hy = ye;
  while (hx > lx && hy > ly && x[hx - 1] === y[hy - 1]) {
    hx--;
    hy--;
  }
  const n = hx - lx,
    m = hy - ly;
  if (n === 0 && m === 0) return [];
  if (n === 0 || m === 0) return [[[lx, hx], [ly, hy]]];
  if (n * m <= maxCells) return lcs(x, lx, hx, y, ly, hy);
  if (!coarse) return [[[lx, hx], [ly, hy]]];

  // Cümle düzeyi: önce cümleleri eşleştir, değişenlerin içine ayrıca bak.
  const sx = sentences(x, lx, hx),
    sy = sentences(y, ly, hy);
  if (!(sx.length > 1 || sy.length > 1) || sx.length * sy.length > maxCells) return [[[lx, hx], [ly, hy]]];
  const kx = sx.map(([a, b]) => x.slice(a, b).join("")),
    ky = sy.map(([a, b]) => y.slice(a, b).join(""));
  const out: Blok[] = [];
  for (const [si, sj] of lcs(kx, 0, kx.length, ky, 0, ky.length)) {
    const siEmpty = si[0] === si[1],
      sjEmpty = sj[0] === sj[1];
    if (siEmpty || sjEmpty) {
      const a = siEmpty ? (si[0] < sx.length ? sx[si[0]][0] : hx) : sx[si[0]][0];
      const b = siEmpty ? a : sx[si[1] - 1][1];
      const c = sjEmpty ? (sj[0] < sy.length ? sy[sj[0]][0] : hy) : sy[sj[0]][0];
      const d = sjEmpty ? c : sy[sj[1] - 1][1];
      out.push(...blocks(x, a, b, y, c, d, false));
      continue;
    }
    const k = Math.min(si[1] - si[0], sj[1] - sj[0]);
    for (let q = 0; q < k; q++) {
      const a = sx[si[0] + q][0];
      const b = q === k - 1 ? sx[si[1] - 1][1] : sx[si[0] + q][1];
      const c = sy[sj[0] + q][0];
      const d = q === k - 1 ? sy[sj[1] - 1][1] : sy[sj[0] + q][1];
      out.push(...blocks(x, a, b, y, c, d, false));
    }
  }
  return out;
}

function tekSonlandirici(t: string) {
  return t.length === 1 && terminators.has(t.charCodeAt(0));
}

/** Jetonları cümlelere böler (sonlandırıcılar cümleye dahil). */
function sentences(t: string[], s0: number, e: number): [number, number][] {
  const out: [number, number][] = [];
  let s = s0,
    i = s0;
  while (i < e) {
    if (tekSonlandirici(t[i])) {
      let j = i + 1;
      while (j < e && tekSonlandirici(t[j])) j++;
      out.push([s, j]);
      s = j;
      i = j;
    } else i++;
  }
  if (s < e) out.push([s, e]);
  return out;
}

/** Klasik LCS; eşleşmeyen ardışık parçalar tek blok olur. Dönen indeksler asıl dizinin indeksleridir. */
function lcs<T>(x: T[], bx: number, xe: number, y: T[], by: number, ye: number): Blok[] {
  const n = xe - bx,
    m = ye - by,
    w = m + 1;
  const dp = new Int32Array((n + 1) * w);
  for (let i = n - 1; i >= 0; i--) {
    for (let j = m - 1; j >= 0; j--) {
      dp[i * w + j] = x[bx + i] === y[by + j] ? dp[(i + 1) * w + j + 1] + 1 : Math.max(dp[(i + 1) * w + j], dp[i * w + j + 1]);
    }
  }
  const out: Blok[] = [];
  let i = 0,
    j = 0;
  let cur: Blok | null = null;
  const flush = () => {
    if (cur) {
      out.push([
        [cur[0][0] + bx, cur[0][1] + bx],
        [cur[1][0] + by, cur[1][1] + by],
      ]);
      cur = null;
    }
  };
  while (i < n || j < m) {
    if (i < n && j < m && x[bx + i] === y[by + j]) {
      flush();
      i++;
      j++;
    } else if (j < m && (i === n || dp[i * w + j + 1] >= dp[(i + 1) * w + j])) {
      if (!cur) cur = [[i, i], [j, j]];
      cur[1] = [cur[1][0], j + 1];
      j++;
    } else {
      if (!cur) cur = [[i, i], [j, j]];
      cur[0] = [cur[0][0], i + 1];
      i++;
    }
  }
  flush();
  return out;
}

/** Bölgenin orijinali ve düzeltilmişinden, sondan başa uygulanacak değişiklikleri üretir. */
export function changes(original: string, corrected: string, pre: string, post: string, base: number): Change[] {
  const oFull = pre + original + post;
  const cFull = pre + corrected + post;
  const shift = pre.length;
  const hs = hunks(original, corrected);
  const out: Change[] = [];
  for (let idx = hs.length - 1; idx >= 0; idx--) {
    const h = hs[idx];
    const oS = h.o[0] + shift,
      oE = h.o[1] + shift;
    const cE = h.c[1] + shift;
    const bStart = Math.max(0, oS - contextLength);
    const aLen = Math.min(contextLength, cFull.length - cE);
    out.push({
      before: oFull.slice(bStart, oS),
      from: oFull.slice(oS, oE),
      to: cFull.slice(h.c[0] + shift, h.c[1] + shift),
      after: cFull.slice(cE, cE + aLen),
      hint: base + oS,
      id: idx,
    });
  }
  return out;
}

/** Değişikliğin metindeki yerini bulur. Önce tam bağlamla, bulamazsa kısa bağlamla
 * (ama yalnızca beklenen konumun yakınında) arar. */
export function locate(c: Change, s: string, limit: number): Aralik | null {
  const r = search(c.before, c.from, c.after, c.hint, s, limit, null);
  if (r) return r;
  const shortB = c.before.slice(-5),
    shortA = c.after.slice(0, 5);
  if (shortB + shortA === c.before + c.after) return null;
  return search(shortB, c.from, shortA, c.hint, s, limit, 400);
}

function search(before: string, from: string, after: string, hint: number, s: string, limit: number, maxDistance: number | null): Aralik | null {
  const needle = before + from + after;
  const fromLen = from.length;
  if (needle.length === 0 || !(fromLen > 0 || before.length > 0 || after.length > 0)) return null;
  const bLen = before.length;
  let best: number | null = null;
  let at = 0;
  while (at <= s.length) {
    const r = s.indexOf(needle, at);
    if (r < 0) break;
    const pos = r + bLen;
    if (pos + fromLen <= limit && (maxDistance === null || Math.abs(pos - hint) <= maxDistance)) {
      if (best === null || Math.abs(pos - hint) < Math.abs(best - hint)) best = pos;
    }
    at = r + 1;
  }
  return best === null ? null : { loc: best, len: fromLen };
}

function replace(s: string, r: Aralik, to: string) {
  return s.slice(0, r.loc) + to + s.slice(r.loc + r.len);
}

/** Değişiklikleri (sondan başa sıralı) bir metne uygulanmış gibi simüle eder.
 * Dönen aralıklar, *başlangıç* metnindeki aralıklardır (sondan başa gidildiği için kaymaz). */
export function plan(chs: Change[], text: string, cursor: Aralik | null): [Aralik, Change][] {
  let s = text;
  let limit = s.length;
  const out: [Aralik, Change][] = [];
  for (const c of chs) {
    const r = locate(c, s, limit);
    if (!r) continue;
    if (cursor && intersectsStrictly(r, cursor)) continue;
    s = replace(s, r, c.to);
    out.push([r, c]);
    limit = r.loc;
  }
  return out;
}

/** Uygulanmış bir planın tersini, metnin gerçek hâline bakarak üretir (sondan başa). */
export function inverse(p: [Aralik, Change][], original: string): Change[] {
  const o = original;
  let f = original;
  for (const [r, c] of p) f = replace(f, r, c.to);
  let delta = 0;
  const out: Change[] = [];
  for (let k = p.length - 1; k >= 0; k--) {
    const [r, c] = p[k];
    const loc = r.loc + delta;
    const bS = Math.max(0, loc - contextLength);
    const aLen = Math.min(contextLength, o.length - son(r));
    out.push({ before: f.slice(bS, loc), from: c.to, to: c.from, after: o.slice(son(r), son(r) + aLen), hint: loc, id: c.id });
    delta += c.to.length - r.len;
  }
  return out.reverse();
}

/** Yalnızca `keep` dediklerinin tersi (ör. silinen notlar geri gelmesin). */
export function inverseKeeping(p: [Aralik, Change][], original: string, keep: (c: Change) => boolean): Change[] {
  let m = original;
  for (const [r, c] of p) if (!keep(c)) m = replace(m, r, c.to);
  const kept: [Aralik, Change][] = [];
  for (const [r, c] of p) {
    if (!keep(c)) continue;
    const shift = p.reduce((acc, [pr, pc]) => (!keep(pc) && pr.loc < r.loc ? acc + pc.to.length - pr.len : acc), 0);
    kept.push([{ loc: r.loc + shift, len: r.len }, c]);
  }
  return inverse(kept, m);
}

export function apply(chs: Change[], text: string): string {
  return applyReporting(chs, text)[0];
}

export function applyReporting(chs: Change[], text: string): [string, Change[]] {
  let s = text;
  const p = plan(chs, text, null);
  for (const [r, c] of p) s = replace(s, r, c.to);
  return [s, p.map(([, c]) => c)];
}

function intersectsStrictly(r: Aralik, cur: Aralik) {
  if (cur.len === 0) return cur.loc > r.loc && cur.loc < son(r);
  return Math.min(son(r), son(cur)) - Math.max(r.loc, cur.loc) > 0;
}

// MARK: - Değişen bölge

const isWSCode = (c: number) => c === 32 || c === 9 || c === 10 || c === 13 || c === 0xa0 || c === 0x2028 || c === 0x2029 || c === 11 || c === 12;
const kapanislar = new Set(["\"", "'", "”", "’", ")", "»"].map((c) => c.charCodeAt(0)));

/** Değişen bölgeyi cümle sınırlarına genişletir. Yarım kalan son cümle (imlecin
 * yazdığı yer) `includeTail` değilse dışarıda kalır ve sonraki tura bırakılır. */
export function region(old: string, nw: string, includeTail: boolean, protect: number): [Aralik, number | null] | null {
  const n = nw.length,
    o = old.length;
  let p = 0;
  while (p < n && p < o && nw.charCodeAt(p) === old.charCodeAt(p)) p++;
  let s = 0;
  while (s < n - p && s < o - p && nw.charCodeAt(n - 1 - s) === old.charCodeAt(o - 1 - s)) s++;
  const changedEnd = n - s;
  if (changedEnd <= p && n <= o) return null; // yalnızca silme

  const ch = (i: number) => nw.charCodeAt(i);
  let start = Math.max(protect, Math.min(p, n));
  while (start > protect && !terminators.has(ch(start - 1))) start--;
  let end = Math.max(changedEnd, start);
  while (end < n && !terminators.has(ch(end))) end++;
  while (end < n && terminators.has(ch(end)) && ch(end) !== 10) end++;
  while (end < n && kapanislar.has(ch(end))) end++;

  const isWS = (i: number) => isWSCode(ch(i));
  while (start < end && isWS(start)) start++;
  while (end > start && isWS(end - 1)) end--;

  let tail: number | null = null;
  if (!includeTail) {
    let last = n;
    while (last > 0 && isWS(last - 1)) last--;
    const reachesEnd = end >= last;
    const finished = end > start && terminators.has(ch(end - 1));
    if (reachesEnd && !finished) {
      let cut = end;
      while (cut > start && !terminators.has(ch(cut - 1))) cut--;
      let t = cut;
      while (t < n && isWS(t)) t++;
      tail = t;
      end = cut;
      while (end > start && isWS(end - 1)) end--;
    }
  }
  return [{ loc: start, len: Math.max(0, end - start) }, tail];
}

/** Bölge `limit`ten uzunsa sonunu bir cümle sonuna (yoksa boşluğa) çeker. */
export function clip(reg: Aralik, ns: string, limit: number): Aralik {
  if (reg.len <= limit) return reg;
  const hard = reg.loc + limit;
  const floor = reg.loc + Math.floor(limit / 4);
  let cut = hard;
  while (cut > floor && !terminators.has(ns.charCodeAt(cut - 1))) cut--;
  if (cut <= floor) {
    cut = hard;
    while (cut > floor && ns.charCodeAt(cut - 1) !== 32) cut--;
    if (cut <= floor) {
      cut = hard;
      // Bir vekil çiftini ortadan bölme.
      const c = ns.charCodeAt(cut);
      if (c >= 0xdc00 && c <= 0xdfff) cut--;
    }
  }
  if (cut <= reg.loc) cut = hard;
  return { loc: reg.loc, len: cut - reg.loc };
}

/** Akıllı tur eşiği: periyodik tur yalnızca bekleyen bölge ~400 karakteri bulduysa,
 * bir paragraf bittiyse ya da metin 20 dakikadır bekliyorsa gider. */
export function roundDue(old: string, nw: string, protect: number, waitedSec: number): boolean {
  if (waitedSec >= 20 * 60) return true;
  const r = region(old, nw, false, protect);
  if (!r) return true;
  const [reg] = r;
  if (reg.len === 0) return false;
  if (reg.len >= 400) return true;
  let j = son(reg);
  while (j < nw.length) {
    const c = nw.charCodeAt(j);
    if (c === 10) return true;
    if (c !== 32 && c !== 9 && c !== 13) break;
    j++;
  }
  return false;
}

/** İki metnin ortak sonunun uzunluğu (en fazla `limit`). */
export function commonSuffix(a: string, b: string, limit: number): number {
  let s = 0;
  while (s < limit && s < a.length && s < b.length && a.charCodeAt(a.length - 1 - s) === b.charCodeAt(b.length - 1 - s)) s++;
  while (s > 0) {
    const c = a.charCodeAt(a.length - s);
    if (c >= 0xdc00 && c <= 0xdfff) s--;
    else break;
  }
  return s;
}

/** NSString.paragraphRange karşılığı: konumun içinde bulunduğu satır, sonundaki \n dahil. */
export function paragraphRange(s: string, loc: number): Aralik {
  let a = loc;
  while (a > 0 && s.charCodeAt(a - 1) !== 10) a--;
  let b = loc;
  while (b < s.length && s.charCodeAt(b) !== 10) b++;
  if (b < s.length) b++;
  return { loc: a, len: b - a };
}
