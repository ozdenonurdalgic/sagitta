# Üçüncü tərəf komponentləri

Sagitta aşağıdakı komponentlərdən onların öz lisenziyaları ilə istifadə edir. Təşəkkürlər.

## Düymə səsləri: Mechvibes

Düymə səsi paketləri Mechvibes layihəsinin əsl mexaniki klaviatura yazılarından kəsilib (EG Oreo, Topre Purple Hybrid PBT, Cherry MX Brown PBT, Cherry MX Black ABS, Cherry MX Red ABS, EG Crystal Purple, Cherry MX Blue PBT). Yazılar tətbiqin içində, `Sounds` qovluğundadır.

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

Sətir sonu zəngi və karetka səsi yazı deyil; Sagitta-nın içində, işləyərkən sintez olunur.

## Əlavə edilmiş səs paketləri

Hər paket `Sounds/<identifikator>/` qovluğundadır: `harf0…harf11`, `bosluk`, `enter`, `sil` üçün basma (`_d`) və
buraxma (`_u`) WAV faylları (mono, 16 bit). İdentifikatorlar UserDefaults-da saxlanır; onları dəyişməyin.

### Mexaniki — Mechvibes (MIT)

Mənbə: https://github.com/hainguyents13/mechvibes (`soundpacks/keyboard/`, `main` budağı), MIT lisenziyası —
mətni: `LICENSE-mechvibes.txt` (Copyright (c) Hải Nguyễn). Uzun yazı (`.ogg`) `oggdec` ilə açılıb
`scripts/slice_sounds.py` ilə paketin `config.json` vaxtlarına görə kəsildi, pik səviyyəsi -4 dB-yə
bərabərləşdirildi. Rəsmi repozitoriyadakı 10 klaviatura paketinin hamısı var.

| İdentifikator | Ad (menyuda) | Əlavə olunub |
|---|---|---|
| eg-oreo | EG Oreo — dolğun, dərin | v0.1 |
| topre-purple-hybrid-pbt | Topre — kremli, yumşaq | v0.1 |
| cherrymx-brown-pbt | Cherry MX Brown | v0.1 |
| cherrymx-brown-abs | Cherry MX Brown (ABS) | 12 noyabr 2026 |
| cherrymx-black-abs | Cherry MX Black | v0.1 |
| cherrymx-black-pbt | Cherry MX Black (PBT) | 12 noyabr 2026 |
| cherrymx-red-abs | Cherry MX Red | v0.1 |
| eg-crystal-purple | EG Crystal Purple | v0.1 |
| cherrymx-blue-pbt | Cherry MX Blue | v0.1 |
| cherrymx-blue-abs | Cherry MX Blue (ABS) | 12 noyabr 2026 |

Yenidən yaratmaq: paketləri `config.json` + səs faylı ilə yükləyib `oggdec -o full.wav <səs>.ogg`, sonra
`python3 -I scripts/slice_sounds.py <yüklənənlər> Resources/Sounds [paket ...]`.

### Yazı makinası və Yumşaq — Sagitta-nın öz sintezi

Yazı istifadə olunmayıb; `scripts/synth_sounds.py` onları təmiz Python ilə (süzülmüş küy, yüksəkliyi enən sinusoid,
yüngül metal tembri) yaradır. Toxumlu təsadüfilik: hər işə salmada eyni fayllar. Müəllif hüququ Sagitta-ya məxsusdur;
üçüncü tərəf lisenziyası yoxdur.

| İdentifikator | Növ | Ad | Qeyd |
|---|---|---|---|
| daktilo-sentez | Yazı makinası | Köhnə yazı makinası — çəkic kağıza | düymə dibi + çəkic zərbəsi + gövdə + geri sıçrayış; Enter-də qayıdış qolunun cırıltısı |
| yumusak-kece | Yumşaq | Keçə — alçaq, boğuq | alçaq tezlikli süzgəcdən keçmiş küy + dolğun sinusoid, qısa |
| damla | Yumşaq | Damla — demək olar ki, səssiz | kiçik taxta taqqıltısı, buraxanda demək olar ki, səs yoxdur |

Səviyyə: hərf basmalarının orta RMS-i hədəfə gətirilir (yazı makinası 800, keçə 520, damla 380; EG Oreo ≈ 650).

Əsl əl yazı makinası yazısı (məs. freesound.org CC0) əlavə olunmadı: lisenziyasını səhifədən təsdiqləmək olmadı.
İrəli rejimdəki sətir sonu zəngi və karetka səsi `Zil.swift`-də iş zamanı sintez olunur.

Yenidən yaratmaq: `python3 -I scripts/synth_sounds.py Resources/Sounds`

## Sagitta şriftləri

Hamısı **SIL Open Font License 1.1** ilə yayılır; hər ailənin lisenziya mətni öz qovluğundakı `OFL.txt`
faylındadır. Fayllar dəyişdirilmədən (yenidən adlandırma, alt çoxluq, nümunələmə yoxdur) olduğu kimi
paketlənib; yalnız Sagitta prosesində qeydə alınır (`Fonts.swift`, `CTFontManagerRegisterFontsForURL(.process)`),
sistemə quraşdırılmır. Sagitta şriftləri ayrıca satılmır.

