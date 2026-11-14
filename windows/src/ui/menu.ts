// Sagitta menüsü: sol üstteki küçük düğmeyle açılan pastel bir liste. Windows'un gri menü
// çubuğu yerine; kısayollar sağda yazar (mac'teki menü çubuğunun karşılığı).
import { L } from "../dil.ts";
import { el } from "./parcalar.ts";

export interface MenuOgesi {
  baslik: string;
  ipucu?: string;
  tik?: () => void;
  isaretli?: () => boolean;
  ayrac?: boolean;
}

export class Menu {
  readonly dugme = el("button", "menu-dugme");
  private liste = el("div", "menu-liste");
  private acik = false;

  constructor(private ogeler: () => MenuOgesi[]) {
    this.dugme.type = "button";
    this.dugme.title = L("Menü");
    this.dugme.setAttribute("aria-label", L("Menü"));
    this.dugme.innerHTML = '<svg viewBox="0 0 20 20" width="18" height="18" aria-hidden="true"><path d="M4 6h12M4 10h12M4 14h8" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" fill="none"/></svg>';
    this.dugme.addEventListener("mousedown", (e) => {
      e.preventDefault();
      this.acik ? this.kapat() : this.ac();
    });
    document.addEventListener("mousedown", (e) => {
      if (this.acik && !this.liste.contains(e.target as Node) && e.target !== this.dugme && !this.dugme.contains(e.target as Node)) this.kapat();
    });
    document.body.append(this.liste);
  }

  ac() {
    this.liste.replaceChildren(
      ...this.ogeler().map((o) => {
        if (o.ayrac) return el("div", "menu-ayrac");
        const b = el("button", "menu-oge");
        b.type = "button";
        const isaret = el("span", "menu-isaret", o.isaretli?.() ? "✓" : "");
        b.append(isaret, el("span", "menu-baslik", o.baslik), el("span", "menu-ipucu", o.ipucu ?? ""));
        b.addEventListener("click", () => {
          this.kapat();
          o.tik?.();
        });
        return b;
      }),
    );
    const r = this.dugme.getBoundingClientRect();
    this.liste.style.left = `${Math.max(8, r.left)}px`;
    this.liste.style.top = `${r.bottom + 6}px`;
    this.liste.classList.add("gorunur");
    this.acik = true;
  }

  kapat() {
    this.liste.classList.remove("gorunur");
    this.acik = false;
  }

  get acikMi() {
    return this.acik;
  }
}
