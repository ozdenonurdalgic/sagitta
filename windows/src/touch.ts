// Touch.swift karşılığı. Dokunma sözlüğü (.yazi/dokunma.json): yazar Alt+Z ile Claude'un bir
// düzeltmesini geri aldıysa o "şu → bu" çifti bir daha uygulanmaz (birebir karşılaştırma).
// Baselines: her yazının "son bakılan hâli" (.yazi/baselines/<ad>).
import { kalici } from "./kalici.ts";

export interface TouchPair {
  from: string;
  to: string;
}
export const touchTitle = (p: TouchPair) => `${p.from}  ↛  ${p.to}`;

const DOSYA = "dokunma.json";

export const Touch = {
  all: [] as TouchPair[],

  async yukle() {
    try {
      const s = await kalici.oku(DOSYA);
      const v = s ? JSON.parse(s) : [];
      this.all = Array.isArray(v) ? v.filter((p) => typeof p?.from === "string" && typeof p?.to === "string") : [];
    } catch {
      this.all = [];
    }
  },

  kaydet() {
    void kalici.yaz(DOSYA, JSON.stringify(this.all, null, 2));
  },

  contains(from: string, to: string) {
    return this.all.some((p) => p.from === from && p.to === to);
  },

  /** Geri alınan düzeltmelerden çiftleri ekler. Uzun ya da satır atlayan parçalar alınmaz. */
  add(pairs: TouchPair[]) {
    let changed = false;
    for (const p of pairs) {
      const f = p.from.trim(),
        t = p.to.trim();
      if (!f || !t || f === t || [...f].length > 60 || [...t].length > 60) continue;
      if (p.from.includes("\n") || p.to.includes("\n") || this.contains(p.from, p.to)) continue;
      this.all.push(p);
      changed = true;
    }
    if (!changed) return;
    if (this.all.length > 400) this.all.splice(0, this.all.length - 400);
    this.kaydet();
  },

  remove(i: number) {
    if (i < 0 || i >= this.all.length) return;
    this.all.splice(i, 1);
    this.kaydet();
  },
};

/** Her yazının son bakılan hâli: çökme ya da çıkışta zaman aşımı olsa da düzeltilmemiş kısım
 * bir sonraki açılışta yine düzeltilir. `ad`: yazının dosya adı. */
export const Baselines = {
  load: (ad: string) => kalici.oku("baselines/" + ad),
  save: (ad: string, metin: string) => kalici.yaz("baselines/" + ad, metin),
};
