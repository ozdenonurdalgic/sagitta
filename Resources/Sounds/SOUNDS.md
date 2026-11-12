# Tuş sesi paketleri

Her paket `Sounds/<kimlik>/` klasöründedir: `harf0…harf11`, `bosluk`, `enter`, `sil` için basış (`_d`) ve
bırakış (`_u`) WAV dosyaları (mono, 16 bit). Kimlikler UserDefaults'ta saklanır; değiştirmeyin.

## Mekanik — Mechvibes (MIT)

Kaynak: https://github.com/hainguyents13/mechvibes (`soundpacks/keyboard/`, `main` dalı), MIT lisansı —
metni: `LICENSE-mechvibes.txt` (Copyright (c) Hải Nguyễn). Uzun kayıt (`.ogg`) `oggdec` ile açılıp
`scripts/slice_sounds.py` ile paketin `config.json` zamanlamalarına göre kesildi, tepe düzeyi -4 dB'ye
eşitlendi. Resmî depodaki 10 klavye paketinin hepsi var.

| Kimlik | Ad (menüde) | Eklenme |
|---|---|---|
| eg-oreo | EG Oreo — tok, derin | v0.1 |
| topre-purple-hybrid-pbt | Topre — kremsi, yumuşak | v0.1 |
| cherrymx-brown-pbt | Cherry MX Brown | v0.1 |
| cherrymx-brown-abs | Cherry MX Brown (ABS) | 12 Kasım 2026 |
| cherrymx-black-abs | Cherry MX Black | v0.1 |
| cherrymx-black-pbt | Cherry MX Black (PBT) | 12 Kasım 2026 |
| cherrymx-red-abs | Cherry MX Red | v0.1 |
| eg-crystal-purple | EG Crystal Purple | v0.1 |
| cherrymx-blue-pbt | Cherry MX Blue | v0.1 |
| cherrymx-blue-abs | Cherry MX Blue (ABS) | 12 Kasım 2026 |

Yeniden üretmek: paketleri `config.json` + ses dosyasıyla indirip `oggdec -o full.wav <ses>.ogg`, sonra
`python3 -I scripts/slice_sounds.py <indirilenler> Resources/Sounds [paket ...]`.

## Daktilo ve Yumuşak — Yazı'nın kendi sentezi

Kayıt kullanılmadı; `scripts/synth_sounds.py` saf Python ile (süzülmüş gürültü, perdesi düşen sinüs, hafif
metal tını) üretir. Tohumlu rastgelelik: her çalıştırmada aynı dosyalar. Telif Yazı'ya aittir; üçüncü
taraf lisansı yoktur.

| Kimlik | Tür | Ad | Not |
|---|---|---|---|
| daktilo-sentez | Daktilo | Eski daktilo — çekiç kâğıda | tuş dibi + çekiç vuruşu + gövde + geri sekme; Enter'da dönüş kolu cırcırı |
| yumusak-kece | Yumuşak | Keçe — alçak, boğuk | alçak geçiren gürültü + tok sinüs, kısa |
| damla | Yumuşak | Damla — neredeyse sessiz | küçük ahşap tıkırtısı, bırakışta hemen hiç ses yok |

Düzey: harf basışlarının ortalama RMS'i hedefe getirilir (daktilo 800, keçe 520, damla 380; EG Oreo ≈ 650).

Gerçek bir el daktilosu kaydı (ör. freesound.org CC0) eklenmedi: lisansı sayfadan doğrulanamadı.
Daktilo modundaki zil ve şaryo sesi `Zil.swift`'te çalışma anında sentezlenir.

Yeniden üretmek: `python3 -I scripts/synth_sounds.py Resources/Sounds`
