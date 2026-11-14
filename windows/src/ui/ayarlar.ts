// Ayarlar penceresi (mac: Settings.swift). Sekmeler: Genel, Görünüm, Yazım & Claude, Özellikler, Kısayollar.
import { Ayar } from "../ayarlar.ts";
import { Claude, ClaudeHatasi } from "../claude.ts";
import { Depo, klasorAnahtari } from "../depo.ts";
import { type Dil, dilAdi, DilAyar, diller, kisayolOnEki, L } from "../dil.ts";
import {
  acik,
  type Ozellik,
  ozellikAyarla,
  ozellikBilgisi,
  ozellikGruplari,
  paketAciklamasi,
  paketAcik,
  paketAyarla,
  paketBasligi,
  paketler,
} from "../ozellikler.ts";
import { duzeyAdi, duzeyler, KAPALI, type Kategori, kategoriAdi, paketler as tusPaketleri, TusSesi } from "../ses.ts";
import { items as kaliplar, kalipBasligi } from "../phrases.ts";
import { Rules, ruleTitle } from "../rules.ts";
import {
  acikPaletler,
  gorunenAd,
  koyuPaletler,
  otomatik,
  type Palet,
  Tema,
  temayiUygula,
  varsayilanPunto,
  Yazi,
  yaziTipleri,
  type YaziTuru,
  yaziTuruAdi,
} from "../tema.ts";
import { Touch, touchTitle } from "../touch.ts";
import { duyguAdi, duygular } from "../muzik/duygu.ts";
import { Muzik, muzikDuzeyleri } from "../muzik/muzik.ts";
import { calanKoduGoster, kodDosyasiniAc } from "./muzik.ts";
import { pencere as sistem, yerel } from "../yerel.ts";
import { el } from "./parcalar.ts";
import { KAPALI_ZEMIN, ZeminAyar, zeminRengi } from "../zemin.ts";
import { type Zemin, zeminBasligi, ZeminCizici, zeminler, zeminNotu } from "../zemin-cizim.ts";
import { dugme, PastelPencere, sor } from "./pencere.ts";

export type Sekme = "genel" | "gorunum" | "claude" | "sesler" | "ozellikler" | "kisayollar";

export interface AyarBaglanti {
  kurulumuAc(): void;
  durum(metin: string): void;
  gorunumDegisti(): void;
}

let acikPencere: AyarlarPenceresi | null = null;
/** Zemin önizlemeleri: hangi renk ve yoğunlukla çizildiler (değişmediyse yeniden çizilmez). */
const onizlemeler = new Map<string, HTMLCanvasElement>();
let onizlemeAnahtari = "";

export function ayarlariAc(b: AyarBaglanti, sekme: Sekme = "genel") {
  if (acikPencere?.p.acik) {
    acikPencere.sec(sekme);
    return;
  }
  acikPencere = new AyarlarPenceresi(b, sekme);
}

const bolum = (baslik: string) => el("h3", "ayar-bolum", baslik);
const not = (metin: string) => el("p", "ayar-not", metin);
const kutu = (...icerik: (Node | string)[]) => el("div", "ayar-kutu", icerik);
const sira = (...icerik: (Node | string)[]) => el("div", "ayar-sira", icerik);

function anahtar(baslik: string, aciklama: string, deger: boolean, degisti: (v: boolean) => void): HTMLElement {
  const l = el("label", "anahtar-satir");
  const metin = el("div", "anahtar-metin", [el("div", "anahtar-baslik", baslik)]);
  if (aciklama) metin.append(el("div", "anahtar-aciklama", aciklama));
  const i = el("input");
  i.type = "checkbox";
  i.className = "anahtar";
  i.checked = deger;
  i.addEventListener("change", () => degisti(i.checked));
  l.append(metin, i);
  return l;
}

function secim<T extends string>(secenekler: [T, string][], deger: T, degisti: (v: T) => void): HTMLSelectElement {
  const s = el("select", "secim");
  for (const [v, ad] of secenekler) {
    const o = el("option", "", ad);
    o.value = v;
    o.selected = v === deger;
    s.append(o);
  }
  s.addEventListener("change", () => degisti(s.value as T));
  return s;
}

