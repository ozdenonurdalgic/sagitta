// Tanıtım turu (mac: Tutorial.swift). Editörün üstünde yumuşak bir rehber kartı; her adımda yazarın
// gerçekten yapmasını bekler. Tur ayrı bir deneme yazısında olur: gerçek yazılara dokunmaz, Alt+Z ile
// öğrenilen dokunma çiftleri tur bitince silinir, sonunda deneme yazısı da silinebilir.
import { Claude } from "../claude.ts";
import { Depo } from "../depo.ts";
import { type Denetci, Oturum } from "../denetci.ts";
import { DilAyar, L } from "../dil.ts";
import * as Notes from "../notes.ts";
import { acik, paketAcik } from "../ozellikler.ts";
import { Okuma } from "../okur.ts";
import { bismillah } from "../tema.ts";
import { Touch, type TouchPair } from "../touch.ts";
import { birlestir, yerel } from "../yerel.ts";
import { el } from "./parcalar.ts";
import { dugme } from "./pencere.ts";

export type TurOlayi = "fnS" | "fnI" | "fnZ" | "ayarlar";

interface Adim {
  baslik: string;
  metin: string;
  ipucu?: () => string;
  kosul?: () => boolean;
  tamam?: () => string;
  bekle?: number;
  eylem?: [string, () => void];
}

const denemeBasligi = () => L("Sagitta'ya Hoş Geldin");
const tohum = () =>
  denemeBasligi() +
  "\n\n" +
  L("Bu sayfa tanıtım turu için açıldı. Burada ne yazarsan yaz, gerçek yazılarına dokunmaz.") +
  "\n\n" +
  L("Burada geriye bakmak yok; yazı yalnızca ileri akar. Sagitta senin yerine yazmaz: sen yürürken arkanı toparlar, istersen bir soru sorar, sonra kenara çekilir.") +
  "\n\n";

/** İkinci adımın bilerek hatalı yazılmış cümlesi (yazı dilinde; özel harf içermez). */
function hataliCumle(): string {
  switch (DilAyar.yazi) {
    case "tr":
      return "Bugun cok guzel bir gun.";
    case "en":
      return "Teh weathr is beutiful todya.";
    case "az":
      return "Bu gun cox gozel bir gundur.";
  }
}
const katla = (s: string) =>
  s
    .replace(/[ıİ]/g, "i")
    .replace(/[əƏ]/g, "e")
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase();
const hataliYazildi = (m: string) => katla(m).includes(katla(hataliCumle().slice(0, -1)));
function duzeldi(m: string) {
  const k = m.toLowerCase();
  switch (DilAyar.yazi) {
    case "tr":
      return k.includes("güzel");
    case "en":
      return k.includes("weather") || k.includes("beautiful");
    case "az":
      return k.includes("gözəl");
  }
}

export class TanitimTuru {
  aktif = false;
  private yol: string | null = null;
  private oncekiYol: string | null = null;
  private ileriOnce = true;
  private dokunmaOnce: TouchPair[] = [];
  private olaylar = new Map<TurOlayi, number>();
  private adimlar: Adim[] = [];
  private sira = 0;
  private adimBasi = 0;
  private bitti = false;
  private zamanlayici: ReturnType<typeof setInterval> | null = null;
  private kart = el("div", "tur-karti");

  constructor(private ed: Denetci) {}

  bildir(o: TurOlayi) {
    if (!this.aktif) return;
    this.olaylar.set(o, Date.now());
    this.yokla();
  }

  private basildi(o: TurOlayi): number | null {
    const d = this.olaylar.get(o);
    return d !== undefined && d >= this.adimBasi ? d : null;
  }
  private get oturum(): Oturum | undefined {
    return this.yol ? this.ed.sessions.get(this.yol) : undefined;
  }
  private get metin(): string {
    const s = this.oturum;
    return s ? this.ed.metin(s) : "";
  }
  private get denemede() {
    return this.yol !== null && this.ed.current?.yol === this.yol;
  }

