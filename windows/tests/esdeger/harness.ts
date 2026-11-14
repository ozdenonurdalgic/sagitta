// main.swift'in TypeScript eşi: aynı girdiler, aynı JSON çıktı.
import { readFileSync } from "node:fs";
import * as Diff from "../../src/diff.ts";
import * as Notes from "../../src/notes.ts";
import * as O from "../../src/okuma.ts";
import * as T from "../../src/takvim.ts";

const cases = JSON.parse(readFileSync(0, "utf8")) as { a: string; b: string; edits?: [string, string][] }[];
const ch = (c: Diff.Change) => ({ before: c.before, from: c.from, to: c.to, after: c.after, hint: c.hint });
const out = cases.map((c, i) => {
  const { a, b } = c;
  const r: Record<string, unknown> = {};
  r.hunks = Diff.hunks(a, b).map((h) => [h.o[0], h.o[1], h.c[0], h.c[1]]);
  const reg = Diff.region(a, b, false, 0);
  if (reg) r.region = [reg[0].loc, reg[0].len, reg[1] ?? -1];
  const regT = Diff.region(a, b, true, 0);
  if (regT) r.regionT = [regT[0].loc, regT[0].len, regT[1] ?? -1];
  const chs = Diff.changes(a, b, "Önce. ", " Sonra", 3);
  r.changes = chs.map(ch);
  const text = "Önce. " + a + " Sonra";
  const [fixed, applied] = Diff.applyReporting(chs, text);
  r.fixed = fixed;
  const p = Diff.plan(chs, text, null);
  const inv = Diff.inverse(p, text);
  r.inverse = inv.map(ch);
  r.back = Diff.apply(inv, fixed);
  r.applied = applied.length;
  r.due = Diff.roundDue(a, b, 0, 0);
  r.quick = Notes.quickChanges(b, 0).map(ch);
  const [st, ms] = Notes.strip(b);
  r.strip = st;
  r.reinsert = Notes.reinsert(ms, st, st.toUpperCase());
  if (c.edits) {
    const sent = Notes.scan(b).closed.map((x) => b.slice(x.loc, x.loc + x.len));
    r.notes = Notes.changes(c.edits.map(([bul, yerine]) => ({ bul, yerine })), sent, b).map(ch);
  }
  const x = Diff.clip({ loc: 0, len: b.length }, b, 30);
  r.clip = [x.loc, x.len];
  r.outline = O.outline(b).map((i) => [i.range.loc, i.range.len, i.first, i.words]);
  r.echoes = O.echoes(b + " " + a).map((e) => [e.loc, e.len]);
  r.speech = O.speechQueue(b, 0).map(([q, t]) => [q.loc, q.len, t]);
  r.speechMid = O.speechQueue(b, Math.floor(b.length / 2)).map(([q]) => [q.loc, q.len]);
  r.fold = O.fold(b);
  r.stripNotes = O.stripNotes(b);
  r.cuts = O.parseCuts(`=== 1 Ocak 2026, 10.00 ===\n${a}\n\n=== 2 Ocak 2026, 11.30 ===\n${b}\n\n`);
  const tarih = new Date((1_700_000_000 + i * 86_400 * 37.3) * 1000);
  const ist = "Europe/Istanbul";
  r.temmet = T.temmetSatiri(tarih, i * 137, ist, i % 2 === 0);
  const tr_ = T.temmetAraligi(b + "\n" + T.temmetSatiri(tarih, 3, ist) + "\nson");
  r.temmetRange = tr_ ? [tr_.loc, tr_.len] : [];
  r.sonCumle = T.sonCumle(b, 40);
  r.kelime = T.kelimeSayisi(b);
  r.body = T.govde(b);
  const v = T.vakitler(tarih, 41.0 + (i % 7) * 3, 28.98 - (i % 5) * 20, ist);
  r.vakit = [v.imsak, v.gunes, v.ogle, v.ikindi, v.aksam, v.yatsi, v.gunBasi].map((x) => Math.round(x));
  const tn = T.VakitIsigi.ton(tarih.getTime() + i * 3700 * 1000, v);
  r.ton = [tn.r, tn.g, tn.b, tn.amount].map((x) => Math.round(x * 1e9) / 1e9);
  r.murekkep = T.murekkepSay(`gün: 2026-11-0${i % 9}\n+` + b + "\n+++ x\n-silinen\n");
  return r;
});
const sirala = (v: unknown): unknown =>
  Array.isArray(v) ? v.map(sirala) : v && typeof v === "object" ? Object.fromEntries(Object.entries(v).sort(([x], [y]) => (x < y ? -1 : 1)).map(([k, w]) => [k, sirala(w)])) : v;
process.stdout.write(JSON.stringify(sirala(out)));
