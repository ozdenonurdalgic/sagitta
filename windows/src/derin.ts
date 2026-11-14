// DerinOkuma.swift karşılığı. Derin okuma (fn 3): yazının son paragrafları yan yana iki kopya olarak, editörün
// yerinde. Gözler hafifçe şaşılaştırılıp üstteki iki nokta üçe indirilince metin derinleşir. Mantık: derin-mantik.ts.
//
// Çizim DOM ile: iki sütunda aynı metin aynı genişlikte dizilir (satır kırılımları birebir aynı), her parça
// `position: relative; left` ile yalnızca yatayda kayar (mac'teki parça parça kırpıp çizmenin eşi; yerleşim değişmez).
// Kayma CSS değişkenlerinden: --s (sütun: -1 sol, +1 sağ), --z (parçanın derinliği), --d (açılışta 0 → 1),
// --p (Claude'un düzelttiği kelimenin sıçraması, CSS animasyonu), --birim (piksel).
import type { Aralik } from "./diff.ts";
import { L } from "./dil.ts";
import { notlar, type Parca, paragraflar, parcalar } from "./derin-mantik.ts";
import { acik } from "./ozellikler.ts";
import { el } from "./ui/parcalar.ts";
import { pencereAcik } from "./ui/pencere.ts";

export interface DerinBaglanti {
  /** Metin ve şu anki cümleyi belirleyen konum (İleri modda metnin sonu). */
  kaynak(): { metin: string; imlec: number };
  /** Belgenin kimliği: değiştiyse yeniden dizilir (CodeMirror'da doc nesnesi değişmez değildir; her değişiklik yenisidir). */
  surum(): unknown;
  okur(): boolean;
  kartAcik(): boolean;
  kartiKapat(): void;
  durum(m: string): void;
  /** Yazı alanı odakta mı ve IME bileşimi yok mu. */
  yaziyaHazir(): boolean;
}

const SICRAMA_SN = 2.55;

export class DerinOkuma {
  readonly kok = el("div", "derin");
  private sutunlar: { kok: HTMLElement; pencere: HTMLElement; icerik: HTMLElement }[] = [];
  private ipucu = el("div", "derin-ipucu", L("iki nokta üç olana dek şaşı bak · ↑↓ kaydır · bir tuşa bas, yazıya dön"));
  acik = false;
  private ofset = 0;
  private ofsetUst = 0;
  private sicramalar: { range: Aralik; t0: number }[] = [];
  private sonSurum: unknown = null;
  private sonEtkinlik = performance.now();
  private azalt = window.matchMedia("(prefers-reduced-motion: reduce)");
  static readonly bekleme = 30;

  constructor(private b: DerinBaglanti) {
    for (const s of [-1, 1]) {
      const kok = el("div", "derin-sutun");
      kok.style.setProperty("--s", String(s));
      const pencere = el("div", "derin-pencere");
      const icerik = el("div", "derin-icerik");
      pencere.append(icerik);
      kok.append(el("div", "derin-nokta"), pencere);
      this.sutunlar.push({ kok, pencere, icerik });
    }
    this.kok.append(...this.sutunlar.map((s) => s.kok), this.ipucu);
    this.kok.addEventListener("mousedown", (e) => {
      e.preventDefault(); // yazı alanı odağı kaybetmesin
      this.kapat();
    });
    this.kok.addEventListener("wheel", (e) => {
      e.preventDefault();
      this.kaydir(e.deltaMode === 1 ? e.deltaY * 16 : e.deltaY);
    }, { passive: false });
    window.addEventListener("keydown", (e) => this.tus(e), true);
    for (const t of ["keydown", "mousedown", "wheel"]) window.addEventListener(t, () => (this.sonEtkinlik = performance.now()), { capture: true, passive: true });
    window.addEventListener("blur", () => this.kapat());
    new ResizeObserver(() => {
      if (this.acik) this.diz(true);
    }).observe(this.kok);
    setInterval(() => this.denetle(), 400);
  }

