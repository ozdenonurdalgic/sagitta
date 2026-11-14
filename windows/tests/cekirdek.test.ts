// Düzeltme hattının küçük parçaları (Rust ve arayüz gerekmez): npm test
import { test } from "node:test";
import assert from "node:assert/strict";
import { Rules } from "../src/rules.ts";
import { applyPhrases } from "../src/phrases.ts";
import * as Notes from "../src/notes.ts";

test("değiştirme kuralı yalnızca kelime sınırında uygulanır", () => {
  Rules.all = [{ bul: "/bs", yerine: "Bismillahirrahmanirrahim" }, { kural: "ki'leri ayrı yaz" }];
  assert.equal(Rules.apply("Başta /bs dedim, a/bsb değil."), "Başta Bismillahirrahmanirrahim dedim, a/bsb değil.");
  assert.match(Rules.promptSuffix, /ki'leri ayrı yaz/);
});

test("kural ekleme aynı tetikleyiciyi günceller", () => {
  Rules.all = [];
  Rules.add([{ bul: " /x ", yerine: "bir" }]);
  Rules.add([{ bul: "/x", yerine: "iki" }]);
  assert.deepEqual(Rules.all, [{ bul: "/x", yerine: "iki" }]);
});

test("dinî kalıplar ilk harfin büyüklüğünü korur", () => {
  assert.equal(applyPhrases("insallah gelir. Insallah. /sav"), "inşallah gelir. İnşallah. sallallahu aleyhi ve sellem");
  assert.equal(applyPhrases("selamin aleykum"), "selamün aleyküm");
});

test("katlama konumları korur", () => {
  const s = "İstanbul'da ÇİÇEK";
  assert.equal(Notes.katla(s).length, s.length);
  assert.equal(Notes.katla(s), "istanbul'da cicek");
});

test("not JSON'u ayrıştırılır, notların içi bul'a girmez", () => {
  const o = Notes.json('```json\n{"degisiklikler":[{"bul":"mavi","yerine":"lacivert"},{"bul":"⟦x⟧","yerine":""}],"kurallar":[{"kural":"k"}]}\n```');
  assert.deepEqual(Notes.parse(o), [{ bul: "mavi", yerine: "lacivert" }]);
  assert.deepEqual(Rules.parse(o), [{ kural: "k" }]);
});