class AyarlarPenceresi {
  readonly p = new PastelPencere(L("Ayarlar"), { genislik: 720, sinif: "ayarlar" });
  private sekmeler = el("div", "sekmeler");
  private icerik = el("div", "sekme-icerik");
  private secili: Sekme;

  constructor(
    private b: AyarBaglanti,
    sekme: Sekme,
  ) {
    this.secili = sekme;
    const adlar: [Sekme, string][] = [
      ["genel", L("Genel")],
      ["gorunum", L("Görünüm")],
      ["claude", L("Yazım & Claude")],
      ["sesler", L("Sesler")],
      ["ozellikler", L("Özellikler")],
      ["kisayollar", L("Kısayollar")],
    ];
    for (const [k, ad] of adlar) {
      const d = el("button", "sekme", ad);
      d.type = "button";
      d.dataset.sekme = k;
      d.addEventListener("click", () => this.sec(k));
      this.sekmeler.append(d);
    }
    this.p.govde.append(this.sekmeler, this.icerik);
    this.p.onClose = () => {
      acikPencere = null;
    };
    this.sec(sekme);
    this.p.ac();
  }

  sec(k: Sekme) {
    this.secili = k;
    for (const d of this.sekmeler.children) (d as HTMLElement).classList.toggle("secili", (d as HTMLElement).dataset.sekme === k);
    this.icerik.classList.add("sonuk");
    setTimeout(() => {
      this.icerik.replaceChildren(...this.kur(k));
      this.icerik.classList.remove("sonuk");
    }, 140);
  }

  private yenile() {
    this.icerik.replaceChildren(...this.kur(this.secili));
  }

  private kur(k: Sekme): Node[] {
    switch (k) {
      case "genel":
        return this.genel();
      case "gorunum":
        return this.gorunum();
      case "claude":
        return this.claude();
      case "sesler":
        return this.sesler();
      case "ozellikler":
        return this.ozellikler();
      case "kisayollar":
        return this.kisayollar();
    }
  }

  // MARK: Genel

  private genel(): Node[] {
    const yeniden = dugme(L("Şimdi Yeniden Başlat"), "ikincil", () => void yerel.yenidenBaslat());
    const dilNotu = not("");
    const dilGuncelle = () => {
      const bekliyor = DilAyar.seciliArayuz !== DilAyar.arayuz;
      dilNotu.textContent = bekliyor ? L("Yeni arayüz dili Sagitta yeniden açılınca geçerli olur.") : "";
      yeniden.hidden = !bekliyor;
    };
    const dilSecenek = diller.map((d) => [d, dilAdi[d]] as [Dil, string]);
    const arayuz = secim(dilSecenek, DilAyar.seciliArayuz, (d) => {
      DilAyar.seciliArayuz = d;
      dilGuncelle();
    });
    const yazi = secim(dilSecenek, DilAyar.yazi, (d) => {
      DilAyar.yazi = d;
    });
    dilGuncelle();

    const klasor = el("div", "klasor-yolu", Depo.kok);
    const secili = Ayar.str(klasorAnahtari);
    const klasorNotu = not(secili && secili !== Depo.kok ? L("Yeni klasör Sagitta yeniden açılınca kullanılacak. Şu an açık olan: %@", Depo.kok) : "");
    const klasoruAyarla = async (yol: string | null) => {
      if (yol === null) return;
      Ayar.set(klasorAnahtari, yol === (await Depo.varsayilanKok()) ? null : yol);
      if (yol === Depo.kok) return this.yenile();
      if (await sor(L("Sagitta yeniden başlatılsın mı?"), L("Yazılar bundan sonra “%@” klasöründen açılacak. Şimdiki yazıların kaydedilir ve eski klasörde kalır.", yol), L("Yeniden Başlat"), L("Sonra")))
        await yerel.yenidenBaslat();
      else this.yenile();
    };

    return [
      bolum(L("Dil")),
      kutu(
        sira(el("span", "etiket", L("Arayüz dili")), arayuz),
        sira(el("span", "etiket", L("Yazı dili")), yazi),
        not(L("Arayüz dili menüleri, ayarları ve kılavuzu değiştirir; Sagitta yeniden açılınca geçerli olur. Yazı dili, Claude'un hangi dilin kurallarıyla düzelttiğini belirler ve hemen geçerlidir.")),
        dilNotu,
        yeniden,
      ),
      bolum(L("Yazılar klasörü")),
      kutu(
        klasor,
        sira(
          dugme(L("Değiştir…"), "ikincil", async () => void klasoruAyarla(await sistem.klasorSec(L("Yazıların duracağı klasörü seç.")))),
          dugme(L("Gezgin'de Göster"), "ikincil", () => void yerel.klasoruGoster(Depo.kok)),
          dugme(L("Varsayılana Dön"), "sessiz", async () => void klasoruAyarla(await Depo.varsayilanKok())),
        ),
        not(L("Her yazı bu klasörde düz bir .txt dosyasıdır; klasör aynı zamanda sessiz bir git deposudur. Klasörü değiştirince Sagitta yeniden başlar; eski yazılar oldukları yerde kalır, taşınmaz.")),
        klasorNotu,
      ),
      bolum(L("Kaydetme")),
      kutu(
        el("p", "", L("Yazdıkların, yazmayı bıraktıktan bir iki saniye sonra kendiliğinden kaydedilir. Düzeltme turlarında, başka yazıya geçince ve çıkışta klasöre bir git kaydı (commit) düşülür; böylece her yazının eski hâllerine dönülebilir.")),
        not(L("Kaydet düğmesi yok, gerek de yok.")),
      ),
      bolum(L("Kurulum")),
      kutu(sira(dugme(L("Kurulum Sihirbazı…"), "ikincil", () => this.b.kurulumuAc()))),
    ];
  }

