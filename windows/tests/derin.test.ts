// scripts/test/derin_test.swift'in eşi.
import assert from "node:assert/strict";
import { test } from "node:test";
import * as M from "../src/derin-mantik.ts";

const bism = "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n";
const text = bism + "Bir. İki cümle.\n\nÜç ⟦not⟧ dört. Beş son\n⟦yalnız not⟧\n\nAltı yedi.";
const s = (r: { loc: number; len: number }) => text.slice(r.loc, r.loc + r.len);

test("derin okuma: ileri mod", () => {
  const p = M.parcalar(text, text.length);
  assert.ok(!p.some((x) => s(x.range).includes("بِسْمِ")));
  const last = p[p.length - 1];
  assert.equal(s(last.range), "Altı yedi.");
  assert.equal(last.tur, "simdiki");
  assert.equal(last.z, M.simdikiZ);
  for (let i = 1; i < p.length; i++) assert.ok(p[i - 1].range.loc + p[i - 1].range.len <= p[i].range.loc);
  const not = p.find((x) => s(x.range) === "⟦not⟧");
  assert.equal(not?.tur, "not");
  assert.equal(not?.z, M.notZ);
  assert.ok(p.some((x) => s(x.range) === "⟦yalnız not⟧"));
  assert.ok(s(p[0].range).startsWith("Bir."));
  assert.ok(Math.abs(p[0].z - Math.max(M.enGeri, M.paragrafZ - 3 * M.adim)) < 1e-9);
});

test("derin okuma: serbest mod", () => {
  const p = M.parcalar(text, text.indexOf("dört"));
  assert.deepEqual(p.filter((x) => x.tur === "simdiki").map((x) => s(x.range)), ["Üç ", " dört."]);
  const alti = p.find((x) => s(x.range).startsWith("Altı"));
  assert.ok(alti && Math.abs(alti.z - (M.paragrafZ - 2 * M.adim)) < 1e-9);
  assert.equal(M.parcalar("", 0).length, 0);
  assert.equal(M.parcalar(bism, 3).length, 0);
});

test("derin okuma: sıçrama ve kayma", () => {
  assert.equal(M.sicrama(0), 0);
  assert.ok(Math.abs(M.sicrama(0.35) - 1) < 1e-9);
  assert.equal(M.sicrama(3), 0);
  assert.equal(M.kayma(1, 10, false), -5);
  assert.equal(M.kayma(1, 10, true), 5);
  const tek: M.Parca[] = [{ range: { loc: 0, len: 10 }, z: 0.2, tur: "metin" }];
  const sc = M.sicrat(tek, [{ range: { loc: 3, len: 4 }, dz: 0.5 }]);
  assert.deepEqual(sc.map((x) => [x.range.loc, x.range.len]), [[0, 3], [3, 4], [7, 3]]);
  assert.ok(Math.abs(sc[1].z - 0.7) < 1e-9 && sc[0].z === 0.2);
  assert.deepEqual(M.sicrat(tek, []), tek);
});