Türk hərflərinin əhatəsi hər fayl üçün yoxlanıb (fontTools + CoreText): ç ğ ı İ ö ş ü Ç Ğ Ö Ş Ü â î û Â Î Û
və “ ” ‘ ’ — – … « » — hamısı tamdır. Amiri üçün bismillah sətrinin bütün hərf və hərəkələri (U+0670 daxil) tamdır.

Yükləmə tarixi: 12 noyabr 2026. Mənbə: Google Fonts repozitoriyası (`github.com/google/fonts`, `main` budağı) və
iA-Fonts repozitoriyası (`github.com/iaolo/iA-Fonts`, `master` budağı).

| Qovluq | Ailə | Dizayner | Versiya | Fayllar | Mənbə | Müəllif hüququ |
|---|---|---|---|---|---|---|
| Literata | Literata | TypeTogether (Veronika Burian, José Scaglione) | 3.103 | dəyişkən roman + kursiv (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/literata · ilkin mənbə https://github.com/googlefonts/literata | © 2017 The Literata Project Authors |
| EBGaramond | EB Garamond | Georg Duffner, Octavio Pardo | 1.003 | dəyişkən roman + kursiv (wght) | https://github.com/google/fonts/tree/main/ofl/ebgaramond · https://github.com/octaviopardo/EBGaramond12 | © 2017 The EB Garamond Project Authors |
| CrimsonPro | Crimson Pro | Jacques Le Bailly | 1.003 | dəyişkən roman + kursiv (wght) | https://github.com/google/fonts/tree/main/ofl/crimsonpro · https://github.com/Fonthausen/CrimsonPro | © 2018 The Crimson Pro Project Authors |
| SourceSerif4 | Source Serif 4 | Frank Grießhammer (Adobe) | 4.004 | dəyişkən roman + kursiv (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/sourceserif4 · https://github.com/adobe-fonts/source-serif | © 2014–2021 Adobe, Reserved Font Name “Source” |
| Lora | Lora | Cyreal (Olga Karpushina, Alexei Vanyashin) | 3.008 | dəyişkən roman + kursiv (wght) | https://github.com/google/fonts/tree/main/ofl/lora · https://github.com/cyrealtype/Lora-Cyrillic | © 2011 The Lora Project Authors, Reserved Font Name “Lora” |
| Spectral | Spectral | Production Type | 2.005 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/spectral · https://github.com/productiontype/Spectral | © 2017 The Spectral Project Authors |
| Newsreader | Newsreader | Production Type | 1.003 | dəyişkən roman + kursiv (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/newsreader · https://github.com/productiontype/Newsreader | © 2020 The Newsreader Project Authors |
| iAWriterQuattro | iA Writer Quattro S | Information Architects (IBM Plex əsasında) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Quattro | © 2018 Information Architects Inc., RFN “iA Writer”; © 2017 IBM Corp., RFN “Plex” |
| iAWriterDuo | iA Writer Duo S | Information Architects (IBM Plex əsasında) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Duo | eyni |
| iAWriterMono | iA Writer Mono S | Information Architects (IBM Plex əsasında) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Mono | eyni |
| CourierPrime | Courier Prime | Alan Dague-Greene (Quote-Unquote Apps) | 3.018 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/courierprime · https://github.com/quoteunquoteapps/CourierPrime | © 2015 The Courier Prime Project Authors |
| IBMPlexSans | IBM Plex Sans | Mike Abbink, Bold Monday | 3.201 | dəyişkən roman + kursiv (wdth, wght) | https://github.com/google/fonts/tree/main/ofl/ibmplexsans · https://github.com/IBM/plex | © 2017 IBM Corp., RFN “Plex” |
| IBMPlexMono | IBM Plex Mono | Mike Abbink, Bold Monday | 2.3 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/ibmplexmono · https://github.com/IBM/plex | © 2017 IBM Corp., RFN “Plex” |
| Amiri | Amiri (bismillah sətri üçün) | Khaled Hosny, Sebastian Kosch | 1.002 | Regular | https://github.com/google/fonts/tree/main/ofl/amiri · https://github.com/aliftype/amiri | © 2010–2022 The Amiri Project Authors |

Cəmi ≈ 11 MB.

### Yenidən yükləmək / yeniləmək

Faylları rəsmi repozitoriyalardan eyni yollarla yükləyib `Resources/Fonts/<Qovluq>/` altına qoyun, `OFL.txt`-ni
yanında saxlayın və əhatəni yenidən yoxlayın (məs. `fontTools` ilə `getBestCmap()` içində yuxarıdakı hərflər).

Iowan Old Style, Charter, New York, Athelas, Palatino, Baskerville, Hoefler Text, Optima, Avenir Next, Seravek, American Typewriter, SF Mono və Diwan Mishafi kimi macOS şriftləri Sagitta ilə yayılmır; macOS-un özündən istifadə olunur və Apple-ın lisenziyasına tabedir.

## Claude Code

Claude Code Anthropic PBC-nin proqram təminatıdır; Sagitta ilə yayılmır. İstifadəçi onu özü quraşdırır və Anthropic-in şərtləri ilə istifadə edir. Sagitta-nın Anthropic ilə əlaqəsi yoxdur.

## Apple çərçivələri

AppKit, AVFoundation, QuartzCore, macOS-un daxili səsləri və Qısayollar macOS-un bir hissəsidir.
