# Yazı ile gelen yazı tipleri

Hepsi **SIL Open Font License 1.1** ile dağıtılır; her ailenin lisans metni kendi klasöründe `OFL.txt`
dosyasındadır. Dosyalar değiştirilmeden (yeniden adlandırma, alt kümeleme, örnekleme yok) olduğu gibi
paketlenmiştir; yalnızca Yazı sürecine kaydedilir (`Fonts.swift`, `CTFontManagerRegisterFontsForURL(.process)`),
sisteme kurulmaz. Yazı tipleri ayrı olarak satılmaz.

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

## Yeniden indirmek / güncellemek

Dosyaları resmi depolardan aynı yollarla indirip `Resources/Fonts/<Klasör>/` altına koyun, `OFL.txt`'yi
yanında tutun ve kapsamayı yeniden denetleyin (ör. `fontTools` ile `getBestCmap()` içinde yukarıdaki harfler).
