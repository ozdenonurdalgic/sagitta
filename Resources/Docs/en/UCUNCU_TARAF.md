# Third-Party Components

Sagitta uses the components below, each under its own license. Thank you.

## Key sounds: Mechvibes

The key sound packs are cut from real mechanical keyboard recordings by the Mechvibes project (EG Oreo, Topre Purple Hybrid PBT, Cherry MX Brown PBT, Cherry MX Black ABS, Cherry MX Red ABS, EG Crystal Purple, Cherry MX Blue PBT). The recordings are inside the app, in the `Sounds` folder.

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

The line-end bell and the carriage sound are not recordings; they're synthesized inside Sagitta while it runs.

## Added sound packs

Each pack lives in `Sounds/<id>/`: press (`_d`) and release (`_u`) WAV files (mono, 16-bit) for `harf0…harf11`,
`bosluk`, `enter` and `sil`. The IDs are stored in UserDefaults; don't change them.

### Mechanical — Mechvibes (MIT)

Source: https://github.com/hainguyents13/mechvibes (`soundpacks/keyboard/`, `main` branch), MIT license —
text: `LICENSE-mechvibes.txt` (Copyright (c) Hải Nguyễn). The long recording (`.ogg`) was decoded with `oggdec`,
cut with `scripts/slice_sounds.py` according to the pack's `config.json` timings, and peak-normalised to -4 dB.
All 10 keyboard packs in the official repository are included.

| ID | Name (in the menu) | Added |
|---|---|---|
| eg-oreo | EG Oreo — full, deep | v0.1 |
| topre-purple-hybrid-pbt | Topre — creamy, soft | v0.1 |
| cherrymx-brown-pbt | Cherry MX Brown | v0.1 |
| cherrymx-brown-abs | Cherry MX Brown (ABS) | 12 November 2026 |
| cherrymx-black-abs | Cherry MX Black | v0.1 |
| cherrymx-black-pbt | Cherry MX Black (PBT) | 12 November 2026 |
| cherrymx-red-abs | Cherry MX Red | v0.1 |
| eg-crystal-purple | EG Crystal Purple | v0.1 |
| cherrymx-blue-pbt | Cherry MX Blue | v0.1 |
| cherrymx-blue-abs | Cherry MX Blue (ABS) | 12 November 2026 |

To regenerate: download the packs with `config.json` + sound file, run `oggdec -o full.wav <sound>.ogg`, then
`python3 -I scripts/slice_sounds.py <downloads> Resources/Sounds [pack ...]`.

### Typewriter and Soft — Sagitta's own synthesis

No recordings were used; `scripts/synth_sounds.py` generates them in pure Python (filtered noise, a sine with
falling pitch, a light metallic timbre). Seeded randomness: the same files on every run. Copyright belongs to
Sagitta; there is no third-party license.

| ID | Type | Name | Note |
|---|---|---|---|
| daktilo-sentez | Typewriter | Old typewriter — hammer on paper | key bottom + hammer strike + body + rebound; a return-lever ratchet on Enter |
| yumusak-kece | Soft | Felt — low, muffled | low-pass noise + a full sine, short |
| damla | Soft | Drop — almost silent | a small wooden tick, almost no sound on release |

Level: the average RMS of letter presses is brought to a target (typewriter 800, felt 520, drop 380; EG Oreo ≈ 650).

A real manual typewriter recording (e.g. freesound.org CC0) was not added: its license couldn't be verified from the page.
The line-end bell and carriage sound in Forward mode are synthesized at runtime in `Zil.swift`.

To regenerate: `python3 -I scripts/synth_sounds.py Resources/Sounds`

## Sagitta typefaces

All are distributed under the **SIL Open Font License 1.1**; each family's license text is in the `OFL.txt` file
in its own folder. The files are bundled unmodified (no renaming, subsetting or sampling); they are registered only
for the Sagitta process (`Fonts.swift`, `CTFontManagerRegisterFontsForURL(.process)`) and aren't installed on the
system. Sagitta's typefaces are not sold separately.

Turkish coverage was checked for every file (fontTools + CoreText): ç ğ ı İ ö ş ü Ç Ğ Ö Ş Ü â î û Â Î Û
and “ ” ‘ ’ — – … « » — all complete. For Amiri, every letter and diacritic of the bismillah line (including U+0670) is present.

Download date: 12 November 2026. Source: the Google Fonts repository (`github.com/google/fonts`, `main` branch) and
the iA-Fonts repository (`github.com/iaolo/iA-Fonts`, `master` branch).

