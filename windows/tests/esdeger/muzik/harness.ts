// main.swift'in TypeScript eşi.
import { readFileSync } from "node:fs";
import { coz, oklid, olaylar, oturum } from "../../../src/muzik/desen.ts";
import { puanlar, sadelestir, tahmin, YazmaIzi } from "../../../src/muzik/duygu.ts";
import { programCoz, type TOlay } from "../../../src/muzik/tidal.ts";
import { type Palet, program, Zar } from "../../../src/muzik/uretici.ts";

const girdi = JSON.parse(readFileSync(0, "utf8"));
oturum.deger = 0x123456789abcn;
const out: Record<string, unknown> = {};
const n = <T>(x: T | undefined) => (x === undefined ? null : x);
const olayJ = (o: TOlay) => [o.bas, o.sure, n(o.k.n), n(o.k.akor), n(o.k.s), n(o.k.gain), n(o.k.pan), n(o.k.legato), n(o.k.octave), n(o.k.delay)];

out.desen = (girdi.desen as string[]).map((s) => Array.from({ length: 6 }, (_, c) => olaylar(coz(s), c).map((o) => [o.bas, o.sure, o.deger])));
const ok: number[][] = [];
for (let k = 1; k <= 8; k++) for (let m = k; m <= 12; m++) ok.push(oklid(k, m, k % 3).map((x) => (x ? 1 : 0)));
out.oklid = ok;
const programJ = (metin: string) => {
  const p = programCoz(metin);
  return {
    hatalar: p.hatalar,
    satirlar: p.satirlar.map((s) => ({ ad: s.ad, kod: s.kod, enerji: s.enerji, olaylar: Array.from({ length: 10 }, (_, i) => s.desen.sorgu(i - 1).map(olayJ)) })),
  };
};
out.tidal = (girdi.tidal as string[]).map(programJ);
out.duygu = (girdi.duygu as string[]).map((m) => ({ puan: puanlar(m), tahmin: tahmin(m), sade: sadelestir(m) }));
const uret: unknown[] = [];
(girdi.paletler as Palet[]).forEach((p, i) => {
  for (let t = 0; t < 6; t++) {
    const z = new Zar(BigInt.asUintN(64, BigInt(1000 + i * 77 + t * 13_001) * 0x9e3779b9n));
    const metin = program(p, 8, z, null);
    uret.push({ metin, zar: String(z.next()), prog: programJ(metin) });
  }
});
out.uretici = uret;
const z = new Zar(42n);
out.rastgele = Array.from({ length: 200 }, (_, i) => [z.tam(0, (i % 9) + 1), z.kesir(), z.kapali(0, 1), z.kapali(-4, 4)]);
out.enerji = [0, 10, 20, 100, 260, 400].map((h) => YazmaIzi.enerji(h));
process.stdout.write(JSON.stringify(out));
