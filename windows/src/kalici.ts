// Yazılar klasöründeki .yazi/ alt klasörüne küçük JSON dosyaları yazan/okuyan ince katman.
// Kurallar, dokunma sözlüğü ve "son bakılan hâller" burada durur (mac sürümüyle aynı dosyalar,
// aynı biçim: bir klasör iki makinede de açılabilir).
export interface Kalici {
  oku(ad: string): Promise<string | null>;
  yaz(ad: string, metin: string): Promise<void>;
  ekle(ad: string, metin: string): Promise<void>;
}

let aktif: Kalici = {
  async oku() {
    return null;
  },
  async yaz() {},
  async ekle() {},
};

export function kaliciKur(k: Kalici) {
  aktif = k;
}

export const kalici = {
  oku: (ad: string) => aktif.oku(ad),
  yaz: (ad: string, metin: string) => aktif.yaz(ad, metin),
  ekle: (ad: string, metin: string) => aktif.ekle(ad, metin),
};
