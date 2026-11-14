// Kurulum sihirbazı (mac: Onboarding.swift): hoş geldin, lisans, Claude Code, gizlilik, görünüm,
// paketler, klavye, hazır. Seçimler ayarlarda: "kurulumTamam", "lisansSurumu".
import { Ayar } from "../ayarlar.ts";
import { Claude } from "../claude.ts";
import { type Dil, dilAdi, DilAyar, diller, kisayolOnEki, L } from "../dil.ts";
import { paketAciklamasi, paketAcik, paketAyarla, paketBasligi, paketler } from "../ozellikler.ts";
import { acikPaletler, gorunenAd, koyuPaletler, otomatik, Tema, temayiUygula, Yazi, yaziTipleri } from "../tema.ts";
import { duzeyAdi, duzeyler, KAPALI, paketler as tusPaketleri, TusSesi } from "../ses.ts";
import { yerel } from "../yerel.ts";
import { baglantiyiDene } from "./ayarlar.ts";
import { belgeOku } from "./belge.ts";
import { el } from "./parcalar.ts";
import { dugme, markdown, PastelPencere, sor } from "./pencere.ts";

export const lisansSurumu = "1.0";
export const kurulumTamam = () => Ayar.bool("kurulumTamam");
export const lisansKabulEdildi = () => Ayar.str("lisansSurumu") === lisansSurumu;

type Adim = "hosgeldin" | "lisans" | "claude" | "gizlilik" | "gorunum" | "paketler" | "klavye" | "hazir";
const adimlar: Adim[] = ["hosgeldin", "lisans", "claude", "gizlilik", "gorunum", "paketler", "klavye", "hazir"];

const KURULUM_KOMUTU = "irm https://claude.ai/install.ps1 | iex";
const GIT_KOMUTU = "winget install --id Git.Git -e";

export interface KurulumBaglanti {
  bitti(tur: boolean): void;
  gorunumDegisti(): void;
}

let acik: PastelPencere | null = null;