  // MARK: Görünüm

  private gorunum(): Node[] {
    const uygula = () => {
      temayiUygula();
      this.b.gorunumDegisti();
    };
    const karo = (p: Palet | null) => {
      const ad = p ? p.name : otomatik;
      const d = el("button", "tema-karo" + (Tema.ad === ad ? " secili" : ""));
      d.type = "button";
      const ornek = el("div", "tema-ornek");
      const renkler = p ?? Tema.palet;
      ornek.style.background = renkler.paper;
      ornek.style.color = renkler.ink;
      ornek.style.borderColor = renkler.faint;
      const nokta = el("span", "tema-nokta");
      nokta.style.background = renkler.accent;
      ornek.append(el("span", "tema-aa", "Aa"), nokta);
      d.append(ornek, el("div", "tema-ad", gorunenAd(ad)), el("div", "tema-tanim", p ? L(p.note) : L("Otomatik (açık/koyu sisteme uyar)")));
      d.addEventListener("click", () => {
        Tema.ad = ad;
        uygula();
        this.yenile();
      });
      return d;
    };
    const otoSecenek = (liste: Palet[]) => liste.map((p) => [p.name, gorunenAd(p.name)] as [string, string]);
    const oto = kutu(
      not(L("Otomatik, sistemin açık/koyu görünümüne uyar. Hangi iki temanın kullanılacağını seç:")),
      sira(el("span", "etiket", L("Açıkken")), secim(otoSecenek(acikPaletler()), Tema.otomatikAcik, (v) => ((Tema.otomatikAcik = v), uygula()))),
      sira(el("span", "etiket", L("Koyuken")), secim(otoSecenek(koyuPaletler()), Tema.otomatikKoyu, (v) => ((Tema.otomatikKoyu = v), uygula()))),
    );
    oto.hidden = Tema.ad !== otomatik;

    const yazi = el("select", "secim");
    for (const tur of ["serif", "sans", "mono"] as YaziTuru[]) {
      const g = el("optgroup");
      g.label = yaziTuruAdi(tur);
      for (const y of yaziTipleri().filter((y) => y.kind === tur)) {
        const o = el("option", "", `${y.title}  ·  ${y.note}${y.bundled ? "" : "  · Windows"}`);
        o.value = y.title;
        o.selected = y.title === Yazi.ad;
        g.append(o);
      }
      yazi.append(g);
    }
    yazi.addEventListener("change", () => {
      Yazi.ad = yazi.value;
      uygula();
      ornek.style.fontFamily = "var(--govde)";
    });
    const punto = el("input", "kaydirac");
    punto.type = "range";
    punto.min = "14";
    punto.max = "30";
    punto.step = "1";
    punto.value = String(Yazi.punto);
    const puntoYazi = el("span", "etiket-deger", String(Yazi.punto));
    punto.addEventListener("input", () => {
      Yazi.punto = Number(punto.value);
      puntoYazi.textContent = punto.value;
      uygula();
    });
    const ornek = el(
      "div",
      "yazi-ornek",
      L("Sabahın ilk ışığında masaya oturdum. Çayın buğusu cama vurdu; kalem, söyleyeceklerini benden önce biliyor gibiydi. Yazmak, biraz da beklemeyi öğrenmekmiş."),
    );

    return [
      bolum(L("Tema")),
      el("div", "tema-izgara", [karo(null)]),
      oto,
      el("h4", "ayar-alt", L("Açık")),
      el("div", "tema-izgara", acikPaletler().map(karo)),
      el("h4", "ayar-alt", L("Koyu")),
      el("div", "tema-izgara", koyuPaletler().map(karo)),
      ...this.zeminBolumu(),
      bolum(L("Yazı tipi")),
      kutu(
        sira(yazi),
        sira(
          el("span", "etiket", L("Boyut")),
          punto,
          puntoYazi,
          dugme(L("Varsayılan"), "sessiz", () => {
            Yazi.punto = varsayilanPunto;
            uygula();
            this.yenile();
          }),
        ),
        ornek,
        not(L("Ctrl + ve Ctrl - ile de büyütüp küçültebilirsin; Ctrl 0 varsayılana döner.")),
      ),
    ];
  }

