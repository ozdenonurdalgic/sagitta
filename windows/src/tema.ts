// Theme.swift karşılığı: paletler (mac'le aynı adlar ve renkler), yazı tipleri, CSS değişkenleri.
// Adlar ayarlarda saklanır: var olanların adını değiştirme.
import { Ayar } from "./ayarlar.ts";
import { L } from "./dil.ts";
import { pencere } from "./yerel.ts";

export interface Palet {
  name: string;
  paper: string;
  ink: string;
  faint: string;
  sidebar: string;
  accent: string;
  card: string;
  fresh: string;
  selection: string;
  dark: boolean;
  note: string;
}

export const paletler: Palet[] = [
  { name: "Adaçayı", paper: "#EFF0EA", ink: "#494C4A", faint: "#828580", sidebar: "#E6E8E1", accent: "#9D8DB8", card: "#E8E3EF", fresh: "#7FA894", selection: "#DDE5DC", dark: false, note: "Yeşile çalan sakin gri" },
  { name: "Lavanta", paper: "#F1EEF5", ink: "#4C4857", faint: "#878192", sidebar: "#E8E4EF", accent: "#9A86C0", card: "#E3ECE6", fresh: "#7FA894", selection: "#E2DBEC", dark: false, note: "Soluk mor, serin" },
  { name: "Şeftali", paper: "#F7F0EA", ink: "#54493F", faint: "#908277", sidebar: "#F0E6DD", accent: "#CF9A82", card: "#EFE3EA", fresh: "#86AA92", selection: "#F0E0D4", dark: false, note: "Sıcak, ten rengi" },
  { name: "Gök", paper: "#EDF2F5", ink: "#434D55", faint: "#7B878F", sidebar: "#E3EAEF", accent: "#8AA6C6", card: "#ECE7F2", fresh: "#7FA894", selection: "#D9E5ED", dark: false, note: "Açık mavi, ferah" },
  { name: "Kum", paper: "#F4F0E6", ink: "#4E4A42", faint: "#898376", sidebar: "#ECE6D8", accent: "#B39C72", card: "#E6EBE2", fresh: "#86A88F", selection: "#E9E0CC", dark: false, note: "Bej, kâğıt gibi" },
  { name: "Gül", paper: "#F6EEF0", ink: "#524549", faint: "#908085", sidebar: "#EFE4E7", accent: "#C48D9C", card: "#E6ECEA", fresh: "#85A893", selection: "#EEDDE2", dark: false, note: "Kurutulmuş gül" },
  { name: "Nane", paper: "#EEF4F0", ink: "#3F4D46", faint: "#7B8A82", sidebar: "#E4ECE7", accent: "#86B3A0", card: "#EDE7F0", fresh: "#7FA894", selection: "#D8E8DE", dark: false, note: "Taze, serin yeşil" },
  { name: "Leylak", paper: "#F5EFF5", ink: "#4D4351", faint: "#8C808F", sidebar: "#EDE4EE", accent: "#B088B4", card: "#E5EDE8", fresh: "#7FA894", selection: "#EADCEC", dark: false, note: "Pembeye çalan mor" },
  { name: "Kayısı", paper: "#FAF1E7", ink: "#56473A", faint: "#938372", sidebar: "#F3E7D9", accent: "#D99B6C", card: "#E9EEE5", fresh: "#86AA92", selection: "#F5E1CC", dark: false, note: "Güneşli, tatlı turuncu" },
  { name: "Pamuk", paper: "#F8F7F4", ink: "#3F4044", faint: "#89898C", sidebar: "#F0EFEB", accent: "#9AA0C6", card: "#EEEAF3", fresh: "#7FA894", selection: "#E5E7EF", dark: false, note: "Neredeyse beyaz, yalın" },
  { name: "Deniz köpüğü", paper: "#EBF4F3", ink: "#3C4C4D", faint: "#778989", sidebar: "#E1ECEB", accent: "#7EAAB6", card: "#EFE9F2", fresh: "#79AA95", selection: "#D5E8E6", dark: false, note: "Yeşile çalan açık turkuaz" },
  { name: "Sepya", paper: "#F5EEDC", ink: "#4A3F30", faint: "#8E816A", sidebar: "#EDE4CD", accent: "#A98B62", card: "#E7E9DA", fresh: "#8AA584", selection: "#EADCBE", dark: false, note: "Fildişi, eski kitap sayfası" },
  { name: "Berrak", paper: "#FBFAF7", ink: "#1F2124", faint: "#6B6E73", sidebar: "#F1F0EC", accent: "#6A589C", card: "#ECE8F3", fresh: "#3F7F63", selection: "#D7E1F0", dark: false, note: "Yüksek karşıtlık, yine de sakin" },
  { name: "Gece", paper: "#2A2C30", ink: "#D9D5CC", faint: "#77787A", sidebar: "#25272B", accent: "#B3A5CC", card: "#35333E", fresh: "#8FBFA6", selection: "#3B4741", dark: true, note: "Koyu gri, ılık mürekkep" },
  { name: "Lacivert gece", paper: "#1F2633", ink: "#D7DBE3", faint: "#737B8A", sidebar: "#1B212C", accent: "#9FB2D8", card: "#2A3243", fresh: "#8FBFA6", selection: "#33405A", dark: true, note: "Derin lacivert" },
  { name: "Mürekkep", paper: "#1E2027", ink: "#DAD5CA", faint: "#75757A", sidebar: "#1A1C22", accent: "#C6AC8A", card: "#2C2D35", fresh: "#9BBF9F", selection: "#3A3A44", dark: true, note: "Mürekkep karası, altın varak" },
  { name: "Orman gecesi", paper: "#1F2924", ink: "#D5DDD5", faint: "#6F7D74", sidebar: "#1B241F", accent: "#AEC59E", card: "#2A3530", fresh: "#9CC9A9", selection: "#2F4339", dark: true, note: "Koyu çam yeşili" },
  { name: "Mor akşam", paper: "#2A2533", ink: "#DED6E4", faint: "#7D7487", sidebar: "#251F2D", accent: "#C4A8D8", card: "#372F42", fresh: "#8FBFA6", selection: "#443A53", dark: true, note: "Alacakaranlık moru" },
];