  acKapa() {
    if (this.acik) this.kapat();
    else this.ac();
  }

  ac() {
    if (this.acik) return;
    if (!paragraflar(this.b.kaynak().metin).length) {
      this.b.durum(L("derin okuma için henüz yazı yok"));
      return;
    }
    this.b.kartiKapat();
    this.acik = true;
    this.sicramalar = [];
    this.kok.classList.remove("derin-derin");
    this.kok.classList.toggle("derin-azalt", this.azalt.matches);
    this.kok.classList.add("derin-acik");
    this.diz(false);
    // Önce düz gelir (gözler otursun), sonra CSS geçişiyle yavaşça derinleşir.
    requestAnimationFrame(() => requestAnimationFrame(() => this.kok.classList.add("derin-derin")));
  }

  kapat() {
    if (!this.acik) return;
    this.acik = false;
    this.kok.classList.remove("derin-acik", "derin-derin");
    this.sonEtkinlik = performance.now();
  }

  /** Claude'un yeni düzelttiği aralıklar: bir an öne çıkar, sonra oturur. */
  duzeltildi(ranges: Aralik[]) {
    if (!this.acik || this.azalt.matches) return;
    const t0 = performance.now();
    this.sicramalar.push(...ranges.map((range) => ({ range, t0 })));
    this.diz(true);
  }

  /** Klavye (pencere, yakalama evresi). Kısayol tuşu (Alt+3) klavye.ts'e bırakılır. */
  private tus(e: KeyboardEvent) {
    if (!this.acik) return;
    if (["Alt", "Control", "Shift", "Meta", "AltGraph", "CapsLock"].includes(e.key)) return;
    if (e.code === "Digit3" && (e.altKey || (e.ctrlKey && e.shiftKey))) return;
    const yut = (f: () => void) => {
      e.preventDefault();
      e.stopImmediatePropagation();
      f();
    };
    const h = this.sutunlar[0].pencere.clientHeight;
    switch (e.key) {
      case "ArrowUp": return yut(() => this.kaydir(-48));
      case "ArrowDown": return yut(() => this.kaydir(48));
      case "PageUp": return yut(() => this.kaydir(-h * 0.8));
      case "PageDown": return yut(() => this.kaydir(h * 0.8));
      case "Escape": return yut(() => this.kapat());
    }
    this.kapat(); // yazıya dön; tuş yazılır
  }

  private kaydir(d: number) {
    this.ofset = Math.min(this.ofsetUst, Math.max(0, this.ofset + d));
    for (const s of this.sutunlar) s.icerik.style.transform = `translateY(${-this.ofset}px)`;
  }

  /** Metin değiştiyse yeniden diz; Özellikler'de açıksa yarım dakika dokunulmayınca kendiliğinden aç. */
  private denetle() {
    if (this.acik) {
      if (this.b.surum() !== this.sonSurum) this.diz(true);
      return;
    }
    if (
      acik("derinOkuma") && document.hasFocus() && !pencereAcik() && !this.b.okur() && !this.b.kartAcik() && this.b.yaziyaHazir() &&
      performance.now() - this.sonEtkinlik > DerinOkuma.bekleme * 1000
    )
      this.ac();
  }

