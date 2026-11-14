// Küçük arayüz parçaları (mac: Tween.swift'teki StatusLabel, InspirationCard; Editor.swift'teki kenar çubuğu).
import { L, tarihBicimi } from "../dil.ts";
import { isBismillahSatiri } from "../tema.ts";
import type { BelgeBilgi } from "../yerel.ts";

/** Element kısayolu. */
export function el<K extends keyof HTMLElementTagNameMap>(
  etiket: K,
  sinif = "",
  icerik?: string | Node | (string | Node)[],
): HTMLElementTagNameMap[K] {
  const e = document.createElement(etiket);
  if (sinif) e.className = sinif;
  if (icerik !== undefined) for (const c of Array.isArray(icerik) ? icerik : [icerik]) e.append(c);
  return e;
}

/** Köşedeki kısa durum yazısı: yumuşakça belirir, kendiliğinden söner. */
export class DurumYazisi {
  readonly kok = el("div", "durum");
  private jeton = 0;

  show(metin: string, saniye: number | null = 2.5) {
    const benim = ++this.jeton;
    if (!metin) {
      this.hide();
      return;
    }
    this.kok.textContent = metin;
    this.kok.classList.add("gorunur");
    if (saniye !== null) {
      setTimeout(() => {
        if (this.jeton === benim) this.kok.classList.remove("gorunur");
      }, saniye * 1000);
    }
  }

  hide() {
    this.jeton++;
    this.kok.classList.remove("gorunur");
  }
}

/** İlham kartı: alttan yumuşakça belirir; yazınca hafifçe söner; tıklayınca ya da Esc ile kapanır. */
export class IlhamKarti {
  readonly kok = el("div", "kart");
  private yazi = el("div", "kart-yazi");
  isShown = false;
  isThinking = false;

  constructor() {
    this.kok.append(this.yazi);
    this.kok.addEventListener("mousedown", (e) => {
      e.preventDefault();
      this.hide();
    });
  }

  showThinking(metin = L("ilham geliyor…")) {
    this.isThinking = true;
    this.yazi.textContent = metin;
    this.kok.classList.add("nefes");
    this.appear();
  }

  show(metin: string) {
    this.isThinking = false;
    this.kok.classList.remove("nefes");
    this.yazi.classList.add("sonuk");
    setTimeout(() => {
      this.yazi.textContent = metin;
      this.yazi.classList.remove("sonuk");
    }, 350);
    this.appear();
  }

  dim() {
    if (!this.isShown || this.isThinking) return;
    this.kok.classList.add("los");
  }

  hide() {
    if (!this.isShown) return;
    this.isShown = false;
    this.isThinking = false;
    this.kok.classList.remove("gorunur", "nefes", "los");
  }

  private appear() {
    this.isShown = true;
    this.kok.classList.remove("los");
    this.kok.classList.add("gorunur");
  }
}

/** Yazının kenar çubuğundaki başlığı: bismillah olmayan ilk dolu satır. */
export function baslik(bas: string): string {
  for (const satir of bas.split("\n")) {
    const t = satir.trim();
    if (!t || isBismillahSatiri(t)) continue;
    return [...t].slice(0, 40).join("");
  }
  return L("Yeni yazı");
}

/** Sol kenar çubuğu: yazılar, en son değiştirilen başta. */
export class KenarCubugu {
  readonly kok = el("aside", "kenar");
  readonly ust = el("div", "kenar-ust");
  private liste = el("div", "kenar-liste");
  private secili: string | null = null;
  onSelect: (yol: string) => void = () => {};

  constructor() {
    this.kok.append(this.ust, this.liste);
    this.liste.setAttribute("role", "listbox");
  }

  doldur(belgeler: BelgeBilgi[], secili: string | null, basliklar: Map<string, string>, bitti: (yol: string) => boolean = () => false) {
    this.secili = secili;
    this.liste.replaceChildren(
      ...belgeler.map((b) => {
        const satir = el("button", "kenar-satir" + (b.yol === secili ? " secili" : ""));
        satir.type = "button";
        satir.setAttribute("role", "option");
        const ad = el("div", "kenar-baslik", basliklar.get(b.yol) ?? baslik(b.bas));
        if (bitti(b.yol)) ad.append(el("span", "kenar-bitti", " ✓"));
        const tarih = el("div", "kenar-tarih", tarihBicimi(new Date(b.degisme), { day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }));
        satir.append(ad, tarih);
        satir.addEventListener("click", () => this.onSelect(b.yol));
        satir.dataset.yol = b.yol;
        return satir;
      }),
    );
  }

  sec(yol: string | null) {
    this.secili = yol;
    for (const s of this.liste.children) (s as HTMLElement).classList.toggle("secili", (s as HTMLElement).dataset.yol === yol);
  }

  get seciliYol() {
    return this.secili;
  }
}