  async baslat() {
    if (this.aktif) return;
    this.ed.card.hide();
    this.ileriOnce = this.ed.typewriter;
    if (!this.ed.typewriter) this.ed.toggleTypewriter(); // tur İleri modda başlar
    this.oncekiYol = this.ed.current?.yol ?? null;
    this.dokunmaOnce = [...Touch.all];
    this.olaylar.clear();
    const yol = await Depo.yeniYazi();
    await Depo.yaz(yol, (paketAcik("dini") ? bismillah + "\n" : "") + tohum());
    this.yol = yol;
    await this.ed.switchTo(yol);
    await this.ed.kenariYenile();
    this.aktif = true;
    this.adimlar = this.adimlariKur();
    this.sira = 0;
    this.zamanlayici = setInterval(() => this.yokla(), 300);
    this.ed.sayfa.append(this.kart);
    this.ed.sayfa.classList.add("tur-acik");
    setTimeout(() => {
      if (!this.aktif) return;
      this.adimiGoster();
      this.ed.imleciSonaKoy();
    }, 700);
  }

  /** Esc: turu sona götürür (son adımdaysa kapatır). */
  esc(): boolean {
    if (!this.aktif || this.ed.card.isShown) return false;
    if (this.sira === this.adimlar.length - 1) void this.kapat(false);
    else this.sonaGit();
    return true;
  }

  private async kapat(sil: boolean) {
    if (!this.aktif) return;
    this.aktif = false;
    if (this.zamanlayici) clearInterval(this.zamanlayici);
    this.kart.classList.remove("gorunur");
    setTimeout(() => this.kart.remove(), 500);
    this.ed.sayfa.classList.remove("tur-acik");
    this.dokunmayiTemizle();
    if (this.ed.typewriter !== this.ileriOnce) this.ed.toggleTypewriter();
    if (sil) await this.denemeyiSil();
    Depo.commit();
  }

  /** Tur sırasında Alt+Z ile öğrenilen çiftler yazarın gerçek sözlüğünde kalmasın. */
  private dokunmayiTemizle() {
    for (let i = Touch.all.length - 1; i >= 0; i--) {
      const p = Touch.all[i];
      if (!this.dokunmaOnce.some((q) => q.from === p.from && q.to === p.to)) Touch.remove(i);
    }
  }

  private async denemeyiSil() {
    const yol = this.yol;
    if (!yol) return;
    const s = this.ed.sessions.get(yol);
    if (s) {
      s.busy = true;
      if (s.saveTimer) clearTimeout(s.saveTimer);
    }
    if (this.ed.current?.yol === yol) {
      const liste = await Depo.list();
      const hedef = this.oncekiYol && this.oncekiYol !== yol && liste.some((b) => b.yol === this.oncekiYol) ? this.oncekiYol : liste.find((b) => b.yol !== yol)?.yol;
      if (hedef) await this.ed.switchTo(hedef);
      else await this.ed.newDocument();
    }
    this.ed.sessions.delete(yol);
    const ad = yol.split(/[\\/]/).pop()!;
    await yerel.sil(yol).catch(() => {});
    await yerel.sil(birlestir(Depo.meta, "baselines", ad)).catch(() => {});
    await this.ed.kenariYenile();
    Depo.commit();
    this.ed.status.show(L("deneme yazısı silindi"));
    this.yol = null;
  }

