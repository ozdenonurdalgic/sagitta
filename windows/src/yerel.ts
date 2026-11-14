// İşletim sistemi köprüsü: Rust komutlarını (src-tauri/src/lib.rs) çağırır.
// Tauri dışında (düz tarayıcıda `npm run dev` ile açılınca) bellekte sahte bir dosya sistemi ve
// sahte bir Claude kullanılır: arayüz Windows'a gerek kalmadan denenebilsin diye.
import { invoke } from "@tauri-apps/api/core";

export const tauriIcinde = typeof window !== "undefined" && "__TAURI_INTERNALS__" in window;

export interface BelgeBilgi {
  yol: string;
  ad: string;
  degisme: number;
  bas: string;
}

/** Yol ayırıcı: Windows'ta \, başka yerde /. Rust tarafı ikisini de anlar. */
export let ayirici = "/";

export function birlestir(...parcalar: string[]): string {
  return parcalar
    .filter((p) => p !== "")
    .map((p, i) => (i === 0 ? p.replace(/[\\/]+$/, "") : p.replace(/^[\\/]+|[\\/]+$/g, "")))
    .join(ayirici);
}

export function dosyaAdi(yol: string): string {
  return yol.split(/[\\/]/).pop() ?? yol;
}

// MARK: - Sahte sistem (yalnızca tarayıcıda deneme için)

const sahte = {
  dosyalar: new Map<string, { metin: string; zaman: number }>(),
  ayar: "{}",
  yukle() {
    try {
      const s = localStorage.getItem("sagitta-sahte");
      if (s) for (const [k, v] of Object.entries(JSON.parse(s))) this.dosyalar.set(k, v as { metin: string; zaman: number });
      this.ayar = localStorage.getItem("sagitta-sahte-ayar") ?? "{}";
    } catch {
      /* boş başla */
    }
  },
  sakla() {
    try {
      localStorage.setItem("sagitta-sahte", JSON.stringify(Object.fromEntries(this.dosyalar)));
      localStorage.setItem("sagitta-sahte-ayar", this.ayar);
    } catch {
      /* önemli değil */
    }
  },
};
if (!tauriIcinde) sahte.yukle();

/** Sahte Claude: düzeltmede birkaç bilinen Türkçe harf hatasını düzeltir, ilhamda sabit bir metin döner. */
function sahteClaude(sistem: string, girdi: string): string {
  let sonuc = "";
  if (sistem.includes("JSON")) {
    sonuc = JSON.stringify({ degisiklikler: [], kurallar: [] });
  } else if (girdi.includes("METİN:")) {
    const metin = girdi.split("METİN:\n").slice(1).join("METİN:\n");
    const sozluk: Record<string, string> = { guzel: "güzel", cok: "çok", yazi: "yazı", bugun: "bugün", icin: "için", sey: "şey" };
    sonuc = metin.replace(/\p{L}+/gu, (k) => sozluk[k] ?? k);
  } else {
    sonuc = "Cümlelerin bir eşikte duruyor. Kapıyı kim açacak? Ya hiç açılmazsa?";
  }
  return JSON.stringify({ result: sonuc, is_error: false, usage: {}, total_cost_usd: 0, modelUsage: { sahte: {} } });
}

// MARK: - Komutlar

