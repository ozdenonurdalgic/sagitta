// Features.swift + Paketler.swift karşılığı. Anahtarlar ve varsayılanlar mac'le aynı.
import { Ayar } from "./ayarlar.ts";
import { L } from "./dil.ts";

export type Ozellik =
  // Düzeltme hattı
  | "dokunma" | "hizliNot" | "turEsigi" | "ilhamOnbellek"
  // Okuma ve gözden geçirme
  | "iskelet" | "okurGozu" | "sesliOkuma" | "yanki" | "kesikler" | "derinOkuma"
  // Ritüel ve atmosfer
  | "yarinSatiri" | "esik" | "temmet" | "sayoZili" | "yaprak" | "vakitIsigi" | "murekkepIzi";

export const ozellikGruplari = (): [string, Ozellik[]][] => [
  [L("Düzeltme"), ["dokunma", "hizliNot", "turEsigi", "ilhamOnbellek"]],
  [L("Okuma"), ["iskelet", "okurGozu", "sesliOkuma", "yanki", "kesikler", "derinOkuma"]],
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
    case "derinOkuma": return L("Derin okuma kendiliğinden (yarım dakika dokunmayınca)");
    case "yarinSatiri": return L("Yarın için tek satır (kapanışta)");
    case "esik": return L("Eşik (açılış ritüeli)");
    case "temmet": return L("Temmet (bitiş satırı)");
    case "sayoZili": return L("Satır sonu zili ve şaryo sesi");
    case "yaprak": return L("Yaprak (İleri modda sayfa hissi)");
    case "vakitIsigi": return L("Vakit ışığı (tema gün boyu kayar)");
    case "murekkepIzi": return L("Mürekkep izi (kenar çubuğunda günlük leke)");
  }
}

/** Ayarlarda görünen kısa ad ve tek satırlık açıklama (mac: AyarOzellikSekme.info). */
export function ozellikBilgisi(o: Ozellik): [string, string] {
  switch (o) {
    case "dokunma": return [L("Dokunma sözlüğü"), L("fn Z ile geri aldığın bir düzeltmeyi Claude bir daha yapmaz.")];
    case "hizliNot": return [L("Hızlı notlar"), L("⟦x⟧ son kelimeyi, ⟦xx⟧ son cümleyi, ⟦p⟧ paragrafı siler; ⟦?⟧ “buraya dön” işareti bırakır.")];
    case "turEsigi": return [L("Akıllı tur"), L("Yeterince yeni metin birikmeden düzeltme turu başlamaz; daha az token gider.")];
    case "ilhamOnbellek": return [L("İlham önbelleği"), L("Metin pek değişmediyse aynı ilhamı yeniden istemek yerine hatırlar.")];
    case "iskelet": return [L("İskelet"), L("fn O: paragrafların ilk cümleleri ve uzunlukları, ters bir taslak gibi.")];
    case "okurGozu": return [L("Okur Gözü"), L("fn R: yazıyı salt okunur, başka bir yazı tipiyle okursun; not bırakabilirsin.")];
    case "sesliOkuma": return [L("Sesli okuma"), L("fn B: yazıyı Türkçe bir sesle okur; okunan cümle hafifçe belirir.")];
    case "yanki": return [L("Yankı haritası"), L("Okur Gözü'nde yakın aralıkta tekrar eden kelimelerin altı soluk çizilir.")];
    case "kesikler": return [L("Kesikler defteri"), L("Uzun silmeler kaybolmaz; Kesikler Defteri'nden geri alırsın.")];
    case "derinOkuma": return [L("Derin okuma kendiliğinden"), L("fn 3 her zaman açar; bu açıksa yarım dakika dokunmayınca da açılır: yazı yan yana iki kopya olur, şaşı bakınca derinleşir.")];
    case "yarinSatiri": return [L("Yarın satırı"), L("Kapanırken “Yarın nereden devam edeceksin?” diye tek satır sorar.")];
    case "esik": return [L("Eşik"), L("Açılışta metinden önce bismillah ve dünkü satır belirir, sonra sessizce çekilir.")];
    case "temmet": return [L("Temmet"), L("Yazıyı Bitir, sona tarihli ve kelime sayılı sakin bir bitiş satırı ekler.")];
    case "sayoZili": return [L("Satır sonu zili"), L("İleri modda satır sonu zili ve şaryo sesi.")];
    case "yaprak": return [L("Yaprak"), L("İleri modda her 250 kelimede kâğıt kayar; sayfa hissi verir.")];
    case "vakitIsigi": return [L("Vakit ışığı"), L("Kâğıdın rengi gün boyu seherden yatsıya çok hafifçe kayar.")];
    case "murekkepIzi": return [L("Mürekkep izi"), L("Kenar çubuğunda son üç haftanın suluboya lekeleri; sayı ve seri yok.")];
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