  private adimlariKur(): Adim[] {
    const a: Adim[] = [];
    const claudeYok = () => Claude.yol === null;
    a.push({
      baslik: L("Tanıtım turu"),
      metin: L(
        "Burada geriye bakmak yok. Sagitta, hayat gibi, yalnızca ileri akar: hatalar o an değil, sonra düzelir; sen akışta kalırsın, arkanı sessizce toparlayan biri var. Turu senin için açtığım deneme yazısında yapacağız: “%@”. Gerçek yazılarına dokunmaz. Atla ile geçebilir, Esc ile bitirebilirsin.",
        denemeBasligi(),
      ),
      ipucu: () => L("hazır olunca"),
      eylem: [L("Başlayalım"), () => this.sonraki()],
    });
    a.push({
      baslik: L("Geriye bakma"),
      metin: L("İleri moddasın: imleç hep sonda, silmek yok. Hatalarından korkma, durup düzeltme. Şu cümleyi hatalarıyla, olduğu gibi yaz:\n\n%@", hataliCumle()),
      ipucu: () => L("yazmanı bekliyorum…"),
      kosul: () => hataliYazildi(this.metin),
      tamam: () => L("akışta kaldın. Hatalar arkada kaldı; onlar senin işin değil."),
      bekle: 1.4,
    });
    a.push({
      baslik: L("Arkanı toparlayan biri"),
      metin: L("Sen ileri yazarken Claude arkanda yürür: birkaç dakikada bir yeni yazdığına bakar, yanlış harfler söner, doğrusu adaçayı renginde belirip mürekkebe döner. Beklemek istemezsen fn S'ye bas."),
      ipucu: () => {
        const d = this.basildi("fnS");
        if (d === null) return L("fn S bekleniyor…");
        if (Date.now() - d > 25_000) return L("yanıt gecikiyor; Atla ile geçebilirsin");
        return L("düzeltiliyor… izle");
      },
      kosul: () => {
        const d = this.basildi("fnS");
        if (d === null) return false;
        if (claudeYok()) return true;
        const s = this.oturum;
        return !!s && Date.now() - d > 600 && !s.busy && s.baseline === this.metin;
      },
      tamam: () =>
        claudeYok()
          ? L("Claude Code bağlı değil; düzeltme şimdilik çalışmıyor. Kurulum Sihirbazı'ndan bağlayabilirsin.")
          : duzeldi(this.metin)
            ? L("işte: harfler yerine geldi.")
            : L("bu kez değişiklik olmadı; Claude'a ulaşılamamış olabilir."),
      bekle: 3.6,
    });
    a.push({
      baslik: L("fn Z · geri al"),
      metin: L("Bir düzeltmeyi beğenmezsen fn Z, Claude'un son düzeltmesini geri alır (⌘Z'ye dokunmaz). Sagitta bunu öğrenir ve aynı düzeltmeyi bir daha yapmaz. Dene: fn Z."),
      ipucu: () => (this.basildi("fnZ") === null ? L("fn Z bekleniyor…") : L("geri alınıyor…")),
      kosul: () => {
        const d = this.basildi("fnZ");
        return d !== null && Date.now() - d > 1400;
      },
      tamam: () => L("geri alındı. Turdaki bu deneme sözlüğüne yazılmaz."),
      bekle: 2.6,
    });
    a.push({
      baslik: L("⌫ geri götürmez"),
      metin: L(
        "Bir şeyi değiştirmek istersen geri dönmezsin: ⌫ bir not açar, not da ileride işlenir. Bir kelime daha yaz, sonra ⌫, içine x yaz, yine ⌫. ⟦x⟧ son kelimeyi siler; ⟦xx⟧ son cümleyi, ⟦p⟧ paragrafı. “mavi yerine lacivert” gibi notları Claude anlar.",
      ),
      ipucu: () => (Notes.scan(this.metin).open ? L("notu yaz, ⌫ ile kapat") : L("⌫ ile bir not aç")),
      kosul: () => this.ed.typewriter && Notes.scan(this.metin).closed.length > 0,
      tamam: () => L("not bıraktın ve yoluna devam ettin."),
      bekle: 1.4,
    });
    a.push({
      baslik: L("Not da arkada hallolur"),
      metin: L("Notlar da düzeltmelerle birlikte, sen yazmaya devam ederken işlenir. Şimdi görmek için fn S. Bir not “kural: …” diye başlarsa kalıcı bir kural olur."),
      ipucu: () => (this.basildi("fnS") === null ? L("fn S bekleniyor…") : L("işleniyor…")),
      kosul: () => {
        const d = this.basildi("fnS");
        const s = this.oturum;
        return d !== null && !!s && !s.busy && Date.now() - d > 600 && !Notes.blocking(this.metin, true);
      },
      tamam: () => L("not yerini buldu. ⟦?⟧ yazarsan “buraya dön” işareti olarak kalır."),
      bekle: 2.6,
    });
    a.push({
      baslik: L("fn D · serbest mod"),
      metin: L("Bazen gerçekten geri dönmek gerekir: fn D serbest moda geçer; imleç, silme, ⌘Z gelir. Dene: fn D."),
      ipucu: () => L("fn D bekleniyor…"),
      kosul: () => !this.ed.typewriter,
      tamam: () => L("serbest moddasın."),
      bekle: 1.6,
    });
    a.push({
      baslik: L("Akışa dön"),
      metin: L("İşin bitince yine fn D: İleri moda, akışa dönersin. Sagitta hep İleri modda açılır."),
      ipucu: () => L("fn D bekleniyor…"),
      kosul: () => this.ed.typewriter,
      tamam: () => L("yine ileri."),
      bekle: 1.6,
    });
    a.push({
      baslik: L("fn I · ilham"),
      metin: L("Takıldığında fn I: Claude metnini okur ve kısa bir ilham verir; bir gözlem, birkaç soru. Asla senin yerine yazmaz. Kart Esc ya da tıklamayla kapanır."),
      ipucu: () => (this.basildi("fnI") === null ? L("fn I bekleniyor…") : L("ilham geliyor…")),
      kosul: () => {
        if (this.basildi("fnI") === null) return false;
        if (claudeYok()) return true;
        return this.ed.card.isShown && !this.ed.card.isThinking;
      },
      tamam: () => (claudeYok() ? L("Claude Code bağlı değil; ilham şimdilik gelmez.") : L("kartı okuyunca Esc ile kapatabilirsin.")),
      bekle: 4.5,
    });
    if (acik("iskelet"))
      a.push({
        baslik: L("fn O · iskelet"),
        metin: L("fn O yazının iskeletini gösterir: her paragrafın ilk cümlesi ve uzunluğu. Bir satıra tıklarsan oraya yumuşakça kayar. fn O ya da Esc kapatır."),
        ipucu: () => (acik("iskelet") ? L("fn O bekleniyor…") : L("İskelet Özellikler'de kapalı; Atla ile geç")),
        kosul: () => this.ed.okuma.listKind === "outline",
        tamam: () => L("yazının kemikleri. Kapatmak için Esc."),
        bekle: 3.0,
      });
    a.push({
      baslik: L("fn R · Okur Gözü"),
      metin: L("fn R metni salt okunur yapar ve başka bir yazı tipiyle gösterir: yazdığını okur gibi okursun. Bir yere tıklayıp ⌫ ile not bırakabilirsin; burada fn I, editörün sorusunu getirir. Çıkmak için yine fn R."),
      ipucu: () => (acik("okurGozu") ? L("fn R bekleniyor…") : L("Okur Gözü Özellikler'de kapalı; Atla ile geç")),
      kosul: () => this.ed.okuma.reader,
      tamam: () => L("okur gözündesin. fn R ile dönersin."),
      bekle: 3.0,
    });
    if (acik("sesliOkuma"))
      a.push({
        baslik: L("fn B · sesli okuma"),
        metin: L("fn B yazını yazı dilindeki bir sesle okur; okunan cümle hafifçe belirir. Boşluk duraklatır, fn B ya da Esc durdurur."),
        ipucu: () => {
          if (!acik("sesliOkuma")) return L("Sesli okuma Özellikler'de kapalı; Atla ile geç");
          return Okuma.yaziSesi() === null ? L("Yazı dilinde ses yüklü değil; Atla ile geç") : L("fn B bekleniyor…");
        },
        kosul: () => this.ed.okuma.speaking,
        tamam: () => L("dinle. Durdurmak için fn B."),
        bekle: 3.5,
      });
    a.push({
      baslik: L("⌘, · Ayarlar"),
      metin: L("Tema, yazı tipi, tuş sesi ve bütün özellikler Ayarlar'da. Ctrl ile virgüle bas ya da düğmeyi kullan."),
      ipucu: () => L("⌘, bekleniyor…"),
      kosul: () => this.basildi("ayarlar") !== null,
      tamam: () => L("her şey burada; istediğin zaman."),
      bekle: 2.2,
      eylem: [L("Ayarları aç"), () => this.ed.ayarlariAc()],
    });
    a.push({
      baslik: L("Tur bitti"),
      metin: L("Gerisi Sagitta Kılavuzu'nda (F1); kısayol kartı da orada. Bu deneme yazısı silinsin mi?"),
      eylem: [L("Deneme yazısını sil"), () => void this.kapat(true)],
    });
    return a;
  }

