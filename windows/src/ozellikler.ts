// Features.swift + Paketler.swift karşılığı. Windows'un ilk sürümünde yalnızca düzeltme hattının
// özellikleri var; okuma araçları ve ritüeller sonraki turlarda gelecek (anahtarlar mac'le aynı).
import { Ayar } from "./ayarlar.ts";
import { L } from "./dil.ts";

export type Ozellik = "dokunma" | "hizliNot" | "turEsigi" | "ilhamOnbellek";
export const ozellikler: Ozellik[] = ["dokunma", "hizliNot", "turEsigi", "ilhamOnbellek"];

export function ozellikBasligi(o: Ozellik): string {
  switch (o) {
    case "dokunma":
      return L("Dokunma sözlüğü (fn Z ile geri alınanı bir daha düzeltme)");
    case "hizliNot":
      return L("Hızlı notlar  ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧");
    case "turEsigi":
      return L("Akıllı tur (yeterli yeni metin birikince düzelt)");
    case "ilhamOnbellek":
      return L("İlham önbelleği (metin değişmediyse aynı ilham)");
  }
}

/** Varsayılan: hepsi açık (mac v1.1 ile aynı). */
export function acik(o: Ozellik): boolean {
  return Ayar.bool("ozellik." + o, true);
}
export function ozellikAyarla(o: Ozellik, v: boolean) {
  Ayar.set("ozellik." + o, v);
}

// MARK: - Paketler

export type Paket = "dini";
export const paketler: Paket[] = ["dini"];

export function paketBasligi(p: Paket): string {
  switch (p) {
    case "dini":
      return L("Dinî paket");
  }
}

export function paketAciklamasi(p: Paket): string {
  switch (p) {
    case "dini":
      return L("Yeni yazılar bismillah ile açılır; inşallah, selamün aleyküm gibi kalıplar doğru yazılır, /sav, /ra gibi kısaltmalar açılır; bitiş satırında hicri tarih yer alır.");
  }
}

/** Varsayılan kapalı; kurulumda sorulur, hiçbir kutu önceden işaretli gelmez. */
export function paketAcik(p: Paket): boolean {
  return Ayar.bool("paket." + p, false);
}
export function paketAyarla(p: Paket, v: boolean) {
  Ayar.set("paket." + p, v);
}
