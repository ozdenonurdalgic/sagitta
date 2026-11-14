// Müzik arayüzü: Çalan Kod penceresi (mac: MuzikKodPenceresi) ve kısayol/menü yardımcıları.
import { Depo } from "../depo.ts";
import { L } from "../dil.ts";
import { duyguAdi, duyguMu } from "../muzik/duygu.ts";
import { KOD_DOSYASI, Muzik } from "../muzik/muzik.ts";
import { birlestir, yerel } from "../yerel.ts";
import { el } from "./parcalar.ts";
import { PastelPencere } from "./pencere.ts";

/** fn M: aç/kapat; durum yazısı döner. */
export function muzikAcKapa(): string {
  Muzik.degistir();
  const m = Muzik.mod;
  const ne = m === "otomatik" ? L("otomatik") : duyguMu(m) ? duyguAdi(m).toLocaleLowerCase() : "";
  return Muzik.acik ? L("müzik: %@ · fn M kapatır", ne) : L("müzik kapandı");
}

/** Kendi kod dosyasını (yoksa oluşturup) düz metin düzenleyicide aç. */
export async function kodDosyasiniAc() {
  await Muzik.kodDosyasiHazirla();
  await yerel.metniAc(birlestir(Depo.meta, KOD_DOSYASI));
}

let kodPenceresi: PastelPencere | null = null;

const kacis = (s: string) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

/** Yorumlar soluk, dizeler renkli, dN satır adları vurgulu. */
function renklendir(s: string): string {
  return s
    .split("\n")
    .map((satir) => {
      const y = satir.indexOf("--");
      // Yorumdan önceki kısımda dizeler (tırnak içi) ve dN.
      const kod = y >= 0 ? satir.slice(0, y) : satir;
      const yorum = y >= 0 ? satir.slice(y) : "";
      const k = kacis(kod)
        .replace(/"[^"]*"/g, (m) => `<span class="kod-dize">${m}</span>`)
        .replace(/^d\d+/, (m) => `<span class="kod-ad">${m}</span>`);
      return k + (yorum ? `<span class="kod-yorum">${kacis(yorum)}</span>` : "");
    })
    .join("\n");
}

/** Çalan Kod: müziğin o anki Tidal programı, canlı. */
export function calanKoduGoster() {
  if (kodPenceresi?.acik) return;
  const p = new PastelPencere(L("Çalan Kod"), { genislik: 720, sinif: "calan-kod" });
  kodPenceresi = p;
  const pre = el("pre", "kod-metin");
  let son = "";
  const yenile = () => {
    const s = Muzik.calanKod;
    if (s === son) return;
    son = s;
    pre.innerHTML = renklendir(s);
  };
  yenile();
  const birak = Muzik.dinle(() => yenile());
  p.onClose = () => birak();
  p.govde.append(pre);
  p.ac();
}