  // MARK: Zemin

  private zeminBolumu(): Node[] {
    const secili = ZeminAyar.seciliID;
    const renk = zeminRengi();
    const k = ZeminAyar.yogunluk;
    const anahtar = renk.anahtar + k;
    if (onizlemeAnahtari !== anahtar) {
      onizlemeAnahtari = anahtar;
      onizlemeler.clear();
    }
    const bekleyen: [Zemin, HTMLCanvasElement][] = [];
    const karo = (id: string, baslik: string, notu: string) => {
      const d = el("button", "zemin-karo" + (secili === id ? " secili" : ""));
      d.type = "button";
      d.title = notu;
      const c = el("canvas", "zemin-onizleme");
      c.width = 188;
      c.height = 118;
      if (id !== KAPALI_ZEMIN) {
        const hazir = onizlemeler.get(id);
        if (hazir) c.getContext("2d")!.drawImage(hazir, 0, 0);
        else bekleyen.push([id as Zemin, c]);
      }
      d.append(c, el("div", "zemin-ad", baslik));
      d.addEventListener("click", () => {
        if (ZeminAyar.seciliID === id) return;
        ZeminAyar.secili = id === KAPALI_ZEMIN ? null : (id as Zemin);
        this.yenile();
      });
      return d;
    };
    const izgara = el("div", "zemin-izgara", [karo(KAPALI_ZEMIN, L("Kapalı"), L("Düz kâğıt; hiçbir şey kıpırdamaz."))]);
    for (const z of zeminler) izgara.append(karo(z, zeminBasligi(z), zeminNotu(z)));
    // Önizlemeler birer birer çizilir (pencere açılırken takılmasın).
    const sonraki = () => {
      const is = bekleyen.shift();
      if (!is) return;
      const [z, c] = is;
      if (!c.isConnected && !izgara.isConnected) return;
      ZeminCizici.onizleme(z, renk, k, c);
      const kopya = el("canvas");
      kopya.width = c.width;
      kopya.height = c.height;
      kopya.getContext("2d")!.drawImage(c, 0, 0);
      onizlemeler.set(z, kopya);
      setTimeout(sonraki, 0);
    };
    setTimeout(sonraki, 30);
    const z = ZeminAyar.secili;
    const kaydirac = (deger: number, a: number, b: number, degisti: (v: number) => void, birakinca: () => void) => {
      const i = el("input", "kaydirac");
      i.type = "range";
      i.min = String(a);
      i.max = String(b);
      i.step = "0.01";
      i.value = String(deger);
      i.disabled = !z;
      i.addEventListener("input", () => degisti(Number(i.value)));
      i.addEventListener("change", birakinca);
      return i;
    };
    return [
      bolum(L("Zemin")),
      izgara,
      not(z ? `${zeminBasligi(z)}: ${zeminNotu(z)}` : L("Zemin kapalı: düz kâğıt.")),
      kutu(
        sira(
          el("span", "etiket", L("Yoğunluk")),
          // Önizlemeler bırakınca yeniden çizilir.
          kaydirac(k, 0.3, 1.6, (v) => (ZeminAyar.yogunluk = v), () => this.yenile()),
          dugme(L("Varsayılan"), "sessiz", () => {
            ZeminAyar.yogunluk = 1;
            this.yenile();
          }),
        ),
        sira(
          el("span", "etiket", L("Hız")),
          kaydirac(ZeminAyar.hiz, 0.3, 2.5, (v) => (ZeminAyar.hiz = v), () => {}),
          dugme(L("Varsayılan"), "sessiz", () => {
            ZeminAyar.hiz = 1;
            this.yenile();
          }),
        ),
        not(L("Zemin, pencere arka plandayken durur; “Hareketi azalt” açıksa neredeyse durağandır, Okur Gözü'nde solar.")),
      ),
    ];
  }

