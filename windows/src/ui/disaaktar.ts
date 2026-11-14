// Export.swift karşılığı: Dışa Aktar (Ctrl+Shift+E) ve Yazdır (Ctrl+P). Açık yazıyı düz metin, Markdown ya da
// PDF olarak verir; yazının kendisi her zaman Yazilar klasöründe düz .txt olarak kalır, bunlar yalnızca kopyadır.
// PDF: Windows'un yazdırma penceresinde "PDF olarak kaydet" (ya da "Microsoft Print to PDF") ile.
import { Ayar } from "../ayarlar.ts";
import { L } from "../dil.ts";
import { isTemmet } from "../takvim.ts";
import { isBismillahSatiri } from "../tema.ts";
import { pencere, yerel } from "../yerel.ts";
import { el } from "./parcalar.ts";
import { dugme, PastelPencere } from "./pencere.ts";

export type Bicim = "txt" | "md" | "pdf";
const bicimler: Bicim[] = ["txt", "md", "pdf"];
const bicimAdi = (b: Bicim) => (b === "txt" ? L("Düz metin (.txt)") : b === "md" ? "Markdown (.md)" : "PDF");

/** mac ile aynı anahtarlar: disaAktarBicim (0 txt, 1 md, 2 pdf), disaAktarNotsuz. */
export const DisaAktarAyar = {
  get bicim(): Bicim {
    return bicimler[Ayar.num("disaAktarBicim") ?? 2] ?? "pdf";
  },
  set bicim(b: Bicim) {
    Ayar.set("disaAktarBicim", bicimler.indexOf(b));
  },
  get notsuz(): boolean {
    return Ayar.bool("disaAktarNotsuz", true);
  },
  set notsuz(v: boolean) {
    Ayar.set("disaAktarNotsuz", v);
  },
};

/** ⟦…⟧ notlarını ve ⟦?⟧ işaretlerini, ardından kalan çift boşlukları temizler. */
export function temizle(s: string): string {
  return s.replace(/\s?⟦[^⟧]*⟧/gu, "").replace(/[ \t]{2,}/g, " ");
}

/** Markdown: her satır ayrı paragraf olsun diye aralarına boş satır. */
export function markdown(s: string): string {
  return (
    s
      .split("\n")
      .map((x) => x.replace(/^[ \t]+|[ \t]+$/g, ""))
      .filter(Boolean)
      .join("\n\n") + "\n"
  );
}

const dosyaAdi = (ad: string) => ad.replace(/[/\\:*?"<>|]/g, "-").trim() || "Sagitta";

/** Baskı: beyaz kâğıt, koyu mürekkep; bismillah lavanta ve ortada, temmet soluk ve ortada. */
export function yazdir(metin: string, notsuz: boolean, baslik: string) {
  const t = notsuz ? temizle(metin) : metin;
  const kap = el("div", "baski");
  for (const satir of t.split("\n")) {
    const p = el("p", isBismillahSatiri(satir) ? "baski-bismillah" : isTemmet(satir) ? "baski-temmet" : "", satir || " ");
    kap.append(p);
  }
  document.body.append(kap);
  const eskiBaslik = document.title;
  // Yazdırma penceresindeki iş adı ve önerilen PDF adı başlıktan gelir.
  document.title = dosyaAdi(baslik);
  document.documentElement.classList.add("baskida");
  const bitir = () => {
    document.documentElement.classList.remove("baskida");
    document.title = eskiBaslik;
    kap.remove();
  };
  window.addEventListener("afterprint", bitir, { once: true });
  // Yazı tipleri hazır olunca.
  void document.fonts.ready.then(() => {
    window.print();
    // Bazı WebView sürümlerinde afterprint gelmez: print() dönünce de temizle.
    setTimeout(bitir, 500);
  });
}

/** Dışa Aktar penceresi: biçim ve notlar; sonra Windows'un kayıt penceresi (PDF'te yazdırma penceresi). */
export function disaAktar(metin: string, baslik: string, durum: (m: string) => void) {
  const p = new PastelPencere(L("Dışa Aktar"), { genislik: 460, sinif: "disa-aktar" });
  let bicim = DisaAktarAyar.bicim;
  const secenekler = el("div", "secenek-listesi");
  const pdfNotu = el("p", "ayar-not", L("PDF için yazdırma penceresi açılır: yazıcı olarak “PDF olarak kaydet”i seç."));
  const ciz = () => {
    secenekler.replaceChildren(
      ...bicimler.map((b) => {
        const l = el("label", "secenek");
        const i = el("input");
        i.type = "radio";
        i.name = "bicim";
        i.checked = b === bicim;
        i.addEventListener("change", () => {
          bicim = b;
          pdfNotu.hidden = bicim !== "pdf";
        });
        l.append(i, el("span", "", bicimAdi(b)));
        return l;
      }),
    );
    pdfNotu.hidden = bicim !== "pdf";
  };
  ciz();
  const notsuzL = el("label", "secenek");
  const notsuz = el("input");
  notsuz.type = "checkbox";
  notsuz.checked = DisaAktarAyar.notsuz;
  notsuzL.append(notsuz, el("span", "", L("Notları ve ⟦?⟧ işaretlerini çıkar")));
  p.govde.append(el("p", "ayar-not", L("Yazının bir kopyası kaydedilir; asıl yazı yerinde kalır.")), el("div", "etiket", L("Biçim:")), secenekler, notsuzL, pdfNotu);
  const tamam = dugme(L("Dışa Aktar"), "birincil", async () => {
    DisaAktarAyar.bicim = bicim;
    DisaAktarAyar.notsuz = notsuz.checked;
    p.kapat();
    if (bicim === "pdf") return yazdir(metin, notsuz.checked, baslik);
    const t = notsuz.checked ? temizle(metin) : metin;
    const yol = await pencere.kayitYeri(L("Dışa Aktar"), `${dosyaAdi(baslik)}.${bicim}`, bicim);
    if (!yol) return;
    try {
      await yerel.yaz(yol, bicim === "md" ? markdown(t) : t);
      durum(L("dışa aktarıldı: %@", yol.split(/[\\/]/).pop() ?? yol));
    } catch (e) {
      durum(L("Dışa aktarılamadı") + ": " + String(e));
    }
  });
  p.alt.append(dugme(L("Vazgeç"), "sessiz", () => p.kapat()), tamam);
  p.ac();
  tamam.focus();
}
