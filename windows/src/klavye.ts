// Kısayollar (mac: main.swift installKeys). Mac'te fn + harf; Windows'ta fn tuşu programlara
// görünmediği için Alt + harf (Ayarlar → Kısayollar'dan Ctrl+Shift + harf de seçilebilir).
// Ctrl+Alt bilerek kullanılmıyor: Türkçe klavyede AltGr = Ctrl+Alt (AltGr+Q = @, AltGr+T = ₺…).
// Harfler fiziksel tuş yerine göre (KeyS…) okunur; klavye düzeni ne olursa olsun aynı yer.
import { Ayar } from "./ayarlar.ts";

export type Eylem =
  | "duzelt" // S
  | "ilham" // I
  | "geriAl" // Z
  | "tamEkran" // T
  | "ileriMod" // D
  | "okurGozu" // R
  | "iskelet" // O
  | "sesliOku" // B
  | "muzik" // M
  | "derinOkuma" // 3
  | "kesikler"
  | "disaAktar"
  | "yazdir"
  | "yeniYazi"
  | "ayarlar"
  | "kilavuz"
  | "kisayollar"
  | "kenar"
  | "buyut"
  | "kucult"
  | "olagan"
  | "kapat";

/** fn kısayollarının harfleri (mac ile aynı). */
export const harfler: Record<string, Eylem> = {
  KeyS: "duzelt",
  KeyI: "ilham",
  KeyZ: "geriAl",
  KeyT: "tamEkran",
  KeyD: "ileriMod",
  KeyR: "okurGozu",
  KeyO: "iskelet",
  KeyB: "sesliOku",
  KeyM: "muzik",
  Digit3: "derinOkuma",
};

export function klavyeyiKur(calistir: (e: Eylem) => void, esc: () => boolean, bosluk: () => boolean = () => false) {
  window.addEventListener(
    "keydown",
    (e) => {
      const ctrlShift = Ayar.str("kisayolTusu") === "ctrlshift";
      const altGr = e.getModifierState?.("AltGraph");
      // Sagitta kısayolları: Alt+harf (AltGr değil) ya da Ctrl+Shift+harf.
      const kisayol = ctrlShift
        ? e.ctrlKey && e.shiftKey && !e.altKey && !e.metaKey
        : e.altKey && !e.ctrlKey && !e.metaKey && !e.shiftKey && !altGr;
      if (kisayol && harfler[e.code]) {
        e.preventDefault();
        e.stopPropagation();
        calistir(harfler[e.code]);
        return;
      }
      if (e.key === "Escape" && !e.ctrlKey && !e.altKey && !e.shiftKey && esc()) {
        e.preventDefault();
        e.stopPropagation();
        return;
      }
      // Boşluk: sesli okuma sürerken duraklat / devam ettir.
      if (e.code === "Space" && !e.ctrlKey && !e.altKey && !e.shiftKey && !e.metaKey && bosluk()) {
        e.preventDefault();
        e.stopPropagation();
        return;
      }
      const ctrl = e.ctrlKey && !e.altKey && !e.metaKey;
      // Tarayıcının kendi kısayolları (yeniden yükle, yazdır, yakınlaştır…) çalışmasın.
      if (e.key === "F5" || (ctrl && ["KeyR", "KeyP", "KeyU", "KeyJ", "KeyH", "KeyG", "KeyO", "KeyL", "KeyW"].includes(e.code) && !e.shiftKey)) {
        e.preventDefault();
      }
      if (ctrl && e.shiftKey && ["KeyR", "KeyI", "KeyJ", "KeyC", "KeyDelete"].includes(e.code)) e.preventDefault();
      if (e.key === "F7" || e.key === "F3" || e.key === "BrowserBack" || e.key === "BrowserForward") e.preventDefault();

      let eylem: Eylem | null = null;
      if (ctrl && !e.shiftKey) {
        if (e.code === "KeyN") eylem = "yeniYazi";
        else if (e.code === "Comma") eylem = "ayarlar";
        else if (e.code === "Backslash" || e.code === "IntlBackslash") eylem = "kenar";
        else if (e.key === "+" || e.key === "=" || e.code === "NumpadAdd") eylem = "buyut";
        else if (e.key === "-" || e.code === "NumpadSubtract") eylem = "kucult";
        else if (e.key === "0" || e.code === "Numpad0") eylem = "olagan";
        else if (e.code === "KeyW") eylem = "kapat";
        else if (e.code === "KeyP") eylem = "yazdir";
      }
      if (ctrl && e.shiftKey && e.code === "KeyE") eylem = "disaAktar";
      if (!e.ctrlKey && !e.altKey && !e.shiftKey) {
        if (e.key === "F1") eylem = "kilavuz";
        else if (e.key === "F11") eylem = "tamEkran";
      }
      if (ctrl && e.code === "Slash") eylem = "kisayollar";
      if (eylem) {
        e.preventDefault();
        e.stopPropagation();
        calistir(eylem);
      }
    },
    true,
  );
  // Alt'a tek başına basınca pencere menüsü odak çalmasın.
  window.addEventListener("keyup", (e) => {
    if (e.key === "Alt") e.preventDefault();
  });
  // Sağ tık menüsü (Yeniden yükle, İncele…) çıkmasın.
  window.addEventListener("contextmenu", (e) => {
    const t = e.target as HTMLElement | null;
    if (!t?.closest("input, textarea, .cm-content")) e.preventDefault();
  });
}