export const otomatik = "Otomatik";
export const acikPaletler = () => paletler.filter((p) => !p.dark);
export const koyuPaletler = () => paletler.filter((p) => p.dark);
export const paletBul = (ad: string) => paletler.find((p) => p.name === ad);

/** Saklanan adın arayüz dilindeki karşılığı (çeviri tablosu Türkçe adla anahtarlanır). */
export const gorunenAd = (ad: string) => (ad === otomatik ? L("Otomatik") : L(ad));

export const Tema = {
  get ad(): string {
    return Ayar.str("tema") ?? otomatik;
  },
  set ad(v: string) {
    Ayar.set("tema", v);
  },
  get otomatikAcik(): string {
    return Ayar.str("otomatikAcik") ?? "Adaçayı";
  },
  set otomatikAcik(v: string) {
    Ayar.set("otomatikAcik", v);
  },
  get otomatikKoyu(): string {
    return Ayar.str("otomatikKoyu") ?? "Gece";
  },
  set otomatikKoyu(v: string) {
    Ayar.set("otomatikKoyu", v);
  },
  /** Şu an geçerli palet (Otomatik'te Windows'un açık/koyu ayarına uyar). */
  get palet(): Palet {
    if (this.ad === otomatik) {
      const koyu = window.matchMedia("(prefers-color-scheme: dark)").matches;
      return koyu ? (paletBul(this.otomatikKoyu) ?? koyuPaletler()[0]) : (paletBul(this.otomatikAcik) ?? paletler[0]);
    }
    return paletBul(this.ad) ?? paletler[0];
  },
};

// MARK: - Yazı tipleri

export type YaziTuru = "serif" | "sans" | "mono";
export const yaziTuruAdi = (t: YaziTuru) =>
  t === "serif" ? L("Tırnaklı") : t === "sans" ? L("Tırnaksız") : L("Daktilo ve eş aralıklı");

export interface YaziTipi {
  /** Saklanan ad. */
  title: string;
  kind: YaziTuru;
  /** true: Sagitta ile gelir (kaynak/Fonts); false: Windows'ta zaten var. */
  bundled: boolean;
  note: string;
  /** CSS font-family listesi. */
  css: string;
  /** Punto düzeltmesi (x-yüksekliği farkını dengeler). */
  delta: number;
}

const yedekSerif = `Georgia, "Times New Roman", serif`;
const yedekSans = `"Segoe UI", system-ui, sans-serif`;
const yedekMono = `Consolas, "Courier New", monospace`;

function yt(title: string, kind: YaziTuru, bundled: boolean, note: string, aile: string, delta = 0): YaziTipi {
  const yedek = kind === "serif" ? yedekSerif : kind === "sans" ? yedekSans : yedekMono;
  return { title, kind, bundled, note, css: `"${aile}", ${yedek}`, delta };
}

