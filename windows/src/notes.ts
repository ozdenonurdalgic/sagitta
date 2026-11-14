// Notes.swift + QuickNotes.swift karşılığı.
// İleri mod notları: yazar geri dönemediği için önceki metinde yapmak istediği değişikliği
// ⟦ … ⟧ arasına yazar. Düzeltme zamanı gelince Claude bunları uygular, notlar metinden silinir.
import { type Aralik, type Change, contextLength, hunks, son, terminators } from "./diff.ts";

export const open = "⟦";
export const close = "⟧";
export const openChar = 0x27e6;
export const closeChar = 0x27e7;

export const isMarker = (c: number) => c === openChar || c === closeChar;

/** Kapanmış notlar (baştan sona) ve varsa hâlâ açık olan not. */
export function scan(s: string): { closed: Aralik[]; open: Aralik | null } {
  const closed: Aralik[] = [];
  let start: number | null = null;
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (c === openChar) {
      if (start === null) start = i;
    } else if (c === closeChar && start !== null) {
      closed.push({ loc: start, len: i - start + 1 });
      start = null;
    }
  }
  return { closed, open: start === null ? null : { loc: start, len: s.length - start } };
}

export const has = (s: string) => s.includes(open);

/** `loc` konumu açık bir notun içinde mi? */
export function isOpen(s: string, loc: number): boolean {
  if (loc <= 0) return false;
  const upto = s.slice(0, Math.min(loc, s.length));
  const o = upto.lastIndexOf(open);
  if (o < 0) return false;
  const c = upto.lastIndexOf(close);
  return c < 0 || c < o;
}

/** Claude'un yanıtı: {"degisiklikler":[{"bul":"…","yerine":"…"}]} */
export function json(t: string): Record<string, unknown> {
  const a = t.indexOf("{"),
    b = t.lastIndexOf("}");
  if (a < 0 || b <= a) return {};
  try {
    const o = JSON.parse(t.slice(a, b + 1));
    return o && typeof o === "object" ? o : {};
  } catch {
    return {};
  }
}

export interface Duzenleme {
  bul: string;
  yerine: string;
}

export function parse(obj: Record<string, unknown>): Duzenleme[] {
  const list = obj["degisiklikler"];
  if (!Array.isArray(list)) return [];
  const out: Duzenleme[] = [];
  for (const d of list.slice(0, 30)) {
    if (!d || typeof d !== "object") continue;
    const bul = (d as Record<string, unknown>)["bul"];
    if (typeof bul !== "string" || !bul || bul.length > 3000 || bul.includes(open) || bul.includes(close)) continue;
    const y = (d as Record<string, unknown>)["yerine"];
    const yerine = (typeof y === "string" ? y : "").split(open).join("").split(close).join("");
    if (bul !== yerine) out.push({ bul, yerine });
  }
  return out;
}

/** Harf düzeyinde katlama (büyük/küçük harf ve aksan duyarsız arama için). Her UTF-16 birimi
 * yine tek birime iner; böylece katlanmış metindeki konumlar asıl metindekilerle aynı kalır. */
export function katla(s: string): string {
  let out = "";
  for (let i = 0; i < s.length; i++) {
    const ch = s[i];
    if (ch === "ı" || ch === "İ" || ch === "I") {
      out += "i";
      continue;
    }
    if (ch === "ə" || ch === "Ə") {
      out += "e";
      continue;
    }
    const base = ch.normalize("NFD")[0] ?? ch;
    const low = base.toLowerCase();
    out += low.length === 1 ? low : base;
  }
  return out;
}

/** `hay` içinde `hi`den önce biten son `needle` eşleşmesi (sondan başa arama). */
function geriAra(hay: string, needle: string, hi: number): number {
  if (needle.length === 0 || hi < needle.length) return -1;
  return hay.lastIndexOf(needle, hi - needle.length);
}

/** Notların silinmesi + istenen düzenlemeler, sondan başa sıralı `Change` listesi olarak.
 * `sent`: Claude'a gönderilen notların metni (o arada yazılan yeni notlara dokunulmaz). */
