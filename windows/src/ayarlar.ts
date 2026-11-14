// Ayarlar: mac sürümündeki UserDefaults anahtarlarının aynısı, tek bir JSON dosyasında
// (%APPDATA%\com.kemal.sagitta\ayarlar.json). Açılışta bir kez okunur, değişince yazılır.
import { yerel } from "./yerel.ts";

type Deger = string | number | boolean | null;

let veri: Record<string, Deger> = {};
let yazmaZamani: ReturnType<typeof setTimeout> | null = null;
const dinleyiciler = new Set<(anahtar: string) => void>();

/** Varsayılanlar (mac: register(defaults:)). İleri mod varsayılan açık; anahtar eski adıyla "daktilo". */
const varsayilan: Record<string, Deger> = {
  daktilo: true,
  kisayolTusu: "alt",
};

export const Ayar = {
  async yukle() {
    try {
      const v = JSON.parse(await yerel.ayarOku());
      veri = v && typeof v === "object" ? v : {};
    } catch {
      veri = {};
    }
  },

  var: (k: string) => k in veri,
  ham: (k: string): Deger | undefined => (k in veri ? veri[k] : varsayilan[k]),
  bool: (k: string, d = false): boolean => {
    const v = Ayar.ham(k);
    return typeof v === "boolean" ? v : d;
  },
  str: (k: string): string | null => {
    const v = Ayar.ham(k);
    return typeof v === "string" ? v : null;
  },
  num: (k: string): number | null => {
    const v = Ayar.ham(k);
    return typeof v === "number" ? v : null;
  },

  set(k: string, v: Deger) {
    if (v === null) delete veri[k];
    else veri[k] = v;
    if (yazmaZamani) clearTimeout(yazmaZamani);
    yazmaZamani = setTimeout(() => void Ayar.kaydet(), 250);
    for (const f of dinleyiciler) f(k);
  },

  async kaydet() {
    if (yazmaZamani) {
      clearTimeout(yazmaZamani);
      yazmaZamani = null;
    }
    await yerel.ayarYaz(JSON.stringify(veri, null, 2));
  },

  /** Bir ayar değişince çağrılır (tema, yazı tipi, paket…). */
  dinle(f: (anahtar: string) => void) {
    dinleyiciler.add(f);
    return () => dinleyiciler.delete(f);
  },
};
