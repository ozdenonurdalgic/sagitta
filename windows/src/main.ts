// Sagitta (Windows) açılışı: ayarlar → dil → tema → yazılar klasörü → editör → sihirbaz.
// Mac'teki karşılığı main.swift (AppDelegate).
import { Ayar } from "./ayarlar.ts";
import { Claude } from "./claude.ts";
import { Depo } from "./depo.ts";
import { Denetci } from "./denetci.ts";
import { DilAyar, kisayolOnEki, L } from "./dil.ts";
import { type Eylem, klavyeyiKur } from "./klavye.ts";
import { acik } from "./ozellikler.ts";
import { Rules } from "./rules.ts";
import { TusSesi } from "./ses.ts";
import { Tema, temayiUygula, varsayilanPunto, Yazi, yaziYuzleriniKur } from "./tema.ts";
import { Touch } from "./touch.ts";
import { ayarlariAc, type Sekme } from "./ui/ayarlar.ts";
import { belgeyiGoster, hakkindaGoster, kisayollariGoster } from "./ui/belge.ts";
import { kurulumuAc, kurulumTamam, lisansKabulEdildi } from "./ui/kurulum.ts";
import { Menu } from "./ui/menu.ts";
import { el } from "./ui/parcalar.ts";
import { pencereAcik, ustPencereyiKapat } from "./ui/pencere.ts";
import { TanitimTuru } from "./ui/tur.ts";
import { pencere, yerel } from "./yerel.ts";
import { molaKartiniAc } from "./zemin.ts";
import { Muzik } from "./muzik/muzik.ts";
import { calanKoduGoster, muzikAcKapa } from "./ui/muzik.ts";
import { DisaAktarAyar, disaAktar, temizle, yazdir } from "./ui/disaaktar.ts";
import { baslik } from "./ui/parcalar.ts";