  private get sonAdimda() {
    return this.sira === this.adimlar.length - 1;
  }

  private adimiGoster() {
    const a = this.adimlar[this.sira];
    if (!a) return;
    this.adimBasi = Date.now();
    this.bitti = false;
    const sayac = this.sonAdimda || this.sira === 0 ? "" : `${this.sira} / ${this.adimlar.length - 2}`;
    const ipucu = el("div", "tur-ipucu", a.ipucu?.() ?? "");
    const dugmeler = el("div", "tur-dugmeler");
    if (a.eylem) dugmeler.append(dugme(a.eylem[0], "birincil", a.eylem[1]));
    if (!this.sonAdimda && this.sira !== 0) dugmeler.append(dugme(L("Atla"), "sessiz", () => this.sonraki()));
    dugmeler.append(
      dugme(this.sonAdimda ? L("Kalsın") : L("Turu bitir"), "sessiz", () => (this.sonAdimda ? void this.kapat(false) : this.sonaGit())),
    );
    const icerik = [
      el("div", "tur-sayac", sayac),
      el("div", "tur-baslik", a.baslik),
      el("div", "tur-metin", a.metin),
      ipucu,
      dugmeler,
    ];
    this.kart.classList.remove("gorunur");
    setTimeout(
      () => {
        this.kart.replaceChildren(...icerik);
        this.kart.classList.add("gorunur");
      },
      this.kart.childElementCount ? 300 : 0,
    );
  }