  /** İki sütunu dizer. `koru`: kaydırma yerinde kalsın. */
  private diz(koru: boolean) {
    const w = this.kok.clientWidth,
      h = this.kok.clientHeight;
    if (w < 40 || h < 40) return;
    const { metin, imlec } = this.b.kaynak();
    this.sonSurum = this.b.surum();
    // Geometri: iki pencere, aralarında küçük boşluk; üstte hizalama noktaları, altta ipucu.
    const margin = 28, gap = 26, topBand = 62, bottomBand = 46;
    const pw = Math.max(160, Math.min((w - 2 * margin - gap) / 2, 440));
    const pad = pw < 300 ? 14 : 22;
    const tw = pw - 2 * pad;
    const punto = parseFloat(getComputedStyle(document.documentElement).getPropertyValue("--punto")) || 19;
    const fs = Math.max(13, Math.min(punto, tw / 21));
    const st = this.kok.style;
    st.setProperty("--pw", `${pw}px`);
    st.setProperty("--pad", `${pad}px`);
    st.setProperty("--ust", `${topBand}px`);
    st.setProperty("--alt", `${bottomBand}px`);
    st.setProperty("--aralik", `${gap}px`);
    st.setProperty("--fs", `${fs}px`);
    st.setProperty("--birim", String(Math.min(pw * 0.028, 12)));

    const ps = parcalar(metin, imlec);
    const now = performance.now();
    this.sicramalar = this.sicramalar.filter((s) => (now - s.t0) / 1000 < SICRAMA_SN);
    for (const s of this.sutunlar) s.icerik.replaceChildren(this.paragraflariKur(metin, ps, now));

    // Şu anki cümle pencerenin üçte ikisinde; kısa metin dikey ortalanır.
    const ic = this.sutunlar[0].icerik;
    ic.style.paddingTop = "0px";
    const gorunur = this.sutunlar[0].pencere.clientHeight - 2 * pad;
    const icerik = ic.scrollHeight;
    const bosluk = Math.max(0, (gorunur - icerik) / 2);
    for (const s of this.sutunlar) s.icerik.style.paddingTop = `${bosluk}px`;
    this.ofsetUst = Math.max(0, icerik - gorunur);
    if (!koru) {
      const simdiki = [...ic.querySelectorAll<HTMLElement>(".derin-simdiki")].pop();
      const anchor = simdiki ? simdiki.offsetTop + simdiki.offsetHeight : icerik;
      this.ofset = Math.min(this.ofsetUst, Math.max(0, anchor - gorunur * 0.66));
    } else this.ofset = Math.min(this.ofsetUst, this.ofset);
    this.kaydir(0);
  }

  private paragraflariKur(metin: string, ps: Parca[], now: number): DocumentFragment {
    const frag = document.createDocumentFragment();
    let j = 0;
    for (const p of paragraflar(metin)) {
      const para = el("p", "derin-para");
      const notAraliklari = notlar(metin, p);
      while (j < ps.length && ps[j].range.loc < p.loc + p.len) {
        for (const [r, sicra] of this.sicramaylaBol(ps[j].range)) {
          const parca = ps[j];
          const sp = el("span", "derin-p" + (parca.tur === "simdiki" ? " derin-simdiki" : ""));
          sp.style.setProperty("--z", String(parca.z));
          if (notAraliklari.some((n) => n.loc <= r.loc && r.loc + r.len <= n.loc + n.len)) sp.classList.add("derin-not");
          if (sicra !== null) {
            sp.classList.add("derin-sicra");
            sp.style.animationDelay = `${-(now - sicra) / 1000}s`; // yeniden dizilince animasyon kaldığı yerden sürer
          }
          sp.textContent = metin.slice(r.loc, r.loc + r.len);
          para.append(sp);
        }
        j++;
      }
      frag.append(para);
    }
    return frag;
  }

  /** Parçayı sıçrayan aralıkların sınırlarından böler; her parçaya sıçramanın başlangıcı (yoksa null). */
  private sicramaylaBol(r: Aralik): [Aralik, number | null][] {
    const son = r.loc + r.len;
    const cuts = new Set([r.loc, son]);
    for (const s of this.sicramalar)
      for (const c of [s.range.loc, s.range.loc + s.range.len]) if (c > r.loc && c < son) cuts.add(c);
    const sorted = [...cuts].sort((a, b) => a - b);
    const out: [Aralik, number | null][] = [];
    for (let k = 0; k + 1 < sorted.length; k++) {
      const a = sorted[k],
        b = sorted[k + 1];
      const s = this.sicramalar.filter((q) => q.range.loc <= a && b <= q.range.loc + q.range.len).map((q) => q.t0);
      out.push([{ loc: a, len: b - a }, s.length ? Math.max(...s) : null]);
    }
    return out;
  }
}