  // MARK: Yazım & Claude

  private claude(): Node[] {
    const durum = el("div", "claude-durum");
    const sonuc = not("");
    const ciz = () => {
      durum.replaceChildren(
        Claude.yol
          ? el("span", "iyi", "● " + L("Claude Code bulundu: %@", Claude.yol))
          : el("span", "kotu", "● " + L("Claude Code bu bilgisayarda bulunamadı")),
      );
    };
    ciz();
    const dene = dugme(L("Bağlantıyı dene"), "ikincil", async () => {
      await Claude.bul();
      ciz();
      sonuc.textContent = L("deneniyor…");
      sonuc.textContent = await baglantiyiDene();
    });

    const kuralListesi = el("div", "liste");
    const kurallariCiz = () => {
      kuralListesi.replaceChildren(
        ...(Rules.all.length
          ? Rules.all.map((r, i) =>
              el("div", "liste-satir", [
                el("span", "", ruleTitle(r)),
                dugme(L("Sil"), "sessiz", () => {
                  Rules.remove(i);
                  kurallariCiz();
                }),
              ]),
            )
          : [not(L("Henüz kural yok"))]),
      );
    };
    kurallariCiz();
    const dokunmaListesi = el("div", "liste");
    const dokunmaCiz = () => {
      dokunmaListesi.replaceChildren(
        ...(Touch.all.length
          ? Touch.all.map((p, i) =>
              el("div", "liste-satir", [
                el("span", "", touchTitle(p)),
                dugme(L("Sil"), "sessiz", () => {
                  Touch.remove(i);
                  dokunmaCiz();
                }),
              ]),
            )
          : [not(L("Henüz yok (fn Z ile geri alınanlar buraya yazılır)"))]),
      );
    };
    dokunmaCiz();

    const out: Node[] = [
      bolum(L("Claude Code")),
      kutu(
        durum,
        not(L("Düzeltme ve ilham için Sagitta, bu bilgisayardaki Claude Code'u görünmeden çalıştırır. Kendi Claude aboneliğin kullanılır; Sagitta ayrıca ücret almaz, API anahtarı istemez.")),
        sira(dene, dugme(L("Kurulum Sihirbazı…"), "sessiz", () => this.b.kurulumuAc())),
        sonuc,
      ),
      bolum(L("Kurallar")),
      kutu(kuralListesi, not(L("Yeni kural: İleri modda ⌫ ile not aç → “kural: /sy yazınca …”"))),
      bolum(L("Dokunma sözlüğü")),
      kutu(dokunmaListesi, not(L("Silmek için tıkla: Claude bunu yine düzeltebilir"))),
    ];
    if (paketAcik("dini")) {
      out.push(bolum(L("Hazır kalıplar (Dinî paket)")), kutu(el("div", "liste", kaliplar.map((k) => el("div", "liste-satir soluk", kalipBasligi(k))))));
    }
    return out;
  }

  // MARK: Sesler

