// Mac sürümüyle ortak kaynakları (çeviriler, belgeler, yazı tipleri) ../Resources'tan public/kaynak'a kopyalar.
// Kaynağın aslı ~/Yazi/Resources'tadır; public/kaynak git'e girmez, her derlemede yeniden üretilir.
import { cpSync, mkdirSync, rmSync, existsSync, readdirSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const kok = join(dirname(fileURLToPath(import.meta.url)), "..");
const res = join(kok, "..", "Resources");
const hedef = join(kok, "public", "kaynak");
if (!existsSync(res)) {
  console.error("Resources klasörü bulunamadı: " + res + "\nwindows/ klasörü Sagitta deposunun içinde olmalı.");
  process.exit(1);
}
rmSync(hedef, { recursive: true, force: true });
mkdirSync(join(hedef, "Lang"), { recursive: true });
for (const d of ["en.json", "az.json"]) cpSync(join(res, "Lang", d), join(hedef, "Lang", d));
cpSync(join(res, "Docs"), join(hedef, "Docs"), { recursive: true });
cpSync(join(res, "Fonts"), join(hedef, "Fonts"), { recursive: true, filter: (s) => !s.endsWith(".md") });
cpSync(join(res, "Sounds"), join(hedef, "Sounds"), { recursive: true, filter: (s) => !s.endsWith(".md") });
// Windows'a özgü belgeler (kılavuz): windows/belgeler → kaynak/BelgelerWin
if (existsSync(join(kok, "belgeler"))) cpSync(join(kok, "belgeler"), join(hedef, "BelgelerWin"), { recursive: true });
const n = readdirSync(join(hedef, "Fonts")).length;
console.log(`kaynaklar hazır: Lang, Docs, ${n} yazı tipi ailesi`);