export function kurulumuAc(b: KurulumBaglanti, baslangic: Adim = "hosgeldin") {
  if (acik?.acik) return;
  const p = new PastelPencere(L("Sagitta'ya Hoş Geldin"), { genislik: 680, kapatilir: false, sinif: "kurulum" });
  acik = p;
  let sira = adimlar.indexOf(baslangic);
  let lisansOnay = lisansKabulEdildi();
  const noktalar = el("div", "kurulum-noktalar");
  const geri = dugme(L("Geri"), "sessiz", () => git(sira - 1));
  const ileri = dugme(L("İleri"), "birincil", () => void ileriGit());
  const bos = el("div", "bosluk");
  p.alt.append(noktalar, bos, geri, ileri);

  const baslik = (s: string) => el("h2", "kurulum-baslik", s);
  const metin = (s: string) => el("p", "kurulum-metin", s);
  const soluk = (s: string) => el("p", "kurulum-soluk", s);
  const kod = (s: string) => {
    const k = el("div", "kurulum-kod", [el("code", "", s)]);
    k.append(
      dugme(L("Komutu kopyala"), "sessiz", () => {
        void navigator.clipboard?.writeText(s);
      }),
    );
    return k;
  };

  async function ileriGit() {
    const a = adimlar[sira];
    if (a === "lisans") {
      if (!lisansOnay) return;
      Ayar.set("lisansSurumu", lisansSurumu);
    }
    if (a === "hazir") return bitir(false);
    git(sira + 1);
  }

  function bitir(tur: boolean) {
    // Paket seçimi açıkça yazılsın.
    for (const pk of paketler) paketAyarla(pk, paketAcik(pk));
    Ayar.set("kurulumTamam", true);
    void Ayar.kaydet();
    p.kapat();
    setTimeout(() => b.bitti(tur), 450);
  }

  function sayfa(a: Adim): Node[] {
    switch (a) {
      case "hosgeldin": {
        const dil = el("select", "secim");
        for (const d of diller) {
          const o = el("option", "", dilAdi[d]);
          o.value = d;
          o.selected = d === DilAyar.seciliArayuz;
          dil.append(o);
        }
        const dilNotu = soluk("");
        dil.addEventListener("change", async () => {
          DilAyar.seciliArayuz = dil.value as Dil;
          DilAyar.yazi = dil.value as Dil;
          if (dil.value !== DilAyar.arayuz) {
            await Ayar.kaydet();
            await yerel.yenidenBaslat();
          }
        });
        return [
          el("div", "kurulum-ok", "➶"),
          baslik(L("Sagitta'ya hoş geldin")),
          metin(L("Sagitta, Türkçe yazanlar için sakin bir yazı masası. Sen yaz; Sagitta, yazım hatalarını ve eksik harfleri arkadan sessizce düzeltir.")),
          metin(L("Sagitta senin yerine asla yazmaz: cümleni tamamlamaz, metin önermez. Yalnızca harflerini düzeltir, istersen bir soru sorar ve kenara çekilir.")),
          el("div", "kurulum-sira", [el("span", "etiket", "Dil · Language · Dil"), dil]),
          dilNotu,
          soluk(L("Birkaç küçük adımda her şeyi hazırlayalım.")),
        ];
      }
      case "lisans": {
        const kutu = el("div", "kurulum-belge");
        void belgeOku("LISANS").then((md) => kutu.replaceChildren(markdown(md ?? L("Lisans metni bulunamadı. Uygulamayı yeniden kurmayı dene."))));
        const onay = el("label", "kurulum-onay");
        const c = el("input");
        c.type = "checkbox";
        c.checked = lisansOnay;
        c.addEventListener("change", () => {
          lisansOnay = c.checked;
          ileri.disabled = !lisansOnay;
        });
        onay.append(c, " " + L("Sözleşmeyi okudum ve kabul ediyorum"));
        const red = dugme(L("Kabul etmiyorum"), "sessiz", async () => {
          if (await sor(L("Sagitta kapansın mı?"), L("Sözleşmeyi kabul etmeden Sagitta kullanılamıyor. Fikrini değiştirirsen, bir dahaki açılışta sözleşme yeniden karşına gelir."), L("Sagitta'dan Çık"), L("Geri dön"))) {
            Ayar.set("lisansSurumu", null);
            await Ayar.kaydet();
            await yerel.cik();
          }
        });
        return [
          baslik(L("Lisans Sözleşmesi")),
          soluk(L("Sagitta'yı kullanmadan önce lütfen oku. Metne her zaman menüden dönebilirsin.")),
          kutu,
          el("div", "kurulum-sira", [onay, el("div", "bosluk"), red]),
        ];
      }
      case "claude": {
        const durum = el("div", "kurulum-durum");
        const ciz = () => {
          if (Claude.yol) {
            const sonuc = soluk(L("Bağlantıyı dene: Claude'a üç kelimelik küçük bir istek gider (en hafif model)."));
            durum.replaceChildren(
              el("div", "iyi", "● " + L("Claude Code bulundu: %@", Claude.yol)),
              el("div", "kurulum-sira", [
                dugme(L("Bağlantıyı dene"), "ikincil", async () => {
                  sonuc.textContent = L("deneniyor…");
                  sonuc.textContent = await baglantiyiDene();
                }),
              ]),
              sonuc,
              soluk(L("Giriş yapmadıysan bir terminalde (PowerShell) bir kez claude yazıp hesabınla giriş yap.")),
            );
          } else {
            durum.replaceChildren(
              el("div", "kotu", "● " + L("Claude Code bu bilgisayarda bulunamadı")),
              metin(L("Kurmak için Başlat menüsünden PowerShell'i aç, şu komutu yapıştırıp Enter'a bas:")),
              kod(KURULUM_KOMUTU),
              metin(L("Claude Code, Windows'ta Git'e de ihtiyaç duyar. Git yoksa aynı yere şunu yaz:")),
              kod(GIT_KOMUTU),
              metin(L("Kurulum bitince PowerShell'de claude yaz ve Claude hesabınla giriş yap. Sonra buraya dönüp yeniden kontrol et.")),
              el("div", "kurulum-sira", [
                dugme(L("Yeniden kontrol et"), "birincil", async () => {
                  await Claude.bul();
                  ciz();
                  ileri.textContent = Claude.yol ? L("İleri") : L("Şimdilik atla");
                }),
              ]),
            );
          }
        };
        ciz();
        return [
          baslik("Claude Code"),
          metin(L("Düzeltme ve ilham için Sagitta, bu bilgisayardaki Claude Code'u görünmeden çalıştırır. Kendi Claude aboneliğin kullanılır; Sagitta ayrıca ücret almaz, API anahtarı istemez.")),
          durum,
          soluk(L("Atlarsan Sagitta yine çalışır; yalnızca düzeltme ve ilham yerine köşede kısa bir durum yazısı görürsün. Bu adıma Ayarlar → Genel → Kurulum Sihirbazı'ndan dönebilirsin.")),
        ];
      }
      case "gizlilik": {
        const maddeler = [
          L("Yazıların bu bilgisayarda, kendi klasöründe düz metin olarak durur. Her kayıt o klasördeki yerel bir **git** geçmişine işlenir; hiçbir yere yüklenmez."),
          L("Düzeltme için yalnızca **son kontrolden beri yeni yazdığın kısım** (ve anlam için hemen öncesinden kısa bir parça) senin Claude Code'un üzerinden Anthropic'e gider."),
          L("İlham yalnızca sen istediğinde (fn I) gider; o zaman imlecin çevresi gönderilir."),
          L("Gönderilenler Anthropic'in kendi koşullarına ve gizlilik politikasına tabidir. Sagitta'nın Anthropic'le bir bağı yoktur."),
          L("Sagitta başka hiçbir şey toplamaz: telemetri yok, analiz yok, reklam yok, hesap yok. Token sayıları yalnızca kendi klasöründe tutulur."),
        ];
        return [baslik(L("Gizlilik")), markdown(maddeler.map((m) => "- " + m).join("\n"))];
      }
      case "gorunum": {
        const izgara = el("div", "tema-izgara kucuk");
        const ciz = () => {
          izgara.replaceChildren(
            ...[otomatik, ...acikPaletler().map((x) => x.name), ...koyuPaletler().map((x) => x.name)].map((ad) => {
              const d = el("button", "tema-karo" + (Tema.ad === ad ? " secili" : ""));
              d.type = "button";
              const pp = acikPaletler().concat(koyuPaletler()).find((x) => x.name === ad) ?? Tema.palet;
              const o = el("div", "tema-ornek");
              o.style.background = pp.paper;
              o.style.color = pp.ink;
              const nokta = el("span", "tema-nokta");
              nokta.style.background = pp.accent;
              o.append(el("span", "tema-aa", "Aa"), nokta);
              d.append(o, el("div", "tema-ad", gorunenAd(ad)));
              d.addEventListener("click", () => {
                Tema.ad = ad;
                temayiUygula();
                b.gorunumDegisti();
                ciz();
              });
              return d;
            }),
          );
        };
        ciz();
        const yazi = el("select", "secim");
        for (const y of yaziTipleri()) {
          const o = el("option", "", `${y.title}  ·  ${y.note}`);
          o.value = y.title;
          o.selected = y.title === Yazi.ad;
          yazi.append(o);
        }
        yazi.addEventListener("change", () => {
          Yazi.ad = yazi.value;
          temayiUygula();
          b.gorunumDegisti();
        });
        const ornek = el("div", "kurulum-ornek");
        ornek.innerHTML = "";
        ornek.append(
          L("Bugün çok "),
          el("span", "taze", L("güzel")),
          L(" bir gün; kalem kâğıda yavaşça dokunuyor. "),
          el("span", "not-ornek", L("⟦yavaşça yerine usulca⟧")),
        );
        const ses = el("select", "secim");
        for (const [id, ad] of [[KAPALI, L("Kapalı — sessiz yazış")], ...tusPaketleri().map((p) => [p.id, p.title])]) {
          const o = el("option", "", ad);
          o.value = id;
          o.selected = id === TusSesi.packID;
          ses.append(o);
        }
        ses.addEventListener("change", () => {
          TusSesi.packID = ses.value;
          void TusSesi.preview();
        });
        const duzey = el("select", "secim");
        for (const [ad] of duzeyler) {
          const o = el("option", "", duzeyAdi(ad));
          o.value = ad;
          o.selected = ad === TusSesi.volumeName;
          duzey.append(o);
        }
        duzey.addEventListener("change", () => {
          TusSesi.volumeName = duzey.value;
          void TusSesi.preview();
        });
        return [
          baslik(L("Görünüm")),
          soluk(L("Seçtiğin her şey hemen uygulanır; sonra Ayarlar'dan değiştirebilirsin.")),
          izgara,
          el("div", "kurulum-sira", [el("span", "etiket", L("Yazı tipi")), yazi]),
          el("div", "kurulum-sira", [el("span", "etiket", L("Tuş sesi")), ses, duzey]),
          ornek,
        ];
      }
      case "paketler":
        return [
          baslik(L("Paketler")),
          metin(L("İstersen Sagitta'ya kişisel bir katman ekleyebilirsin. Hiçbiri zorunlu değil; sonra Ayarlar → Özellikler'den açıp kapatırsın.")),
          ...paketler.map((pk) => {
            const l = el("label", "kurulum-paket");
            const c = el("input");
            c.type = "checkbox";
            c.checked = paketAcik(pk);
            c.addEventListener("change", () => paketAyarla(pk, c.checked));
            l.append(c, el("div", "", [el("div", "kurulum-paket-ad", paketBasligi(pk)), soluk(paketAciklamasi(pk))]));
            return l;
          }),
        ];
      case "klavye": {
        const on = kisayolOnEki();
        const liste = el("div", "kisayol-tablo");
        for (const [h, ne] of [
          ["S", L("Şimdi düzelt")],
          ["I", L("İlham ver")],
          ["Z", L("Claude'un son düzeltmesini geri al")],
          ["D", L("İleri mod / serbest mod")],
          ["T", L("Tam ekran")],
        ])
          liste.append(el("div", "kisayol-satir", [el("kbd", "", on + h), el("span", "", ne)]));
        return [
          baslik(L("Klavye")),
          metin(L("Sagitta'nın kısayolları Alt tuşuyla çalışır: Alt'ı basılı tut, harfe bas. Ctrl kısayollarına (kopyala, yapıştır…) dokunmaz.")),
          liste,
          soluk(L("Sağdaki Alt (AltGr) sayılmaz; @, ₺, € gibi işaretleri yine yazarsın. İstersen Ayarlar → Kısayollar'dan Ctrl+Shift'e geçebilirsin.")),
        ];
      }
      case "hazir":
        return [
          el("div", "kurulum-ok", "➶"),
          baslik(L("Hazırsın")),
          metin(L("İstersen küçük bir turla her şeyi birlikte deneyelim. Tur ayrı bir deneme yazısında olur; gerçek yazılarına dokunmaz ve sonunda istersen silinir.")),
          el("div", "kurulum-sira orta", [
            dugme(L("Tanıtım turunu başlat"), "birincil", () => bitir(true)),
            dugme(L("Yazmaya başla"), "ikincil", () => bitir(false)),
          ]),
          soluk(L("Bu sihirbaza ve tura her zaman menüden dönebilirsin. Kılavuz: F1")),
        ];
    }
  }

  function git(i: number) {
    if (i < 0 || i >= adimlar.length) return;
    sira = i;
    const a = adimlar[i];
    noktalar.replaceChildren(...adimlar.map((_, k) => el("span", "nokta" + (k === i ? " secili" : ""))));
    geri.hidden = i === 0;
    ileri.hidden = a === "hazir";
    ileri.disabled = a === "lisans" && !lisansOnay;
    ileri.textContent =
      a === "hosgeldin" ? L("Başlayalım") : a === "lisans" ? L("Kabul et, devam et") : a === "claude" && !Claude.yol ? L("Şimdilik atla") : L("İleri");
    p.govde.classList.add("sonuk");
    setTimeout(() => {
      p.govde.replaceChildren(el("div", "kurulum-sayfa", sayfa(a)));
      p.govde.classList.remove("sonuk");
      p.govde.scrollTop = 0;
    }, 160);
  }

  git(sira);
  p.ac();
}