  private sesler(): Node[] {
    const satir = (id: string, ad: string) => {
      const b = el("button", "ses-satir" + (TusSesi.packID === id ? " secili" : ""), [el("span", "ses-isaret", TusSesi.packID === id ? "●" : ""), ad]);
      b.type = "button";
      b.addEventListener("click", () => {
        TusSesi.packID = id;
        void TusSesi.preview();
        this.yenile();
      });
      return b;
    };
    const liste = kutu(satir(KAPALI, L("Kapalı — sessiz yazış")));
    for (const k of ["Mekanik", "Daktilo", "Yumuşak"] as Kategori[]) {
      liste.append(el("div", "ses-kategori", kategoriAdi(k)));
      for (const p of tusPaketleri().filter((p) => p.category === k)) liste.append(satir(p.id, p.title));
    }
    const duzey = secim(duzeyler.map(([a]) => [a, duzeyAdi(a)] as [string, string]), TusSesi.volumeName, (v) => (TusSesi.volumeName = v));
    return [
      bolum(L("Tuş sesi")),
      liste,
      bolum(L("Ses düzeyi")),
      kutu(
        sira(duzey, dugme(L("Dinle"), "ikincil", () => void TusSesi.preview())),
        anahtar(L("Her tuşta aynı ses"), L("Harf, boşluk, Enter ve silme aynı tek sesi çıkarır; bırakma sesi yoktur."), TusSesi.uniform, (v) => (TusSesi.uniform = v)),
      ),
      bolum(L("İleri mod sesleri")),
      kutu(
        anahtar(ozellikBilgisi("sayoZili")[0], ozellikBilgisi("sayoZili")[1], acik("sayoZili"), (v) => ozellikAyarla("sayoZili", v)),
        not(L("Zil yerelde üretilir ve tuş sesi düzeyine uyar; tuş sesi “Kapalı”yken o da susar.")),
      ),
      not(L("Tuş sesleri gerçek mekanik klavye kayıtlarıdır (Mechvibes, MIT lisansı).")),
      ...this.muzikBolumu(),
    ];
  }

  // MARK: Müzik

  private muzikBolumu(): Node[] {
    const ruh = secim(
      [["otomatik", L("Otomatik (yazma hızı ve duygudan)")] as [string, string], ...duygular.map((d) => [d, duyguAdi(d)] as [string, string])],
      Muzik.mod,
      (v) => {
        Muzik.mod = v;
        if (!Muzik.acik) Muzik.acik = true;
        this.yenile();
      },
    );
    const duzey = secim(muzikDuzeyleri.map(([a]) => [a, duzeyAdi(a)] as [string, string]), Muzik.duzeyAdi, (v) => (Muzik.duzeyAdi = v));
    return [
      bolum(L("Müzik")),
      kutu(
        anahtar(L("Müzik Çal"), L("Müzik çal, yine fn M ile kapat"), Muzik.acik, (v) => {
          Muzik.acik = v;
        }),
        sira(el("span", "etiket", L("Ruh hâli")), ruh),
        sira(el("span", "etiket", L("Ses düzeyi")), duzey),
        anahtar(L("Yağmur dokusu"), "", Muzik.yagmur, (v) => (Muzik.yagmur = v)),
        anahtar(L("Duyguyu Claude seçsin (haiku, birkaç dakikada bir)"), "", Muzik.claudeDuygu, (v) => (Muzik.claudeDuygu = v)),
      ),
      el("h4", "ayar-alt", L("Tidal kodu")),
      kutu(
        anahtar(L("Kendi Kodumu Çal"), "", Muzik.kendiKod, (v) => {
          Muzik.kendiKod = v;
          if (v && !Muzik.acik) Muzik.acik = true;
        }),
        sira(dugme(L("Çalan Kodu Göster"), "ikincil", calanKoduGoster), dugme(L("Kod Dosyasını Aç…"), "ikincil", () => void kodDosyasiniAc())),
      ),
    ];
  }

  // MARK: Özellikler ve paketler

  private ozellikler(): Node[] {
    return [
      ...ozellikGruplari().flatMap(([ad, liste]) => [
        bolum(ad),
        kutu(...liste.map((o: Ozellik) => anahtar(ozellikBilgisi(o)[0], ozellikBilgisi(o)[1], acik(o), (v) => ozellikAyarla(o, v)))),
      ]),
      bolum(L("Paketler")),
      kutu(
        ...paketler.map((p) =>
          anahtar(paketBasligi(p), paketAciklamasi(p), paketAcik(p), (v) => {
            paketAyarla(p, v);
            this.b.gorunumDegisti();
          }),
        ),
        not(L("İstersen Sagitta'ya kişisel bir katman ekleyebilirsin. Hiçbiri zorunlu değil; sonra Ayarlar → Özellikler'den açıp kapatırsın.")),
      ),
    ];
  }