| Folder | Family | Designer | Version | Files | Source | Copyright |
|---|---|---|---|---|---|---|
| Literata | Literata | TypeTogether (Veronika Burian, José Scaglione) | 3.103 | variable roman + italic (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/literata · upstream https://github.com/googlefonts/literata | © 2017 The Literata Project Authors |
| EBGaramond | EB Garamond | Georg Duffner, Octavio Pardo | 1.003 | variable roman + italic (wght) | https://github.com/google/fonts/tree/main/ofl/ebgaramond · https://github.com/octaviopardo/EBGaramond12 | © 2017 The EB Garamond Project Authors |
| CrimsonPro | Crimson Pro | Jacques Le Bailly | 1.003 | variable roman + italic (wght) | https://github.com/google/fonts/tree/main/ofl/crimsonpro · https://github.com/Fonthausen/CrimsonPro | © 2018 The Crimson Pro Project Authors |
| SourceSerif4 | Source Serif 4 | Frank Grießhammer (Adobe) | 4.004 | variable roman + italic (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/sourceserif4 · https://github.com/adobe-fonts/source-serif | © 2014–2021 Adobe, Reserved Font Name “Source” |
| Lora | Lora | Cyreal (Olga Karpushina, Alexei Vanyashin) | 3.008 | variable roman + italic (wght) | https://github.com/google/fonts/tree/main/ofl/lora · https://github.com/cyrealtype/Lora-Cyrillic | © 2011 The Lora Project Authors, Reserved Font Name “Lora” |
| Spectral | Spectral | Production Type | 2.005 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/spectral · https://github.com/productiontype/Spectral | © 2017 The Spectral Project Authors |
| Newsreader | Newsreader | Production Type | 1.003 | variable roman + italic (opsz, wght) | https://github.com/google/fonts/tree/main/ofl/newsreader · https://github.com/productiontype/Newsreader | © 2020 The Newsreader Project Authors |
| iAWriterQuattro | iA Writer Quattro S | Information Architects (based on IBM Plex) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Quattro | © 2018 Information Architects Inc., RFN “iA Writer”; © 2017 IBM Corp., RFN “Plex” |
| iAWriterDuo | iA Writer Duo S | Information Architects (based on IBM Plex) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Duo | same |
| iAWriterMono | iA Writer Mono S | Information Architects (based on IBM Plex) | 2.000 | Regular, Italic, Bold (Static) | https://github.com/iaolo/iA-Fonts/tree/master/iA%20Writer%20Mono | same |
| CourierPrime | Courier Prime | Alan Dague-Greene (Quote-Unquote Apps) | 3.018 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/courierprime · https://github.com/quoteunquoteapps/CourierPrime | © 2015 The Courier Prime Project Authors |
| IBMPlexSans | IBM Plex Sans | Mike Abbink, Bold Monday | 3.201 | variable roman + italic (wdth, wght) | https://github.com/google/fonts/tree/main/ofl/ibmplexsans · https://github.com/IBM/plex | © 2017 IBM Corp., RFN “Plex” |
| IBMPlexMono | IBM Plex Mono | Mike Abbink, Bold Monday | 2.3 | Regular, Italic, Bold | https://github.com/google/fonts/tree/main/ofl/ibmplexmono · https://github.com/IBM/plex | © 2017 IBM Corp., RFN “Plex” |
| Amiri | Amiri (for the bismillah line) | Khaled Hosny, Sebastian Kosch | 1.002 | Regular | https://github.com/google/fonts/tree/main/ofl/amiri · https://github.com/aliftype/amiri | © 2010–2022 The Amiri Project Authors |

Total ≈ 11 MB.

### Downloading again / updating

Download the files from the official repositories along the same paths, put them under `Resources/Fonts/<Folder>/`,
keep `OFL.txt` next to them and check coverage again (e.g. the letters above in `getBestCmap()` with `fontTools`).

macOS typefaces such as Iowan Old Style, Charter, New York, Athelas, Palatino, Baskerville, Hoefler Text, Optima, Avenir Next, Seravek, American Typewriter, SF Mono and Diwan Mishafi are not distributed with Sagitta; they're used from macOS itself and are subject to Apple's license.

## Claude Code

Claude Code is software by Anthropic PBC; it isn't distributed with Sagitta. You install it yourself and use it under Anthropic's terms. Sagitta is not affiliated with Anthropic.

## Apple frameworks

AppKit, AVFoundation, QuartzCore, macOS's built-in voices and Shortcuts are part of macOS.
