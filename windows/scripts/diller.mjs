// Her L("…") anahtarının en ve az çevirisi var mı? (ortak mac sözlüğü + windows/src/lang katmanı)
// Kullanım: npm run diller   — eksik varsa listeler ve 1 ile çıkar.
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const kok = join(dirname(fileURLToPath(import.meta.url)), "..") + (process.platform === "win32" ? "\\" : "/");
const dosyalar = [];
const gez = (d) => {
  for (const a of readdirSync(d)) {
    const p = join(d, a);
    if (statSync(p).isDirectory()) gez(p);
    else if (p.endsWith(".ts")) dosyalar.push(p);
  }
};
gez(join(kok, "src"));

const anahtarlar = new Map();
const kalip = /\bL\(\s*"((?:[^"\\]|\\.)+)"/g;
for (const f of dosyalar) {
  // Yorum satırlarındaki örnekler sayılmasın.
  const s = readFileSync(f, "utf8").split("\n").filter((l) => !/^\s*(\/\/|\*)/.test(l)).join("\n");
  for (const m of s.matchAll(kalip)) {
    const k = JSON.parse(`"${m[1]}"`);
    if (!anahtarlar.has(k)) anahtarlar.set(k, f.slice(kok.length));
  }
}

let eksik = 0;
for (const dil of ["en", "az"]) {
  const sozluk = {
    ...JSON.parse(readFileSync(join(kok, "..", "Resources", "Lang", `${dil}.json`), "utf8")),
    ...JSON.parse(readFileSync(join(kok, "src", "lang", `${dil}.json`), "utf8")),
  };
  for (const [k, f] of anahtarlar) {
    if (!(k in sozluk)) {
      eksik++;
      console.log(`${dil}  ${f}  ${JSON.stringify(k)}`);
    }
  }
}
console.log(`${anahtarlar.size} anahtar, ${eksik} eksik çeviri.`);
process.exit(eksik ? 1 : 0);
