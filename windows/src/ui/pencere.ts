// Pastel pencere (mac: PastelPencere): uygulamanın içinde, solarak açılıp kapanan bir katman.
// Ayarlar, kurulum sihirbazı, kılavuz ve kısayollar bunu kullanır.
import { L } from "../dil.ts";
import { el } from "./parcalar.ts";

const acikPencereler: PastelPencere[] = [];

export class PastelPencere {
  readonly ort = el("div", "ortu");
  readonly kutu = el("div", "pencere");
  readonly ust = el("div", "pencere-ust");
  readonly govde = el("div", "pencere-govde");
  readonly alt = el("div", "pencere-alt");
  onClose: () => void = () => {};

  constructor(
    baslik: string,
    o: { genislik?: number; kapatilir?: boolean; sinif?: string } = {},
  ) {
    const { genislik = 680, kapatilir = true, sinif = "" } = o;
    if (sinif) this.kutu.classList.add(sinif);
    this.kutu.style.width = `min(${genislik}px, calc(100vw - 48px))`;
    this.kutu.setAttribute("role", "dialog");
    this.kutu.setAttribute("aria-label", baslik);
    const b = el("div", "pencere-baslik", baslik);
    this.ust.append(b);
    if (kapatilir) {
      const x = el("button", "pencere-kapat", "×");
      x.type = "button";
      x.title = L("Kapat");
      x.addEventListener("click", () => this.kapat());
      this.ust.append(x);
      this.ort.addEventListener("mousedown", (e) => {
        if (e.target === this.ort) this.kapat();
      });
    }
    this.kutu.append(this.ust, this.govde, this.alt);
    this.ort.append(this.kutu);
    this.ort.dataset.kapatilir = kapatilir ? "1" : "0";
  }

  ac() {
    document.body.append(this.ort);
    acikPencereler.push(this);
    requestAnimationFrame(() => this.ort.classList.add("gorunur"));
    // Odak pencereye geçsin: arkadaki yazıya tuş gitmesin.
    this.kutu.tabIndex = -1;
    this.kutu.focus({ preventScroll: true });
    return this;
  }

  kapat() {
    const i = acikPencereler.indexOf(this);
    if (i >= 0) acikPencereler.splice(i, 1);
    this.ort.classList.remove("gorunur");
    setTimeout(() => this.ort.remove(), 450);
    this.onClose();
    if (acikPencereler.length === 0) document.dispatchEvent(new CustomEvent("sagitta-pencere-kapandi"));
  }

  get acik() {
    return acikPencereler.includes(this);
  }
}

/** Esc: en üstteki kapatılabilir pencereyi kapatır. */
export function ustPencereyiKapat(): boolean {
  const p = acikPencereler[acikPencereler.length - 1];
  if (!p || p.ort.dataset.kapatilir !== "1") return !!p;
  p.kapat();
  return true;
}

export const pencereAcik = () => acikPencereler.length > 0;

/** Pastel düğme. */
export function dugme(metin: string, tur: "birincil" | "ikincil" | "sessiz", tik: () => void): HTMLButtonElement {
  const b = el("button", "dugme " + tur, metin);
  b.type = "button";
  b.addEventListener("click", tik);
  return b;
}

/** Basit evet/hayır sorusu (mac: NSAlert). */
export function sor(baslik: string, aciklama: string, evet: string, hayir = L("Vazgeç")): Promise<boolean> {
  return new Promise((coz) => {
    const p = new PastelPencere(baslik, { genislik: 440, kapatilir: true, sinif: "soru" });
    p.govde.append(el("p", "", aciklama));
    let cevap = false;
    p.onClose = () => coz(cevap);
    p.alt.append(
      dugme(hayir, "sessiz", () => p.kapat()),
      dugme(evet, "birincil", () => {
        cevap = true;
        p.kapat();
      }),
    );
    p.ac();
  });
}

// MARK: - Küçük Markdown (kılavuz, lisans, gizlilik)

function satirIci(s: string): string {
  const kac = s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
  return kac
    .replace(/`([^`]+)`/g, "<code>$1</code>")
    .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
    .replace(/(^|[^*])\*([^*\s][^*]*)\*/g, "$1<em>$2</em>")
    .replace(/\[([^\]]+)\]\((https?:[^)\s]+)\)/g, '<a href="$2" data-dis="1">$1</a>');
}

/** Başlık, paragraf, madde, numaralı liste, alıntı, kod bloğu ve çizgi. */
export function markdown(md: string): HTMLElement {
  const kap = el("div", "belge");
  const satirlar = md.replace(/\r\n?/g, "\n").split("\n");
  let html = "";
  let liste: "ul" | "ol" | null = null;
  let paragraf: string[] = [];
  let kod: string[] | null = null;
  const paragrafiBitir = () => {
    if (paragraf.length) html += `<p>${satirIci(paragraf.join(" "))}</p>`;
    paragraf = [];
  };
  const listeyiBitir = () => {
    if (liste) html += `</${liste}>`;
    liste = null;
  };
  for (const ham of satirlar) {
    if (kod) {
      if (ham.startsWith("```")) {
        html += `<pre>${kod.join("\n").replace(/&/g, "&amp;").replace(/</g, "&lt;")}</pre>`;
        kod = null;
      } else kod.push(ham);
      continue;
    }
    const s = ham.trimEnd();
    if (s.startsWith("```")) {
      paragrafiBitir();
      listeyiBitir();
      kod = [];
      continue;
    }
    const h = /^(#{1,4})\s+(.*)$/.exec(s);
    const ul = /^\s*[-*]\s+(.*)$/.exec(s);
    const ol = /^\s*\d+[.)]\s+(.*)$/.exec(s);
    if (h) {
      paragrafiBitir();
      listeyiBitir();
      const d = h[1].length;
      const id = h[2].toLocaleLowerCase("tr").replace(/[^\p{L}\p{N}]+/gu, "-");
      html += `<h${d} id="${id}">${satirIci(h[2])}</h${d}>`;
    } else if (ul || ol) {
      paragrafiBitir();
      const tur = ul ? "ul" : "ol";
      if (liste !== tur) {
        listeyiBitir();
        html += `<${tur}>`;
        liste = tur;
      }
      html += `<li>${satirIci((ul ?? ol)![1])}</li>`;
    } else if (/^---+$/.test(s)) {
      paragrafiBitir();
      listeyiBitir();
      html += "<hr>";
    } else if (s.startsWith(">")) {
      paragrafiBitir();
      listeyiBitir();
      html += `<blockquote>${satirIci(s.replace(/^>\s?/, ""))}</blockquote>`;
    } else if (!s.trim()) {
      paragrafiBitir();
      listeyiBitir();
    } else {
      if (liste && /^\s{2,}/.test(ham)) {
        html = html.replace(/<\/li>$/, " " + satirIci(s.trim()) + "</li>");
        continue;
      }
      listeyiBitir();
      paragraf.push(s.trim());
    }
  }
  paragrafiBitir();
  listeyiBitir();
  kap.innerHTML = html;
  return kap;
}