export function changes(edits: Duzenleme[], sent: string[], text: string): Change[] {
  const ns = text;
  const all = scan(ns);
  const blocked = [...all.closed, ...(all.open ? [all.open] : [])];

  const targets: [Aralik, string][] = [];
  let end = ns.length;
  for (let k = sent.length - 1; k >= 0; k--) {
    const n = sent[k];
    const r = geriAra(ns, n, end);
    if (r < 0) continue;
    targets.push([widenForSpace({ loc: r, len: n.length }, ns), ""]);
    end = r;
  }
  if (targets.length === 0) return [];
  const limit = son(targets[0][0]);

  const kesisir = (a: Aralik, b: Aralik) => Math.min(son(a), son(b)) - Math.max(a.loc, b.loc) > 0;
  const icinde = (a: Aralik, loc: number) => loc >= a.loc && loc < son(a);
  const free = (r: Aralik) =>
    !blocked.some((b) => kesisir(b, r) || icinde(b, r.loc)) && !targets.some(([t]) => kesisir(t, r));

  const katli = katla(ns);
  for (const e of edits) {
    for (const [hay, needle] of [
      [ns, e.bul],
      [katli, katla(e.bul)],
    ]) {
      let hi = limit;
      let found: Aralik | null = null;
      while (hi > 0) {
        const r = geriAra(hay, needle, hi);
        if (r < 0) break;
        const a = { loc: r, len: needle.length };
        if (free(a)) {
          found = a;
          break;
        }
        hi = son(a) - 1;
      }
      if (found) {
        targets.push([found, e.yerine]);
        break;
      }
    }
  }

  const sorted = [...targets].sort((a, b) => b[0].loc - a[0].loc);
  let m = text;
  const out: Change[] = [];
  let floor = Number.MAX_SAFE_INTEGER;
  sorted.forEach(([r, to], i) => {
    if (son(r) > floor) return;
    const bS = Math.max(0, r.loc - contextLength);
    const before = m.slice(bS, r.loc);
    const from = m.slice(r.loc, son(r));
    m = m.slice(0, r.loc) + to + m.slice(son(r));
    const aS = r.loc + to.length;
    const after = m.slice(aS, aS + Math.min(contextLength, m.length - aS));
    out.push({ before, from, to, after, hint: r.loc, id: i });
    floor = r.loc;
  });
  return out;
}

/** Not silinince iki boşluk yan yana kalmasın. */
function widenForSpace(r: Aralik, ns: string): Aralik {
  const a = son(r);
  if (a >= ns.length || ns.charCodeAt(a) !== 32) return r;
  const b = r.loc === 0 ? 10 : ns.charCodeAt(r.loc - 1);
  return b === 32 || b === 10 ? { loc: r.loc, len: r.len + 1 } : r;
}

// MARK: - Hızlı notlar (QuickNotes.swift)
//   ⟦x⟧  nottan önceki son kelimeyi siler
//   ⟦xx⟧ nottan önceki son cümleyi siler
//   ⟦p⟧  notun yerinde paragraf açar
//   ⟦?⟧  "buraya dön" işareti: metinde kalır, Claude'a hiç gitmez

export type HizliTur = "word" | "sentence" | "paragraph" | "marker";

export function kind(note: Aralik, ns: string): HizliTur | null {
  if (note.len < 2) return null;
  const inner = ns.slice(note.loc + 1, son(note) - 1).trim().toLowerCase();
  switch (inner) {
    case "x":
      return "word";
    case "xx":
      return "sentence";
    case "p":
      return "paragraph";
    case "?":
      return "marker";
    default:
      return null;
  }
}

export function markers(ns: string): Aralik[] {
  return scan(ns).closed.filter((n) => kind(n, ns) === "marker");
}

/** Düzeltme turunu bekleten notlar var mı? (⟦?⟧ bekletmez.) */
export function blocking(s: string, quick: boolean): boolean {
  if (!has(s)) return false;
  if (!quick) return true;
  const all = scan(s);
  return all.open !== null || all.closed.some((n) => kind(n, s) !== "marker");
}

/** Claude'a gidecek notlar: hızlı notlar hariç. */
export function forClaude(ns: string, quick: boolean): Aralik[] {
  const closed = scan(ns).closed;
  return quick ? closed.filter((n) => kind(n, ns) === null) : closed;
}

const isSpace = (c: number) => c === 32 || c === 9;
const isWS = (c: number) => c === 32 || c === 9 || c === 10 || c === 13;
const harfRakam = /[\p{L}\p{N}]/u;
function isAlnum(c: number) {
  if (c >= 0xd800 && c <= 0xdfff) return true; // vekil çifti: harf say
  return harfRakam.test(String.fromCharCode(c));
}
const closers = new Set(["\"", "'", "”", "’", ")", "»"].map((c) => c.charCodeAt(0)));

