# Üçüncü Taraf Bileşenleri

Sagitta, aşağıdaki bileşenleri kendi lisanslarıyla birlikte kullanır. Teşekkürler.

## Tuş sesleri: Mechvibes

Tuş sesi paketleri Mechvibes projesinin gerçek mekanik klavye kayıtlarından kesilmiştir (EG Oreo, Topre Purple Hybrid PBT, Cherry MX Brown PBT, Cherry MX Black ABS, Cherry MX Red ABS, EG Crystal Purple, Cherry MX Blue PBT). Kayıtlar uygulamanın içinde `Sounds` klasöründedir.

```
MIT License

Copyright (c) 2026 Hải Nguyễn

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

Satır sonu zili ve şaryo sesi bir kayıt değildir; Sagitta'nın içinde, çalışırken sentezlenir.

## Eklenen ses paketleri

Her paket `Sounds/<kimlik>/` klasöründedir: `harf0…harf11`, `bosluk`, `enter`, `sil` için basış (`_d`) ve
bırakış (`_u`) WAV dosyaları (mono, 16 bit). Kimlikler UserDefaults'ta saklanır; değiştirmeyin.

### Mekanik — Mechvibes (MIT)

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

### Daktilo ve Yumuşak — Sagitta'nın kendi sentezi

Kayıt kullanılmadı; `scripts/synth_sounds.py` saf Python ile (süzülmüş gürültü, perdesi düşen sinüs, hafif
metal tını) üretir. Tohumlu rastgelelik: her çalıştırmada aynı dosyalar. Telif Sagitta'ya aittir; üçüncü
taraf lisansı yoktur.

| Kimlik | Tür | Ad | Not |
|---|---|---|---|
| daktilo-sentez | Daktilo | Eski daktilo — çekiç kâğıda | tuş dibi + çekiç vuruşu + gövde + geri sekme; Enter'da dönüş kolu cırcırı |
| yumusak-kece | Yumuşak | Keçe — alçak, boğuk | alçak geçiren gürültü + tok sinüs, kısa |
| damla | Yumuşak | Damla — neredeyse sessiz | küçük ahşap tıkırtısı, bırakışta hemen hiç ses yok |

Düzey: harf basışlarının ortalama RMS'i hedefe getirilir (daktilo 800, keçe 520, damla 380; EG Oreo ≈ 650).

Gerçek bir el daktilosu kaydı (ör. freesound.org CC0) eklenmedi: lisansı sayfadan doğrulanamadı.
İleri moddaki satır sonu zili ve şaryo sesi `Zil.swift`'te çalışma anında sentezlenir.

Yeniden üretmek: `python3 -I scripts/synth_sounds.py Resources/Sounds`

## Sagitta tipleri

Hepsi **SIL Open Font License 1.1** ile dağıtılır; her ailenin lisans metni kendi klasöründe `OFL.txt`
dosyasındadır. Dosyalar değiştirilmeden (yeniden adlandırma, alt kümeleme, örnekleme yok) olduğu gibi
paketlenmiştir; yalnızca Sagitta sürecine kaydedilir (`Fonts.swift`, `CTFontManagerRegisterFontsForURL(.process)`),
sisteme kurulmaz. Sagitta tipleri ayrı olarak satılmaz.

Türkçe kapsama her dosya için denetlendi (fontTools + CoreText): ç ğ ı İ ö ş ü Ç Ğ Ö Ş Ü â î û Â Î Û
ve “ ” ‘ ’ — – … « » — hepsi tam. Amiri için bismillah satırının bütün harf ve harekeleri (U+0670 dahil) tam.

İndirme tarihi: 12 Kasım 2026. Kaynak: Google Fonts deposu (`github.com/google/fonts`, `main` dalı) ve
iA-Fonts deposu (`github.com/iaolo/iA-Fonts`, `master` dalı).

| Klasör | Aile | Tasarımcı | Sürüm | Dosyalar | Kaynak | Telif |
|---|---|---|---|---|---|---|
| Literata | Literata | TypeTogether (Veronika Burian, José Scaglione) | 3.103 | değişken roman + italik (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/literata · üst kaynak https://github.com/googlefonts/literata | © 2017 The Literata Project Authors |
| EBGaramond | EB Garamond | Georg Duffner, Octavio Pardo | 1.003 | değişken roman + italik (wght) | https://github.com/google/fonts/tree/main/ofl/ebgaramond · https://github.com/octaviopardo/EBGaramond12 | © 2017 The EB Garamond Project Authors |
| CrimsonPro | Crimson Pro | Jacques Le Bailly | 1.003 | değişken roman + italik (wght) | https://github.com/google/fonts/tree/main/ofl/crimsonpro · https://github.com/Fonthausen/CrimsonPro | © 2018 The Crimson Pro Project Authors |
| SourceSerif4 | Source Serif 4 | Frank Grießhammer (Adobe) | 4.004 | değişken roman + italik (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/sourceserif4 · https://github.com/adobe-fonts/source-serif | © 2014–2021 Adobe, Reserved Font Name “Source” |
| Lora | Lora | Cyreal (Olga Karpushina, Alexei Vanyashin) | 3.008 | değişken roman + italik (wght) | https://github.com/google/fonts/tree/main/ofl/lora · https://github.com/cyrealtype/Lora-Cyrillic | © 2011 The Lora Project Authors, Reserved Font Name “Lora” |
| Spectral | Spectral | Production Type | 2.005 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/spectral · https://github.com/productiontype/Spectral | © 2017 The Spectral Project Authors |
| Newsreader | Newsreader | Production Type | 1.003 | değişken roman + italik (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/newsreader · https://github.com/productiontype/Newsreader | © 2020 The Newsreader Project Authors |
| iAWriterQuattro | iA Writer Quattro S | Information Architects (IBM Plex temelli) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Quattro | © 2018 Information Architects Inc., RFN “iA Writer”; © 2017 IBM Corp., RFN “Plex” |
| iAWriterDuo | iA Writer Duo S | Information Architects (IBM Plex temelli) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Duo | aynı |
| iAWriterMono | iA Writer Mono S | Information Architects (IBM Plex temelli) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Mono | aynı |
| CourierPrime | Courier Prime | Alan Dague-Greene (Quote-Unquote Apps) | 3.018 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/courierprime · https://github.com/quoteunquoteapps/CourierPrime | © 2015 The Courier Prime Project Authors |
| IBMPlexSans | IBM Plex Sans | Mike Abbink, Bold Monday | 3.201 | değişken roman + italik (wdth, wght) | https://github.com/google/fonts/tree/main/ofl/ibmplexsans · https://github.com/IBM/plex | © 2017 IBM Corp., RFN “Plex” |
| IBMPlexMono | IBM Plex Mono | Mike Abbink, Bold Monday | 2.3 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/ibmplexmono · https://github.com/IBM/plex | © 2017 IBM Corp., RFN “Plex” |
| Amiri | Amiri (bismillah satırı için) | Khaled Hosny, Sebastian Kosch | 1.002 | Regular | https://github.com/google/fonts/tree/main/ofl/amiri · https://github.com/aliftype/amiri | © 2010–2022 The Amiri Project Authors |

Toplam ≈ 11 MB.

### Yeniden indirmek / güncellemek

Dosyaları resmi depolardan aynı yollarla indirip `Resources/Fonts/<Klasör>/` altına koyun, `OFL.txt`'yi
yanında tutun ve kapsamayı yeniden denetleyin (ör. `fontTools` ile `getBestCmap()` içinde yukarıdaki harfler).

Iowan Old Style, Charter, New York, Athelas, Palatino, Baskerville, Hoefler Text, Optima, Avenir Next, Seravek, American Typewriter, SF Mono ve Diwan Mishafi gibi macOS yazı tipleri Sagitta'yla dağıtılmaz; macOS'un kendisinden kullanılır ve Apple'ın lisansına tabidir.

## Claude Code

Claude Code, Anthropic PBC'nin yazılımıdır; Sagitta'yla dağıtılmaz. Kullanıcı kendisi kurar ve Anthropic'in koşullarıyla kullanır. Sagitta'nın Anthropic'le bir bağı yoktur.

## Apple çerçeveleri

AppKit, AVFoundation, QuartzCore ve macOS'un yerleşik sesleri ile Kestirmeler, macOS'un parçasıdır.