export const yerel = {
  async hazirla() {
    if (tauriIcinde) {
      const ev = await invoke<string>("ev_dizini");
      ayirici = ev.includes("\\") ? "\\" : "/";
    }
  },
  evDizini: () => (tauriIcinde ? invoke<string>("ev_dizini") : Promise.resolve("/ev")),
  oku: (yol: string) =>
    tauriIcinde ? invoke<string | null>("oku", { yol }) : Promise.resolve(sahte.dosyalar.get(yol)?.metin ?? null),
  async yaz(yol: string, metin: string) {
    if (tauriIcinde) return invoke<void>("yaz", { yol, metin });
    sahte.dosyalar.set(yol, { metin, zaman: Date.now() });
    sahte.sakla();
  },
  async ekle(yol: string, satir: string) {
    if (tauriIcinde) return invoke<void>("ekle", { yol, satir });
    const eski = sahte.dosyalar.get(yol)?.metin ?? "";
    sahte.dosyalar.set(yol, { metin: eski + satir, zaman: Date.now() });
  },
  varMi: (yol: string) =>
    tauriIcinde
      ? invoke<boolean>("var_mi", { yol })
      : Promise.resolve(sahte.dosyalar.has(yol) || [...sahte.dosyalar.keys()].some((k) => k.startsWith(yol + "/"))),
  klasorOlustur: (yol: string) => (tauriIcinde ? invoke<void>("klasor_olustur", { yol }) : Promise.resolve()),
  async sil(yol: string) {
    if (tauriIcinde) return invoke<void>("sil", { yol });
    sahte.dosyalar.delete(yol);
    sahte.sakla();
  },
  async listele(klasor: string): Promise<BelgeBilgi[]> {
    if (tauriIcinde) return invoke<BelgeBilgi[]>("listele", { klasor });
    const out: BelgeBilgi[] = [];
    for (const [yol, d] of sahte.dosyalar) {
      const ad = dosyaAdi(yol);
      if (yol === klasor + "/" + ad && ad.endsWith(".txt") && !ad.startsWith("."))
        out.push({ yol, ad, degisme: d.zaman, bas: d.metin.slice(0, 600) });
    }
    return out.sort((a, b) => b.degisme - a.degisme);
  },
  gitVar: () => (tauriIcinde ? invoke<boolean>("git_var") : Promise.resolve(false)),
  git: (klasor: string, args: string[]) => (tauriIcinde ? invoke<number>("git", { klasor, args }) : Promise.resolve(0)),
  gitCikti: (klasor: string, args: string[]) => (tauriIcinde ? invoke<string>("git_cikti", { klasor, args }) : Promise.resolve("")),
  claudeBul: () => (tauriIcinde ? invoke<string | null>("claude_bul") : Promise.resolve("(tarayıcıda sahte Claude)")),
  async claude(p: { model: string; sistem: string; girdi: string; efor?: string; sure?: number; calisma?: string }): Promise<string> {
    if (tauriIcinde) return invoke<string>("claude", p);
    await new Promise((r) => setTimeout(r, 900));
    return sahteClaude(p.sistem, p.girdi);
  },
  ayarOku: () => (tauriIcinde ? invoke<string>("ayar_oku") : Promise.resolve(sahte.ayar)),
  async ayarYaz(json: string) {
    if (tauriIcinde) return invoke<void>("ayar_yaz", { json });
    sahte.ayar = json;
    sahte.sakla();
  },
  klasoruGoster: (yol: string) => (tauriIcinde ? invoke<void>("klasoru_goster", { yol }) : Promise.resolve()),
  metniAc: (yol: string) => (tauriIcinde ? invoke<void>("metni_ac", { yol }) : Promise.resolve()),
  ac: (hedef: string) => (tauriIcinde ? invoke<void>("ac", { hedef }) : Promise.resolve(void window.open(hedef))),
  yenidenBaslat: () => (tauriIcinde ? invoke<void>("yeniden_baslat") : Promise.resolve(location.reload())),
  cik: () => (tauriIcinde ? invoke<void>("cik") : Promise.resolve()),
};

/** Ana pencere işlemleri (tam ekran, kapanış). Tarayıcıda sessizce bir şey yapmaz. */
export const pencere = {
  async goster() {
    if (!tauriIcinde) return;
    const { getCurrentWindow } = await import("@tauri-apps/api/window");
    const w = getCurrentWindow();
    await w.show();
    await w.setFocus();
  },
  async tamEkran(): Promise<boolean> {
    if (!tauriIcinde) {
      if (document.fullscreenElement) await document.exitFullscreen().catch(() => {});
      else await document.documentElement.requestFullscreen().catch(() => {});
      return !!document.fullscreenElement;
    }
    const { getCurrentWindow } = await import("@tauri-apps/api/window");
    const w = getCurrentWindow();
    const simdi = await w.isFullscreen();
    await w.setFullscreen(!simdi);
    return !simdi;
  },
  async koyuTema(koyu: boolean) {
    if (!tauriIcinde) return;
    const { getCurrentWindow } = await import("@tauri-apps/api/window");
    await getCurrentWindow().setTheme(koyu ? "dark" : "light").catch(() => {});
  },
  /** Pencere kapatılmak istenince `once` çalışır; bitince uygulama kapanır. */
  async kapanisiYakala(once: () => Promise<void>) {
    if (!tauriIcinde) {
      window.addEventListener("beforeunload", () => void once());
      return;
    }
    const { getCurrentWindow } = await import("@tauri-apps/api/window");
    let kapaniyor = false;
    await getCurrentWindow().onCloseRequested(async (e) => {
      e.preventDefault();
      if (kapaniyor) return;
      kapaniyor = true;
      try {
        await once();
      } finally {
        await yerel.cik();
      }
    });
  },
  /** Kayıt penceresi (Windows'un kendi penceresi); tarayıcı denemesinde sahte bir yol. */
  async kayitYeri(baslik: string, ad: string, uzanti: string): Promise<string | null> {
    if (!tauriIcinde) return "/ev/Belgeler/" + ad;
    const { save } = await import("@tauri-apps/plugin-dialog");
    const ev = await yerel.evDizini().catch(() => "");
    const r = await save({ title: baslik, defaultPath: ev ? birlestir(ev, "Documents", ad) : ad, filters: [{ name: uzanti.toUpperCase(), extensions: [uzanti] }] });
    return typeof r === "string" ? r : null;
  },
  async klasorSec(baslik: string): Promise<string | null> {
    if (!tauriIcinde) return null;
    const { open } = await import("@tauri-apps/plugin-dialog");
    const r = await open({ directory: true, multiple: false, title: baslik });
    return typeof r === "string" ? r : null;
  },
};
