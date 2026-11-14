// Dil.swift karşılığı. İki ayrı seçim var:
// - Arayüz dili (menüler, ayarlar, kılavuz): açılışta bir kez okunur; değişince uygulama yeniden başlar.
// - Yazı dili (Claude neyi, hangi kurallarla düzeltir): hemen geçerli.
// Çeviri: kaynak metin Türkçedir ve anahtar da odur. `L("Ayarlar")`, arayüz dili Türkçe değilse
// kaynak/Lang/<dil>.json (mac ile ortak) ve src/lang/<dil>.json (yalnızca Windows'a özgü metinler)
// içinde aranır; yoksa Türkçesi döner. Değişkenli metin: L("“%@” bulunamadı", ad), L("%d kelime", n).
import { Ayar } from "./ayarlar.ts";
import enWin from "./lang/en.json";
import azWin from "./lang/az.json";

export type Dil = "tr" | "az" | "en";
export const diller: Dil[] = ["tr", "az", "en"];
export const dilAdi: Record<Dil, string> = { tr: "Türkçe", az: "Azərbaycanca", en: "English" };
export const dilKodu: Record<Dil, string> = { tr: "tr-TR", az: "az-AZ", en: "en-US" };

const gecerli = (s: unknown): s is Dil => s === "tr" || s === "az" || s === "en";

/** Sistem dillerinden ilk uyan; hiçbiri değilse İngilizce. */
function sistemDili(): Dil {
  for (const id of navigator.languages ?? [navigator.language]) {
    const k = id.slice(0, 2).toLowerCase();
    if (gecerli(k)) return k;
  }
  return "en";
}

let arayuzDili: Dil = "tr";
let tablo: Record<string, string> = {};

export const DilAyar = {
  /** Bu oturumda geçerli arayüz dili. */
  get arayuz(): Dil {
    return arayuzDili;
  },
  /** Ayarlarda seçili arayüz dili (yeniden başlatmayı bekleyen seçim dahil). */
  get seciliArayuz(): Dil {
    const s = Ayar.str("arayuzDili");
    return gecerli(s) ? s : arayuzDili;
  },
  set seciliArayuz(d: Dil) {
    Ayar.set("arayuzDili", d);
  },
  /** Yazı dili: Claude'un düzeltme dili. Seçilmemişse arayüz diliyle aynı. */
  get yazi(): Dil {
    const s = Ayar.str("yaziDili");
    return gecerli(s) ? s : arayuzDili;
  },
  set yazi(d: Dil) {
    Ayar.set("yaziDili", d);
  },

  async yukle() {
    const s = Ayar.str("arayuzDili");
    arayuzDili = gecerli(s) ? s : sistemDili();
    document.documentElement.lang = arayuzDili;
    if (arayuzDili === "tr") return;
    try {
      const r = await fetch(`/kaynak/Lang/${arayuzDili}.json`);
      tablo = r.ok ? await r.json() : {};
    } catch {
      tablo = {};
    }
    Object.assign(tablo, arayuzDili === "en" ? enWin : azWin);
  },
};

/** Arayüz metnini çevirir; mac'e özgü "fn X" kısayol yazımı bu bilgisayardaki tuşa çevrilir. */
export function L(tr: string, ...args: (string | number)[]): string {
  let s = tablo[tr] ?? tr;
  if (args.length) {
    let i = 0;
    s = s.replace(/%(\d+\$)?(@|d|ld|lu|u|i|f|%)/g, (m, sira: string | undefined, tur: string) => {
      if (tur === "%") return "%";
      const k = sira ? parseInt(sira, 10) - 1 : i++;
      const v = args[k];
      if (v === undefined) return m;
      return typeof v === "number" && tur !== "@" ? v.toLocaleString(dilKodu[arayuzDili]) : String(v);
    });
  }
  return kisayolYazisi(s);
}

/** Kısayol tuşunun adı: "Alt" ya da "Ctrl+Shift" (Ayarlar → Kısayollar). */
export function kisayolOnEki(): string {
  return Ayar.str("kisayolTusu") === "ctrlshift" ? "Ctrl+Shift+" : "Alt+";
}

/** Mac kısayol yazımını Windows'a çevirir: "fn S" → "Alt+S", "⌘," → "Ctrl+,", "⌫" → "Geri". */
export function kisayolYazisi(s: string): string {
  if (!s.includes("fn ") && !s.includes("⌘") && !s.includes("⌃")) return s;
  const on = kisayolOnEki();
  return s
    .replace(/\bfn ([A-Z0-9])\b/g, (_m, h: string) => on + h)
    .replace(/⌃⌘F/g, "F11")
    .replace(/⌘\?/g, "F1")
    .replace(/⌘⇧/g, "Ctrl+Shift+")
    .replace(/⌘/g, "Ctrl+")
    .replace(/⌃/g, "Ctrl+");
}

export function tarihBicimi(d: Date, secenek: Intl.DateTimeFormatOptions): string {
  return new Intl.DateTimeFormat(dilKodu[arayuzDili], secenek).format(d);
}
