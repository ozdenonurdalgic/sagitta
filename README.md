# Sagitta

**Yalnızca ileri.** Sagitta, Türkçe yazanlar için sakin bir macOS yazı uygulaması. Adı Latincede “ok”: fizikçilerin entropinin okuna verdiği ad. Yazı, hayat gibi, yalnızca ileri akar: geriye bakmazsın, hatalar o an değil sonra düzelir, sen akışta kalırsın. Arkanı sessizce toparlayan biri var: Claude yazım hatalarını ve eksik harfleri düzeltir, notlarını yerine işler. Senin yerine asla yazmaz.

- İleri mod (varsayılan): imleç hep sonda, silmek yok; ⌫ bir not açar ⟦…⟧, not da arkadan işlenir. fn D serbest mod.
- Claude ile yalnızca yeni yazılanı düzelten, yumuşak, geri alınabilir düzeltme (fn S, fn Z).
- Hızlı notlar ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧, notla tanımlanan kurallar.
- İlham kartı (fn I), Okur Gözü (fn R); isteğe bağlı iskelet (fn O), sesli okuma (fn B).
- Paketler: Dinî paket (bismillah, dinî kalıplar, hicri tarih) kurulumda sorulur, zorunlu değil.
- İsteğe bağlı ritüeller: eşik, yarın satırı, Temmet, vakit ışığı, mürekkep izi, yaprak, satır sonu zili.
- Pastel temalar, yazı tipleri, gerçek mekanik klavye sesleri.
- Telemetri yok, hesap yok.

Kullanıcı kılavuzu: [Docs/KILAVUZ.md](Docs/KILAVUZ.md) · Gizlilik: [Docs/GIZLILIK.md](Docs/GIZLILIK.md) · Lisans: [Docs/LISANS.md](Docs/LISANS.md) · Üçüncü taraf: [Docs/UCUNCU_TARAF.md](Docs/UCUNCU_TARAF.md) · Sürüm notları: [Docs/SURUM_NOTLARI.md](Docs/SURUM_NOTLARI.md)

## Gerekenler

- macOS 14 Sonoma ya da sonrası (Apple Silicon ya da Intel).
- Düzeltme ve ilham için: kullanıcının kendi [Claude Code](https://claude.com/claude-code) kurulumu ve Claude aboneliği. Sagitta, Claude Code'u görünmeden `claude -p` ile çalıştırır (kendi kısa sistem promptuyla; araçlar, MCP, ayarlar ve oturum kaydı kapalı). API anahtarı gerekmez.

  ```
  curl -fsSL https://claude.ai/install.sh | bash
  claude   # bir kez çalıştırıp giriş yap
  ```

- Derlemek için: Xcode 15+ ya da Swift 5.10 araç zinciri.
- İsteğe bağlı: Rahatsız Etme için Kestirmeler'de “Sagitta Odak Aç” ve “Sagitta Odak Kapat” kestirmeleri.

Sagitta, Anthropic ile bağlantılı değildir; Anthropic tarafından onaylanmamış ya da desteklenmemiştir.

## Derleme

```
swift build                 # hata ayıklama derlemesi
./build.sh                  # sürüm derlemesi, build/Sagitta.app olarak paketler
./build.sh --install        # derler ve /Applications/Sagitta.app olarak kurar
```

`swift run` ile çalışırken belgeler kaynak ağacındaki `Resources/Docs` klasöründen okunur.

## Paketleme ve dağıtım

`build.sh` uygulama paketini kurar: ikili dosya, `Info.plist`, simge, `Resources/Sounds`, `Resources/Fonts` ve `Resources/Docs`; ardından yerel (ad-hoc) imza atar. Satış için:

1. Developer ID Application sertifikasıyla, sertleştirilmiş çalışma zamanıyla imzala:
   `codesign --force --deep --options runtime --timestamp --sign "Developer ID Application: …" "build/Sagitta.app"`
2. Bir zip ya da dmg hazırla ve notarize et:
   `xcrun notarytool submit Yazi.zip --keychain-profile "<profil>" --wait`
3. Notarizasyon biletini zımbala: `xcrun stapler staple "build/Sagitta.app"`
4. `Info.plist` içindeki paket kimliğini ve sürüm numaralarını yayın öncesi gözden geçir.

Lisans metni (`Docs/LISANS.md`) yer tutucular içerir ([E-posta], [Şehir]) ve satıştan önce bir avukata okutulmalıdır.

## Proje yapısı

- `Sources/Yazi/` · uygulama (AppKit, TextKit 1). `Editor.swift` editör ve düzeltme hattı; `Claude.swift` Claude Code çağrısı; `Store.swift` klasör ve git; `Notes.swift`, `QuickNotes.swift`, `Rules.swift`, `Phrases.swift`, `Touch.swift` notlar, kurallar, kalıplar; `Reading.swift` okuma özellikleri; `Ritual.swift` ritüeller; `Theme.swift`, `KeySound.swift` görünüm ve sesler; `Onboarding.swift`, `Tutorial.swift`, `Help.swift`, `Markdown.swift`, `Pastel.swift` kurulum sihirbazı, tanıtım turu ve kılavuz.
- `Resources/` · Info.plist, simge, tuş sesleri, yazı tipleri, uygulamayla gelen belgeler (`Resources/Docs`).
- `Docs/` · aynı belgelerin depo kopyası. Belgeyi değiştirince iki kopyayı da güncelle: `cp Docs/*.md Resources/Docs/`.
- `scripts/` · ses kesme betiği ve saf mantık sınamaları.