export const yaziTipleri = (): YaziTipi[] => [
  // Sagitta ile gelen (hepsi SIL OFL 1.1, bkz. Resources/Fonts/FONTS.md)
  yt("Literata", "serif", true, L("Ekranda uzun okuma için"), "Literata", -0.5),
  yt("EB Garamond", "serif", true, L("Rönesans zarafeti"), "EB Garamond", 1.5),
  yt("Crimson Pro", "serif", true, L("Kitap sayfası, ince"), "Crimson Pro", 1.5),
  yt("Source Serif", "serif", true, L("Dengeli, çağdaş"), "Source Serif 4", -0.5),
  yt("Lora", "serif", true, L("Fırça izli, sıcak"), "Lora", -0.5),
  yt("Spectral", "serif", true, L("Hafif, aydınlık"), "Spectral", -0.5),
  yt("Newsreader", "serif", true, L("Gazete sütunu, sakin"), "Newsreader", 0.5),
  yt("iA Writer Quattro", "sans", true, L("Yazmaya odaklı, yarı eş aralıklı"), "iA Writer Quattro S", -1.5),
  yt("IBM Plex Sans", "sans", true, L("Açık, net"), "IBM Plex Sans", -1),
  yt("Courier Prime", "mono", true, L("Gerçek daktilo harfi"), "Courier Prime", -1),
  yt("iA Writer Duo", "mono", true, L("İki genişlikli, ferah"), "iA Writer Duo S", -2),
  yt("iA Writer Mono", "mono", true, L("Eş aralıklı, sade"), "iA Writer Mono S", -2),
  yt("IBM Plex Mono", "mono", true, L("Eş aralıklı, sıcak"), "IBM Plex Mono", -2),
  // Windows ile gelen
  yt("Sitka", "serif", false, L("Windows'un okuma harfi, sıcak"), "Sitka Text", 0),
  yt("Georgia", "serif", false, L("Sağlam, okunaklı"), "Georgia", -1),
  yt("Cambria", "serif", false, L("Klasik"), "Cambria", 0),
  yt("Constantia", "serif", false, L("İnce, zarif"), "Constantia", 0),
  yt("Palatino Linotype", "serif", false, L("Geleneksel kitap"), "Palatino Linotype", -0.5),
  yt("Segoe UI", "sans", false, L("Geometrik, temiz"), "Segoe UI", -1),
  yt("Candara", "sans", false, L("Yumuşak hümanist"), "Candara", 0),
  yt("Consolas", "mono", false, L("Eş aralıklı"), "Consolas", -2),
  yt("Cascadia Mono", "mono", false, L("Eş aralıklı, sade"), "Cascadia Mono", -2),
];

export const varsayilanYazi = "Literata";
export const yaziTipiBul = (t: string) => yaziTipleri().find((y) => y.title === t);

export const varsayilanPunto = 19;

export const Yazi = {
  get ad(): string {
    const a = Ayar.str("yaziTipi");
    return a && yaziTipiBul(a) ? a : varsayilanYazi;
  },
  set ad(v: string) {
    Ayar.set("yaziTipi", v);
  },
  get punto(): number {
    const v = Ayar.num("punto");
    return v && v > 0 ? v : varsayilanPunto;
  },
  set punto(v: number) {
    Ayar.set("punto", Math.min(30, Math.max(14, v)));
  },
};

/** Uygulamayla gelen yazı tiplerinin @font-face tanımları (kaynak/Fonts, scripts/kaynaklar.mjs kopyalar). */
const yuzler: [string, string, string?][] = [
  ["Literata", "Literata/Literata[opsz,wght].ttf", "Literata/Literata-Italic[opsz,wght].ttf"],
  ["EB Garamond", "EBGaramond/EBGaramond[wght].ttf", "EBGaramond/EBGaramond-Italic[wght].ttf"],
  ["Crimson Pro", "CrimsonPro/CrimsonPro[wght].ttf", "CrimsonPro/CrimsonPro-Italic[wght].ttf"],
  ["Source Serif 4", "SourceSerif4/SourceSerif4[opsz,wght].ttf", "SourceSerif4/SourceSerif4-Italic[opsz,wght].ttf"],
  ["Lora", "Lora/Lora[wght].ttf", "Lora/Lora-Italic[wght].ttf"],
  ["Spectral", "Spectral/Spectral-Regular.ttf", "Spectral/Spectral-Italic.ttf"],
  ["Newsreader", "Newsreader/Newsreader[opsz,wght].ttf", "Newsreader/Newsreader-Italic[opsz,wght].ttf"],
  ["iA Writer Quattro S", "iAWriterQuattro/iAWriterQuattroS-Regular.ttf", "iAWriterQuattro/iAWriterQuattroS-Italic.ttf"],
  ["IBM Plex Sans", "IBMPlexSans/IBMPlexSans[wdth,wght].ttf", "IBMPlexSans/IBMPlexSans-Italic[wdth,wght].ttf"],
  ["Courier Prime", "CourierPrime/CourierPrime-Regular.ttf", "CourierPrime/CourierPrime-Italic.ttf"],
  ["iA Writer Duo S", "iAWriterDuo/iAWriterDuoS-Regular.ttf", "iAWriterDuo/iAWriterDuoS-Italic.ttf"],
  ["iA Writer Mono S", "iAWriterMono/iAWriterMonoS-Regular.ttf", "iAWriterMono/iAWriterMonoS-Italic.ttf"],
  ["IBM Plex Mono", "IBMPlexMono/IBMPlexMono-Regular.ttf", "IBMPlexMono/IBMPlexMono-Italic.ttf"],
  ["Amiri", "Amiri/Amiri-Regular.ttf"],
];

