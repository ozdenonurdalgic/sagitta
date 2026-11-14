// Belgeler (kılavuz, lisans, gizlilik, sürüm notları) ve Hakkında penceresi (mac: Help.swift, About.swift).
// Arama sırası: önce Windows'a özgü belge (windows/belgeler/<dil>/), sonra mac ile ortak olan (Resources/Docs/<dil>/).
import { DilAyar, kisayolYazisi, L } from "../dil.ts";
import { yerel } from "../yerel.ts";
import { el } from "./parcalar.ts";
import { dugme, markdown, PastelPencere } from "./pencere.ts";
import { kisayolTablosu } from "./ayarlar.ts";

export async function belgeOku(ad: string): Promise<string | null> {
  const d = DilAyar.arayuz;
  const yollar = [
    ...(d !== "tr" ? [`/kaynak/BelgelerWin/${d}/${ad}.md`] : []),
    `/kaynak/BelgelerWin/${ad}.md`,
    ...(d !== "tr" ? [`/kaynak/Docs/${d}/${ad}.md`] : []),
    `/kaynak/Docs/${ad}.md`,
  ];
  for (const y of yollar) {
    try {
      const r = await fetch(y);
      if (r.ok) {
        const t = await r.text();
        if (!t.trimStart().startsWith("<")) return kisayolYazisi(t);
      }
    } catch {
      /* sonrakini dene */
    }
  }
  return null;
}

export async function belgeyiGoster(ad: string, baslik: string) {
  const p = new PastelPencere(baslik, { genislik: 760, sinif: "belge-pencere" });
  p.govde.append(el("p", "kurulum-soluk", L("yükleniyor…")));
  p.ac();
  const md = await belgeOku(ad);
  const icerik = markdown(md ?? L("Belge bulunamadı."));
  icerik.addEventListener("click", (e) => {
    const a = (e.target as HTMLElement).closest("a");
    if (a?.dataset.dis) {
      e.preventDefault();
      void yerel.ac(a.getAttribute("href")!);
    }
  });
  p.govde.replaceChildren(icerik);
}

export function kisayollariGoster() {
  const p = new PastelPencere(L("Klavye kısayolları"), { genislik: 560 });
  p.govde.append(kisayolTablosu());
  p.ac();
}

export function hakkindaGoster() {
  const p = new PastelPencere(L("Sagitta Hakkında"), { genislik: 460, sinif: "hakkinda" });
  p.govde.append(
    el("div", "kurulum-ok", "➶"),
    el("h2", "kurulum-baslik", "Sagitta"),
    el("p", "kurulum-soluk", L("Sürüm %@", "1.1 · Windows")),
    el("p", "kurulum-metin", L("Yalnızca ileri. Hatalar o an değil, sonra düzelir; sen akışta kalırsın.")),
    el("p", "kurulum-soluk", L("Claude ve Özden Onur Dalgıç")),
    el("div", "kurulum-sira orta", [
      dugme(L("Lisans Sözleşmesi"), "sessiz", () => void belgeyiGoster("LISANS", L("Lisans Sözleşmesi"))),
      dugme(L("Üçüncü Taraf Bileşenleri"), "sessiz", () => void belgeyiGoster("UCUNCU_TARAF", L("Üçüncü Taraf Bileşenleri"))),
    ]),
  );
  p.ac();
}
