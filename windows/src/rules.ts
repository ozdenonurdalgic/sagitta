// Rules.swift karşılığı: yazarın notlarla tanımladığı kalıcı kurallar (.yazi/kurallar.json).
// - Değiştirme kuralı ("/bs" → "Bismillahirrahmanirrahim"): uygulama kendisi yapar, token harcamaz.
// - Genel kural ("ki'leri ayrı yaz"): düzeltme turunda Claude'a ek talimat olarak gider.
import { kalici } from "./kalici.ts";

export interface Rule {
  bul?: string | null;
  yerine?: string | null;
  kural?: string | null;
}

export const isReplacement = (r: Rule) => !!(r.bul ?? "");
export const ruleTitle = (r: Rule) => (isReplacement(r) ? `${r.bul}  →  ${r.yerine ?? ""}` : (r.kural ?? ""));

const DOSYA = "kurallar.json";

export const Rules = {
  all: [] as Rule[],

  async yukle() {
    try {
      const s = await kalici.oku(DOSYA);
      const v = s ? JSON.parse(s) : [];
      this.all = Array.isArray(v) ? v : [];
    } catch {
      this.all = [];
    }
  },

  kaydet() {
    // Mac sürümüyle aynı biçim: null alanlar yazılmaz.
    const temiz = this.all.map((r) => {
      const o: Rule = {};
      if (r.bul) o.bul = r.bul;
      if (r.bul) o.yerine = r.yerine ?? "";
      if (r.kural) o.kural = r.kural;
      return o;
    });
    void kalici.yaz(DOSYA, JSON.stringify(temiz, null, 2));
  },

  /** Yeni kural ekler; aynı tetikleyici varsa günceller. Eklenenleri döndürür. */
  add(yeni: Rule[]): Rule[] {
    const added: Rule[] = [];
    for (const r0 of yeni.slice(0, 10)) {
      let r: Rule = { ...r0 };
      if (isReplacement(r)) {
        const bul = r.bul!.trim();
        if (!bul || [...bul].length > 60 || [...(r.yerine ?? "")].length > 2000) continue;
        r = { bul, yerine: r.yerine ?? "" };
        this.all = this.all.filter((x) => x.bul !== bul);
      } else {
        const k = (r.kural ?? "").trim();
        if (!k || [...k].length > 300) continue;
        r = { kural: k };
        if (this.all.some((x) => !isReplacement(x) && x.kural === k)) continue;
      }
      this.all.push(r);
      added.push(r);
    }
    if (this.all.length > 60) this.all.splice(0, this.all.length - 60);
    this.kaydet();
    return added;
  },

  remove(i: number) {
    if (i < 0 || i >= this.all.length) return;
    this.all.splice(i, 1);
    this.kaydet();
  },

  parse(obj: Record<string, unknown>): Rule[] {
    const list = obj["kurallar"];
    if (!Array.isArray(list)) return [];
    const out: Rule[] = [];
    for (const d of list) {
      if (!d || typeof d !== "object") continue;
      const o = d as Record<string, unknown>;
      const bul = typeof o.bul === "string" ? o.bul : null;
      const yerine = typeof o.yerine === "string" ? o.yerine : "";
      const kural = typeof o.kural === "string" ? o.kural : null;
      if (bul) out.push({ bul, yerine });
      else if (kural) out.push({ kural });
    }
    return out;
  },

  /** Değiştirme kurallarını uygular (tetikleyici harf/rakamla bitişik değilse). */
  apply(s: string): string {
    let out = s;
    for (const r of this.all) {
      if (!isReplacement(r)) continue;
      const pat = new RegExp("(?<![\\p{L}\\p{N}])" + kacir(r.bul!) + "(?![\\p{L}\\p{N}])", "gu");
      const y = r.yerine ?? "";
      out = out.replace(pat, () => y);
    }
    return out;
  },

  /** Düzeltme promptuna eklenecek genel kurallar. */
  get promptSuffix(): string {
    const g = this.all.filter((r) => !isReplacement(r) && r.kural).map((r) => r.kural!);
    if (g.length === 0) return "";
    return "\nYazarın kendi kuralları (bunlara da uy):\n" + g.map((k) => `- ${k}`).join("\n");
  },
};

export function kacir(s: string) {
  return s.replace(/[.*+?^${}()|[\]\\\/-]/g, "\\$&");
}