async function ac() {
  await yerel.hazirla();
  await Ayar.yukle();
  await DilAyar.yukle();
  yaziYuzleriniKur();
  temayiUygula(false);
  window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
    if (Tema.ad === "Otomatik") temayiUygula();
  });
  await Depo.hazirla();
  await Promise.all([Rules.yukle(), Touch.yukle(), Claude.bul()]);

  const kok = document.getElementById("uygulama")!;
  const ed = new Denetci();
  ed.kur(kok);
  const tur = new TanitimTuru(ed);

  const gorunumDegisti = () => {
    void ed.kenariYenile();
    ed.zemin.temaDegisti();
  };
  const ayarBag = {
    kurulumuAc: () => kurulumuAc(kurulumBag),
    durum: (m: string) => ed.status.show(m),
    gorunumDegisti,
  };
  const kurulumBag = {
    bitti: (t: boolean) => (t ? void tur.baslat() : ed.view.focus()),
    gorunumDegisti,
  };
  const ayarlar = (s: Sekme = "genel") => {
    tur.bildir("ayarlar");
    ayarlariAc(ayarBag, s);
  };
  ed.ayarlariAc = () => ayarlar();

  const kenariAcKapa = () => {
    const gizli = !document.documentElement.classList.contains("kenar-gizli");
    document.documentElement.classList.toggle("kenar-gizli", gizli);
    Ayar.set("kenarGizli", gizli);
  };
  if (Ayar.bool("kenarGizli")) document.documentElement.classList.add("kenar-gizli");

  const boyut = (d: number | null) => {
    Yazi.punto = d === null ? varsayilanPunto : Yazi.punto + d;
    temayiUygula(false);
  };

  const calistir = (e: Eylem) => {
    if (pencereAcik() && !["ayarlar", "kilavuz", "kisayollar"].includes(e)) return;
    switch (e) {
      case "duzelt":
        tur.bildir("fnS");
        void ed.checkNow();
        break;
      case "ilham":
        tur.bildir("fnI");
        void ed.inspire();
        break;
      case "geriAl":
        tur.bildir("fnZ");
        void ed.undoClaude();
        break;
      case "tamEkran":
        void ed.toggleFocusMode();
        break;
      case "ileriMod":
        ed.toggleTypewriter();
        break;
      case "okurGozu":
        ed.okuma.toggleReader();
        break;
      case "iskelet":
        ed.okuma.toggleOutline();
        break;
      case "sesliOku":
        ed.okuma.toggleSpeech();
        break;
      case "kesikler":
        void ed.okuma.showCuts();
        break;
      case "muzik":
        ed.status.show(muzikAcKapa(), 3);
        break;
      case "derinOkuma":
        ed.derin.acKapa();
        break;
      case "disaAktar":
      case "yazdir": {
        const s = ed.current;
        if (!s) break;
        void ed.flushSave(s).then(() => {
          const metin = ed.view.state.doc.toString();
          const ad = baslik(temizle(metin)).replace(/\s+/g, " ");
          if (e === "yazdir") yazdir(metin, DisaAktarAyar.notsuz, ad);
          else disaAktar(metin, ad, (m) => ed.status.show(m, 3));
        });
        break;
      }
      case "yeniYazi":
        void ed.newDocument();
        break;
      case "ayarlar":
        ayarlar();
        break;
      case "kilavuz":
        void belgeyiGoster("KILAVUZ", L("Sagitta Kılavuzu"));
        break;
      case "kisayollar":
        kisayollariGoster();
        break;
      case "kenar":
        kenariAcKapa();
        break;
      case "buyut":
        boyut(1);
        break;
      case "kucult":
        boyut(-1);
        break;
      case "olagan":
        boyut(null);
        break;
      case "kapat":
        break;
    }
  };

  const menu = new Menu(() => {
    const on = kisayolOnEki();
    return [
      { baslik: L("Yeni Yazı"), ipucu: "Ctrl+N", tik: () => calistir("yeniYazi") },
      { baslik: L("Dışa Aktar…"), ipucu: "Ctrl+Shift+E", tik: () => calistir("disaAktar") },
      { baslik: L("Yazdır…"), ipucu: "Ctrl+P", tik: () => calistir("yazdir") },
      { baslik: L("Yazılar Klasörünü Göster"), tik: () => void yerel.klasoruGoster(Depo.kok) },
      { ayrac: true, baslik: "" },
      { baslik: L("Şimdi düzelt"), ipucu: on + "S", tik: () => calistir("duzelt") },
      { baslik: L("İlham ver"), ipucu: on + "I", tik: () => calistir("ilham") },
      { baslik: L("Claude'un son düzeltmesini geri al"), ipucu: on + "Z", tik: () => calistir("geriAl") },
      { baslik: L("İleri mod"), ipucu: on + "D", isaretli: () => ed.typewriter, tik: () => calistir("ileriMod") },
      ...(acik("okurGozu") ? [{ baslik: L("Okur Gözü"), ipucu: on + "R", isaretli: () => ed.okuma.reader, tik: () => calistir("okurGozu") }] : []),
      ...(acik("iskelet") ? [{ baslik: L("İskelet"), ipucu: on + "O", tik: () => calistir("iskelet") }] : []),
      ...(acik("sesliOkuma") ? [{ baslik: L("Sesli Oku"), ipucu: on + "B", tik: () => calistir("sesliOku") }] : []),
      ...(acik("kesikler") ? [{ baslik: L("Kesikler Defteri"), tik: () => calistir("kesikler") }] : []),
      { baslik: L("Derin Okuma (şaşı bakış)"), ipucu: on + "3", isaretli: () => ed.derin.acik, tik: () => calistir("derinOkuma") },
      ...(acik("temmet") ? [{ baslik: L("Yazıyı Bitir (Temmet)"), tik: () => void ed.rituel.finishPiece() }] : []),
      { ayrac: true, baslik: "" },
      { baslik: L("Müzik Çal"), ipucu: on + "M", isaretli: () => Muzik.acik, tik: () => calistir("muzik") },
      { baslik: L("Çalan Kodu Göster"), tik: calanKoduGoster },
      { baslik: L("Zemin Ayarları…"), tik: () => ayarlar("gorunum") },
      { baslik: L("Mola: Derinlik Kartı…"), tik: molaKartiniAc },
      { baslik: L("Tam ekran"), ipucu: "F11", tik: () => calistir("tamEkran") },
      { baslik: L("Kenar çubuğunu gizle ya da göster"), ipucu: "Ctrl+\\", tik: kenariAcKapa },
      { ayrac: true, baslik: "" },
      { baslik: L("Ayarlar…"), ipucu: "Ctrl+,", tik: () => ayarlar() },
      { baslik: L("Kurallar ve dokunma sözlüğü…"), tik: () => ayarlar("claude") },
      { ayrac: true, baslik: "" },
      { baslik: L("Sagitta Kılavuzu"), ipucu: "F1", tik: () => calistir("kilavuz") },
      { baslik: L("Klavye kısayolları"), ipucu: "Ctrl+/", tik: kisayollariGoster },
      { baslik: L("Tanıtım Turu"), tik: () => void tur.baslat() },
      { baslik: L("Kurulum Sihirbazı…"), tik: () => kurulumuAc(kurulumBag) },
      { ayrac: true, baslik: "" },
      { baslik: L("Gizlilik"), tik: () => void belgeyiGoster("GIZLILIK", L("Gizlilik")) },
      { baslik: L("Sürüm Notları"), tik: () => void belgeyiGoster("SURUM_NOTLARI", L("Sürüm Notları")) },
      { baslik: L("Sagitta Hakkında"), tik: hakkindaGoster },
    ];
  });
  const yeni = el("button", "kenar-yeni", "+");
  yeni.type = "button";
  yeni.title = L("Yeni Yazı") + " (Ctrl+N)";
  yeni.addEventListener("click", () => calistir("yeniYazi"));
  ed.kenar.ust.append(menu.dugme, el("div", "kenar-ad", "Sagitta"), yeni);
  // Kenar çubuğu gizliyken menü düğmesi sayfanın köşesinde kalsın.
  const koseMenu = el("button", "kose-menu");
  koseMenu.type = "button";
  koseMenu.title = L("Kenar çubuğunu gizle ya da göster");
  koseMenu.innerHTML = menu.dugme.innerHTML;
  koseMenu.addEventListener("click", kenariAcKapa);
  ed.sayfa.append(koseMenu);

  klavyeyiKur(calistir, () => {
    if (menu.acikMi) {
      menu.kapat();
      return true;
    }
    if (ustPencereyiKapat()) return true;
    if (ed.dismissCard()) return true;
    return tur.esc();
  }, () => !pencereAcik() && ed.okuma.pauseSpeech());

  // Tuş sesi: yazı alanındaki her basış ve bırakış (kısayollar ve pencereler hariç).
  const tusSesi = (e: KeyboardEvent, down: boolean) => {
    if (pencereAcik() || e.ctrlKey || e.metaKey || (e.altKey && !e.getModifierState("AltGraph"))) return;
    if (!(e.target as HTMLElement | null)?.closest?.(".cm-content")) return;
    if (["Shift", "Control", "Alt", "Meta", "CapsLock", "Tab", "Escape"].includes(e.key) || e.key.startsWith("Arrow") || /^F\d+$/.test(e.key)) return;
    TusSesi.handle(e.code, down, e.repeat);
    // Zemin yazıya tepki versin (dalga kabarır, su halkası, mürekkep damlası).
    if (down) {
      ed.zemin.nudge();
      Muzik.yazildi(e);
    }
  };
  window.addEventListener("keydown", (e) => tusSesi(e, true));
  window.addEventListener("keyup", (e) => tusSesi(e, false));

  await pencere.kapanisiYakala(() => ed.finishAll());
  Muzik.hazirla();
  await ed.openInitial();
  await pencere.goster();
  ed.view.focus();
  if (!kurulumTamam() || !lisansKabulEdildi()) {
    setTimeout(() => kurulumuAc(kurulumBag, kurulumTamam() ? "lisans" : "hosgeldin"), 600);
  } else if (ed.typewriter) {
    ed.status.show(L("İleri mod: yalnızca ileri · ⌫ not açar · fn D serbest"), 4);
  }
}

ac().catch((e) => {
  console.error(e);
  document.body.textContent = "Sagitta açılamadı: " + String(e);
  void pencere.goster();
});
