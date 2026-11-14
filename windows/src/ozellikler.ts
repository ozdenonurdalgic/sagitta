// Features.swift + Paketler.swift karşılığı. Anahtarlar ve varsayılanlar mac'le aynı.
import { Ayar } from "./ayarlar.ts";
import { L } from "./dil.ts";

export type Ozellik =
  // Düzeltme hattı
  | "dokunma" | "hizliNot" | "turEsigi" | "ilhamOnbellek"
  // Okuma ve gözden geçirme
  | "iskelet" | "okurGozu" | "sesliOkuma" | "yanki" | "kesikler"
  // Ritüel ve atmosfer
  | "yarinSatiri" | "esik" | "temmet" | "sayoZili" | "yaprak" | "vakitIsigi" | "murekkepIzi";

export const ozellikGruplari = (): [string, Ozellik[]][] => [
  [L("Düzeltme"), ["dokunma", "hizliNot", "turEsigi", "ilhamOnbellek"]],
  [L("Okuma"), ["iskelet", "okurGozu", "sesliOkuma", "yanki", "kesikler"]],
  [L("Ritüel ve atmosfer"), ["yarinSatiri", "esik", "temmet", "sayoZili", "yaprak", "vakitIsigi", "murekkepIzi"]],
];
export const ozellikler: Ozellik[] = ozellikGruplari().flatMap(([, o]) => o);

export function ozellikBasligi(o: Ozellik): string {
  switch (o) {
    case "dokunma": return L("Dokunma sözlüğü (fn Z ile geri alınanı bir daha düzeltme)");
    case "hizliNot": return L("Hızlı notlar  ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧");
    case "turEsigi": return L("Akıllı tur (yeterli yeni metin birikince düzelt)");
    case "ilhamOnbellek": return L("İlham önbelleği (metin değişmediyse aynı ilham)");
    case "iskelet": return L("İskelet  fn O");
    case "okurGozu": return L("Okur Gözü  fn R");
    case "sesliOkuma": return L("Sesli okuma  fn B");
    case "yanki": return L("Yankı haritası (Okur Gözü'nde tekrarlar)");
    case "kesikler": return L("Kesikler defteri (uzun silmeler saklanır)");
    case "yarinSatiri": return L("Yarın için tek satır (kapanışta)");
    case "esik": return L("Eşik (açılış ritüeli)");
    case "temmet": return L("Temmet (bitiş satırı)");
    case "sayoZili": return L("Satır sonu zili ve şaryo sesi");
    case "yaprak": return L("Yaprak (İleri modda sayfa hissi)");
    case "vakitIsigi": return L("Vakit ışığı (tema gün boyu kayar)");
    case "murekkepIzi": return L("Mürekkep izi (kenar çubuğunda günlük leke)");
  }
}

/** Varsayılan (mac v1.1): düzeltme hattı ve Okur Gözü açık; ritüeller, süsler ve öbür okuma araçları kapalı. */
const varsayilanAcik = new Set<Ozellik>(["dokunma", "hizliNot", "turEsigi", "ilhamOnbellek", "okurGozu"]);

export function acik(o: Ozellik): boolean {
  return Ayar.bool("ozellik." + o, varsayilanAcik.has(o));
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
