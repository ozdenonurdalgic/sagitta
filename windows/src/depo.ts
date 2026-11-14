// Store.swift karşılığı. Bütün yazılar tek klasörde (varsayılan ~/Yazilar; Ayarlar → Genel'den
// değişir). Klasör aynı zamanda bir git deposu. Dosya biçimi mac sürümüyle aynı: düz UTF-8 .txt,
// yardımcı dosyalar .yazi/ altında.
import { Ayar } from "./ayarlar.ts";
import { kaliciKur } from "./kalici.ts";
import { paketAcik } from "./ozellikler.ts";
import { bismillah } from "./tema.ts";
import { type BelgeBilgi, birlestir, yerel } from "./yerel.ts";

export const klasorAnahtari = "yaziKlasoru";

let kok = "";
let gitSirasi: Promise<unknown> = Promise.resolve();

export const Depo = {
  get kok() {
    return kok;
  },
  get meta() {
    return birlestir(kok, ".yazi");
  },

  async varsayilanKok() {
    return birlestir(await yerel.evDizini(), "Yazilar");
  },

  async hazirla() {
    const secili = Ayar.str(klasorAnahtari);
    kok = secili && secili.trim() ? secili : await this.varsayilanKok();
    await yerel.klasorOlustur(this.meta);
    kaliciKur({
      oku: (ad) => yerel.oku(birlestir(this.meta, ...ad.split("/"))),
      yaz: (ad, metin) => yerel.yaz(birlestir(this.meta, ...ad.split("/")), metin),
      ekle: (ad, metin) => yerel.ekle(birlestir(this.meta, ...ad.split("/")), metin),
    });
    if (!(await yerel.varMi(birlestir(kok, ".git")))) {
      await this.git(["init", "-q"]);
      if (!(await yerel.varMi(birlestir(kok, ".gitignore")))) {
        await yerel.yaz(birlestir(kok, ".gitignore"), ".yazi/\n.DS_Store\nThumbs.db\ndesktop.ini\n");
      }
    }
  },

  /** Yazılar, en son değiştirilen başta. */
  list(): Promise<BelgeBilgi[]> {
    return yerel.listele(kok);
  },

  async yeniYazi(): Promise<string> {
    const d = new Date();
    const iki = (n: number) => String(n).padStart(2, "0");
    const ad = `${d.getFullYear()}-${iki(d.getMonth() + 1)}-${iki(d.getDate())} ${iki(d.getHours())}.${iki(d.getMinutes())}.${iki(d.getSeconds())}`;
    let yol = birlestir(kok, ad + ".txt");
    // Aynı saniyede ikinci yazı öncekinin üstüne yazılmasın.
    for (let n = 2; await yerel.varMi(yol); n++) yol = birlestir(kok, `${ad} (${n}).txt`);
    await yerel.yaz(yol, paketAcik("dini") ? bismillah + "\n" : "");
    return yol;
  },

  /** Okur; satır sonları \n'ye indirilir (Not Defteri'nin \r\n'si de açılsın). */
  async oku(yol: string): Promise<string> {
    const s = await yerel.oku(yol);
    return (s ?? "").replace(/\r\n?/g, "\n");
  },

  yaz(yol: string, metin: string) {
    return yerel.yaz(yol, metin);
  },

  /** git komutları sırayla yürür. */
  git(args: string[]): Promise<number> {
    const p = gitSirasi.then(() => yerel.git(kok, args));
    gitSirasi = p.catch(() => 0);
    return p;
  },

  /** Mesajsız (ya da kısa mesajlı) otomatik commit. */
  commit(mesaj = "") {
    void this.git(["add", "-A"]);
    void this.git([
      "-c", "user.name=Yazi", "-c", "user.email=yazi@localhost", "-c", "core.autocrlf=false", "-c", "commit.gpgsign=false",
      "commit", "-q", "--allow-empty-message", "-m", mesaj,
    ]);
  },

  /** Bekleyen git işlerinin bitmesini bekler (çıkışta). */
  bekle() {
    return gitSirasi;
  },

  /** Token kullanımını ölçmek için: .yazi/kullanim.jsonl */
  log(kayit: Record<string, unknown>, dosya = "kullanim.jsonl") {
    const e = { ...kayit, tarih: new Date().toISOString().replace(/\.\d{3}Z$/, "Z") };
    const sirali = Object.fromEntries(Object.entries(e).sort(([a], [b]) => (a < b ? -1 : 1)));
    void yerel.ekle(birlestir(this.meta, dosya), JSON.stringify(sirali) + "\n");
  },
};