export function yaziYuzleriniKur() {
  const css = yuzler
    .map(([aile, duz, italik]) => {
      const u = (d: string) => `url("/kaynak/Fonts/${encodeURI(d).replace(/\[/g, "%5B").replace(/\]/g, "%5D")}")`;
      let s = `@font-face{font-family:"${aile}";src:${u(duz)};font-style:normal;font-weight:100 900;font-display:swap}`;
      if (italik) s += `@font-face{font-family:"${aile}";src:${u(italik)};font-style:italic;font-weight:100 900;font-display:swap}`;
      return s;
    })
    .join("\n");
  const st = document.createElement("style");
  st.textContent = css;
  document.head.appendChild(st);
}

/** Vakit ışığı: kâğıt ve kenar rengine karışan çok hafif ton (rituel.ts ayarlar). Koyu temada yok. */
let vakit: { r: number; g: number; b: number; amount: number } = { r: 0, g: 0, b: 0, amount: 0 };
export function vakitTonunuAyarla(t: typeof vakit) {
  vakit = t;
  vakitUygula();
}

function karistir(hex: string, t: typeof vakit): string {
  const n = parseInt(hex.slice(1), 16);
  const k = (v: number, w: number) => Math.round(v * (1 - t.amount) + w * 255 * t.amount);
  const r = k((n >> 16) & 255, t.r),
    g = k((n >> 8) & 255, t.g),
    b = k(n & 255, t.b);
  return "#" + ((1 << 24) | (r << 16) | (g << 8) | b).toString(16).slice(1);
}

/** Yalnızca kâğıt ve kenar rengini (vakit tonuyla) yeniden yazar. */
function vakitUygula() {
  const p = Tema.palet;
  const r = document.documentElement;
  const ton = !p.dark && vakit.amount > 0 ? vakit : null;
  r.style.setProperty("--kagit", ton ? karistir(p.paper, ton) : p.paper);
  r.style.setProperty("--kenar", ton ? karistir(p.sidebar, ton) : p.sidebar);
}

/** Temayı ve yazı tipini CSS değişkenlerine döker; her şey (editör, kenar, kartlar) bunları kullanır. */
export function temayiUygula(yumusak = true) {
  const p = Tema.palet;
  const y = yaziTipiBul(Yazi.ad) ?? yaziTipleri()[0];
  const r = document.documentElement;
  if (yumusak) {
    r.classList.add("tema-gecis");
    setTimeout(() => r.classList.remove("tema-gecis"), 800);
  }
  const v: Record<string, string> = {
    "--kagit": p.paper,
    "--murekkep": p.ink,
    "--soluk": p.faint,
    "--kenar": p.sidebar,
    "--vurgu": p.accent,
    "--kart": p.card,
    "--taze": p.fresh,
    "--secim": p.selection,
    "--govde": y.css,
    "--punto": `${Yazi.punto + y.delta}px`,
  };
  for (const [k, d] of Object.entries(v)) r.style.setProperty(k, d);
  vakitUygula();
  r.dataset.koyu = p.dark ? "1" : "0";
  r.style.colorScheme = p.dark ? "dark" : "light";
  void pencere.koyuTema(p.dark);
}

export const bismillah = "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ";
export const isBismillahSatiri = (satir: string) => satir.startsWith("بِسْمِ");

/** Sağ alttaki yazı sütununun genişliği (mac: Theme.columnWidth). */
export const sutunGenisligi = 660;