  private ipucuYaz(s: string, tamam = false) {
    const i = this.kart.querySelector(".tur-ipucu");
    if (!i) return;
    if (i.textContent !== s) i.textContent = s;
    i.classList.toggle("tamam", tamam);
  }

  private sonraki() {
    if (!this.aktif) return;
    if (this.sira === 3) this.dokunmayiTemizle(); // Alt+Z adımından sonra
    this.sira = Math.min(this.sira + 1, this.adimlar.length - 1);
    this.adimiGoster();
  }

  private sonaGit() {
    if (!this.aktif) return;
    this.sira = this.adimlar.length - 1;
    this.adimiGoster();
  }

  private yokla() {
    if (!this.aktif || this.bitti) return;
    const a = this.adimlar[this.sira];
    if (!a) return;
    if (this.yol !== null && !this.denemede) {
      this.ipucuYaz(L("deneme yazısı açık değil · kenar çubuğundan “%@” yazısını seç", denemeBasligi()));
      return;
    }
    if (!a.kosul || !a.kosul()) {
      this.ipucuYaz(a.ipucu?.() ?? "");
      return;
    }
    this.bitti = true;
    const benim = this.sira;
    this.ipucuYaz(a.tamam?.() ?? L("güzel"), true);
    if (this.sira === 3) this.dokunmayiTemizle();
    setTimeout(() => {
      if (this.aktif && this.sira === benim) this.sonraki();
    }, (a.bekle ?? 2.2) * 1000);
  }
}
