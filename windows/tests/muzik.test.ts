// scripts/test/muzik_test.swift'in eşi (Windows'ta da koşar; mac ile birebirlik tests/esdeger/muzik'te).
import assert from "node:assert/strict";
import { test } from "node:test";
import { coz, olaylar } from "../src/muzik/desen.ts";
import { tahmin } from "../src/muzik/duygu.ts";
import { degerlendir, programCoz } from "../src/muzik/tidal.ts";
import { stiller } from "../src/muzik/stil.ts";
import { program, Zar } from "../src/muzik/uretici.ts";

const g3 = (x: number) => String(Number(x.toPrecision(3)));
const goster = (s: string, d: number) => olaylar(coz(s), d).map((o) => `${o.deger}@${g3(o.bas)}`).join(" ");

test("desen", () => {
  assert.equal(goster("0 2 4 ~", 0), "0@0 2@0.25 4@0.5");
  assert.equal(goster("0 [2 4]", 0), "0@0 2@0.5 4@0.75");
  assert.equal(goster("<0 3 5>", 4), "3@0");
  assert.equal([0, 1, 2, 3].map((d) => goster("<a <b c>>", d)).join(","), "a@0,b@0,a@0,c@0");
  assert.equal(goster("hh*4", 0), "hh@0 hh@0.25 hh@0.5 hh@0.75");
  assert.equal(goster("[a b c d]/2", 1), "c@0 d@0.5");
  assert.equal(goster("0!3 2", 0), "0@0 0@0.25 0@0.5 2@0.75");
  assert.equal(goster("[0, 4]", 0), "0@0 4@0");
  assert.equal(goster("x(3,8)", 0), "x@0 x@0.375 x@0.75");
  assert.equal(goster("a@3 b", 0), "a@0 b@0.75");
  assert.equal(goster("a _ _ b", 0), "a@0 b@0.75");
  assert.equal(goster("[[ bozuk", 0), "bozuk@0");
  const b = Array.from({ length: 200 }, (_, d) => goster("x?", d)).filter(Boolean).length;
  assert.ok(b > 60 && b < 140, `belki: ${b}`);
  assert.equal(new Set(Array.from({ length: 40 }, (_, d) => goster("[a | b | c]", d))).size, 3);
});

test("duygu", () => {
  assert.equal(tahmin("bugün çok yalnızım, gözyaşlarım durmuyor, onu özledim"), "huzunlu");
  assert.equal(tahmin("harika bir gün! dans ettik, güldük, çok mutluyuz!"), "coskulu");
  assert.equal(tahmin("masa"), null);
});

test("tidal", () => {
  const t = (kod: string, c = 0) => {
    try {
      return degerlendir(kod)
        .sorgu(c)
        .map((o) => {
          let s = o.k.s ?? (o.k.akor ?? "") + (o.k.n !== undefined ? String(o.k.n) : "");
          if (o.k.gain !== undefined) s += `g${o.k.gain}`;
          if (o.k.pan !== undefined) s += `p${o.k.pan}`;
          return `${s}@${g3(o.bas)}`;
        })
        .join(" ");
    } catch (e) {
      return `HATA: ${e}`;
    }
  };
  assert.equal(t('n "0 2"'), "0@0 2@0.5");
  assert.equal(t('rev $ n "0 2 4 6"'), "6@0 4@0.25 2@0.5 0@0.75");
  assert.equal(t('every 2 rev $ n "0 1"', 0), "1@0 0@0.5");
  assert.equal(t('every 2 rev $ n "0 1"', 1), "0@0 1@0.5");
  assert.equal(t('slow 2 $ n "0 1"', 1), "1@0");
  assert.equal(t('n "0 2" # gain 0.5'), "0g0.5@0 2g0.5@0.5");
  assert.equal(t('n "0 2" + n "<0 3>"', 1), "3@0 5@0.5");
  assert.equal(t('0.25 ~> n "0 2"'), "0@0.25 2@0.75");
  assert.equal(t('jux rev $ n "0 2"'), "0p0.15@0 2p0.85@0 2p0.15@0.5 0p0.85@0.5");
  assert.equal(t('every 2 (fast 2 . rev) $ n "0 1"'), "1@0 0@0.25 1@0.5 0@0.75");
  assert.equal(t('n "k7 k\'2"'), "k70@0 k2@0.5");
  assert.equal(t('iter 4 $ n "0 1 2 3"', 1), "1@0 2@0.25 3@0.5 0@0.75");
  assert.equal(t('(1/4) ~> n "0"'), "0@0.25");
  assert.equal(t('n "0" |+ n (-2)'), "-2@0");
  assert.ok(t('n "0" # bilinmez 3').startsWith("HATA"));
  assert.ok(t('n "0 (').startsWith("HATA"));
  const p = programCoz('d1 $ n "0" # s "pad"\nd2 $ s "bd*2"   -- enerji 0.4-0.8\n   # gain 0.3\nd3 $ bozuk (');
  assert.equal(`${p.satirlar.length} ${p.hatalar.length}`, "2 1");
  assert.deepEqual(p.satirlar[1].enerji, [0.4, 0.8]);
});

test("üretici: her ruh hâlinin programı hatasız çözülür", () => {
  for (const [ad, st] of Object.entries(stiller)) {
    for (let i = 0; i < 20; i++) {
      const p = programCoz(program(st.palet, 8, new Zar(BigInt(i * 7919 + 1)), null));
      assert.deepEqual(p.hatalar, [], ad);
      assert.ok(p.satirlar.length >= 6, ad);
    }
  }
});