/** ⟦x⟧ ⟦xx⟧ ⟦p⟧ notlarının etkisi + notların silinmesi, sondan başa sıralı `Change` listesi. */
export function quickChanges(text: string, protect: number): Change[] {
  const ns = text;
  const len = ns.length;
  const ch = (i: number) => ns.charCodeAt(i);
  const closed = scan(ns).closed;
  const targets: [Aralik, string][] = [];
  let prevEnd = protect;
  for (const n of closed) {
    const k = kind(n, ns);
    if (k && k !== "marker") {
      const floor = Math.max(protect, prevEnd);
      const after = son(n) < len ? ch(son(n)) : null;
      if (k === "paragraph") {
        let ps = n.loc;
        while (ps > floor && isSpace(ch(ps - 1))) ps--;
        let pe = son(n);
        while (pe < len && isSpace(ch(pe))) pe++;
        targets.push([{ loc: ps, len: n.loc - ps }, "\n"]);
        targets.push([{ loc: n.loc, len: pe - n.loc }, ""]);
      } else {
        let e = n.loc;
        while (e > floor && isSpace(ch(e - 1))) e--;
        let ws = e;
        if (k === "word") {
          while (ws > floor && !isWS(ch(ws - 1)) && !isMarker(ch(ws - 1))) ws--;
        } else {
          let t = e;
          while (t > floor && (closers.has(ch(t - 1)) || (terminators.has(ch(t - 1)) && ch(t - 1) !== 10))) t--;
          ws = t;
          while (ws > floor && !terminators.has(ch(ws - 1)) && !isMarker(ch(ws - 1))) ws--;
          while (ws < e && isWS(ch(ws))) ws++;
        }
        if (ws < e) {
          if (after === null || !isAlnum(after)) {
            while (ws > floor && isSpace(ch(ws - 1))) ws--;
          }
          targets.push([{ loc: ws, len: n.loc - ws }, ""]);
        }
        targets.push([n, ""]);
      }
    }
    prevEnd = Math.max(prevEnd, son(n));
  }
  return build(targets, text);
}

/** Hedefleri sondan başa `Change`lere çevirir. */
export function build(targets: [Aralik, string][], text: string): Change[] {
  const sorted = [...targets].sort((a, b) => (a[0].loc !== b[0].loc ? b[0].loc - a[0].loc : b[0].len - a[0].len));
  let m = text;
  const out: Change[] = [];
  let floor = Number.MAX_SAFE_INTEGER;
  sorted.forEach(([r, to], i) => {
    if (son(r) > floor) return;
    if (r.len === 0 && to === "") return;
    const bS = Math.max(0, r.loc - contextLength);
    const before = m.slice(bS, r.loc);
    const from = m.slice(r.loc, son(r));
    m = m.slice(0, r.loc) + to + m.slice(son(r));
    const aS = r.loc + to.length;
    const after = m.slice(aS, aS + Math.min(contextLength, m.length - aS));
    if (!before && !after && !from) return;
    out.push({ before, from, to, after, hint: r.loc, id: i });
    floor = r.loc;
  });
  return out;
}

/** ⟦?⟧ işaretlerini metinden çıkarır. Dönen konumlar çıkarılmış metindeki konumlardır. */
export function strip(s: string): [string, [number, string][]] {
  const ms = markers(s);
  if (ms.length === 0) return [s, []];
  const removed: [Aralik, string][] = [];
  for (const r0 of ms) {
    let r = r0;
    if (r.loc > 0 && s.charCodeAt(r.loc - 1) === 32 && son(r) < s.length && s.charCodeAt(son(r)) === 32) {
      r = { loc: r.loc - 1, len: r.len + 1 };
    }
    removed.push([r, s.slice(r.loc, son(r))]);
  }
  let shift = 0;
  const positions: [number, string][] = [];
  for (const [r, t] of removed) {
    positions.push([r.loc - shift, t]);
    shift += r.len;
  }
  let out = s;
  for (let k = removed.length - 1; k >= 0; k--) {
    const [r] = removed[k];
    out = out.slice(0, r.loc) + out.slice(son(r));
  }
  return [out, positions];
}

/** Çıkarılan işaretleri düzeltilmiş metinde karşılık gelen yerlere geri koyar. */
export function reinsert(ms: [number, string][], stripped: string, corrected: string): string {
  if (ms.length === 0) return corrected;
  const hs = hunks(stripped, corrected);
  let out = corrected;
  const mapped: [number, string][] = [];
  for (const [p, t] of ms) {
    let q = p;
    for (const h of hs) {
      if (h.o[1] <= p && h.o[0] < p) {
        q += h.c[1] - h.c[0] - (h.o[1] - h.o[0]);
      } else if (h.o[0] < p && p < h.o[1]) {
        q = h.c[1];
        break;
      } else if (h.o[0] >= p) break;
    }
    mapped.push([Math.min(Math.max(0, q), out.length), t]);
  }
  for (let k = mapped.length - 1; k >= 0; k--) {
    const [q, t] = mapped[k];
    out = out.slice(0, q) + t + out.slice(q);
  }
  return out;
}

/** Bölge bir notu ortadan bölüyorsa notu bütünüyle içine alır. */
export function expand(reg: Aralik, ns: string): Aralik {
  let lo = reg.loc,
    hi = son(reg);
  for (const n of scan(ns).closed) {
    if (n.loc < lo && lo < son(n)) lo = n.loc;
    if (n.loc < hi && hi < son(n)) hi = son(n);
  }
  return { loc: lo, len: hi - lo };
}