  // MARK: Kısayollar

  private kisayollar(): Node[] {
    const tus = secim<"alt" | "ctrlshift">(
      [
        ["alt", L("Alt + harf (önerilen)")],
        ["ctrlshift", L("Ctrl + Shift + harf")],
      ],
      Ayar.str("kisayolTusu") === "ctrlshift" ? "ctrlshift" : "alt",
      (v) => {
        Ayar.set("kisayolTusu", v);
        this.yenile();
      },
    );
    return [
      bolum(L("Sagitta kısayolları")),
      kutu(
        sira(el("span", "etiket", L("Kısayol tuşu")), tus),
        not(L("Mac'teki fn tuşunun yerine. Ctrl+Alt kullanılmaz: Türkçe klavyede AltGr ile aynıdır (@, ₺, € yazılamaz olurdu).")),
      ),
      kisayolTablosu(),
    ];
  }
}

/** Kısayol listesi (ayarlarda ve Yardım → Kısayollar'da). */
export function kisayolTablosu(): HTMLElement {
  const on = kisayolOnEki();
  const gruplar: [string, [string, string][]][] = [
    [
      L("Yazarken"),
      [
        [on + "S", L("Şimdi düzelt")],
        [on + "I", L("İlham ver")],
        [on + "Z", L("Claude'un son düzeltmesini geri al")],
        [on + "T " + L("ya da") + " F11", L("Tam ekran")],
        ["Esc", L("Kartı kapat")],
      ],
    ],
    [
      L("İleri mod ve notlar"),
      [
        [on + "D", L("İleri mod / serbest mod")],
        ["⌫", L("İleri modda not aç, yine ⌫ ile kapat")],
        ["⟦x⟧", L("Son kelimeyi sil")],
        ["⟦xx⟧", L("Son cümleyi sil")],
        ["⟦p⟧", L("Burada yeni paragraf")],
        ["⟦?⟧", L("“Buraya dön” işareti")],
      ],
    ],
    [
      L("Pencere"),
      [
        ["Ctrl+N", L("Yeni Yazı")],
        ["Ctrl+,", L("Ayarlar…")],
        ["Ctrl+\\", L("Kenar çubuğunu gizle ya da göster")],
        ["Ctrl+F", L("Bul…")],
        ["Ctrl + / Ctrl − / Ctrl+0", L("Yazıyı büyüt, küçült, varsayılana döndür")],
        ["F1", L("Sagitta Kılavuzu")],
      ],
    ],
  ];
  const t = el("div", "kisayol-tablo");
  for (const [baslik, satirlar] of gruplar) {
    t.append(el("h4", "ayar-alt", baslik));
    for (const [tus, ne] of satirlar) t.append(el("div", "kisayol-satir", [el("kbd", "", tus), el("span", "", ne)]));
  }
  return t;
}

/** Claude'a üç kelimelik küçük bir istek (en hafif model) gönderip sonucu anlatır. */
export async function baglantiyiDene(): Promise<string> {
  try {
    const r = await Claude.run("haiku", "Reply with exactly: ok", "ping", undefined, 60);
    Claude.logUsage("deneme", r);
    return L("Bağlantı kuruldu. Claude yanıt verdi.");
  } catch (e) {
    if (e instanceof ClaudeHatasi && e.tur === "bulunamadi") return L("Claude Code bulunamadı.");
    const m = String((e as Error).message ?? e).toLowerCase();
    if (m.includes("login") || m.includes("auth") || m.includes("credential")) return L("Claude Code'a giriş yapılmamış görünüyor: bir terminalde claude yazıp giriş yap.");
    if (m.includes("limit")) return L("Claude kullanım sınırına ulaşılmış görünüyor; biraz sonra yeniden dene.");
    return L("Bağlantı kurulamadı. Bir terminalde claude yazıp giriş yaptığından emin ol.") + " (" + String((e as Error).message ?? e).slice(0, 160) + ")";
  }
}
