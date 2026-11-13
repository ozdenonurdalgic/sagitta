# Sagitta: ad değişikliği, İleri mod, paketler (dinî paket)

## Context
Yazı satılabilir bir ürüne dönüşüyor ve Azerice/İngilizce gelecek. Kullanıcının istekleri:
1. Dinî öğeler zorunlu olmasın ("dinde zorlama yoktur"): ayrı bir **paket** gibi açılıp kapansın; bu yapı ileride başka paketlere de yol açsın.
2. Uygulamanın adı **Sagitta** olsun (Latince "ok": entropinin oku, hep ileri). Logo da buna göre değişsin.
3. Daktilo modunun adı **İleri mod** olsun ve varsayılan olarak açık gelsin.
Çeviri işi (Azerice + İngilizce, ajanlarla) bu üçünden SONRA ayrı bir tur olarak yapılacak; metinler ondan önce sabitlensin.

Kararlar (kullanıcı verdi): paket kurulum sihirbazında sorulsun, hiçbir seçenek önceden işaretli olmasın (kullanıcının kendi
kurulumunda açık kalsın); paket kapalıyken eski yazılardaki bismillah satırı dosyada kalsın, süsü ve koruması sürsün.

## 1. Paket altyapısı + Dinî paket
- Yeni `Sources/Yazi/Paketler.swift`: `enum Paket: String, CaseIterable { case dini }`, `isOn` (UserDefaults "paket.dini"),
  başlık/açıklama, `Paket.changed` bildirimi. Yapı `Features.swift`'teki `Feature` ile aynı olsun (orayı örnek al).
  Varsayılan: kapalı; ama eski kurulumda (`kurulumTamam` var, "paket.dini" yok) → açık say (senin kurulumun değişmesin).
- Pakete bağlanacaklar (paket kapalıyken):
  - `Store.newDocument()`: yeni yazı bismillah yerine boş başlar. `Tutorial.swift:81` deneme yazısı da.
  - `Phrases` (dinî kalıplar, /sav /ra /cc /as) ve prompt eki: `Feature.kaliplar` yerine/ek olarak `Paket.dini.isOn`
    (Editor.swift check(), Kurallar menüsündeki "Hazır kalıplar"). `Feature.kaliplar` Özellikler listesinden pakete taşınır.
  - Temmet satırı: hicri tarih yalnızca paket açıkken (Ritual.swift / Takvim.swift); "Temmet" kelimesi de → kapalıyken "Son".
  - Ayarlar'daki bismillah yazı tipi seçimi yalnızca paket açıkken görünür (Settings.swift).
  - Hoş geldin sayfası (Onboarding.swift:258) ve Eşik: bismillah yerine Sagitta logosu/adı.
  - Bismillah biçimleme/koruma (`Editor.isBismillah`, `protectedEnd`) olduğu gibi kalır: metinde varsa çalışır.
- Arayüz: Ayarlar'a "Paketler" bölümü (her paket: ad, kısa açıklama, aç/kapat); Yazı → Özellikler menüsünün altına "Paketler".
- Kurulum sihirbazı: `gorunum` ile `klavye` arasına `paketler` adımı; "Dinî paket" kutusu boş gelir, sade bir açıklama, baskı yok.
- Belgeler: KILAVUZ'da "Paketler" bölümü; dinî öğelerin anlatımı oraya taşınır (Docs/ ve Resources/Docs/ ikisi birden).

## 2. İleri mod (eski Daktilo)
- `main.swift` applicationWillFinishLaunching `register(defaults:)` içine `"daktilo": true` (anahtar adı aynı kalır,
  eski ayarlar korunur). Kullanıcıya görünen her "daktilo" → "İleri mod" / "ileri modda" (Editor.swift durum yazıları,
  main.swift menü, Settings, Help kısayol kartı, Tutorial, Onboarding, KILAVUZ, SURUM_NOTLARI). fn D aynı kalır.
  Tuş sesi paketi "Daktilo" bir ses adı olarak kalır; "Daktilo zili/şaryo" → "İleri mod zili"; "Yaprak (daktiloda…)" → "(ileri modda…)".
- Tanıtım turu: artık İleri modda başlar. Notlar adımı "fn D ile gir" yerine "⌫ not açar" ile başlar; çıkış adımı
  "fn D ile serbest moda geç, istersen dön" olur. Turun ilk yazma adımı İleri modda da çalışır (yalnızca sona ekleme).
- İlk açılışta kısa durum yazısı: "İleri mod: yalnızca ileri · ⌫ not açar · fn D serbest".

## 3. Ad: Yazı → Sagitta
- Info.plist: CFBundleName/DisplayName "Sagitta", bundle id `com.kemal.sagitta`, sürüm 1.1.
- Ayar taşıma: ilk açılışta `UserDefaults(suiteName: "com.kemal.yazi")` içindeki her şey yeni alana bir kez kopyalanır
  (anahtar "tasindi"). Yazılar klasörü değişmez (~/Yazilar ve .yazi/ olduğu gibi kalır; dosya biçimi aynı).
- build.sh / package_dmg.sh: `build/Sagitta.app`, `/Applications/Sagitta.app`; kurulumda eski Yazı.app'i kapatıp
  kaldırmayı kullanıcıya bırak (komut yazdır). Swift hedef adı ve `Sources/Yazi` klasör adı DEĞİŞMEZ (gereksiz karmaşa).
- Görünen "Yazı" (uygulama adı anlamında) → "Sagitta": menüler (main.swift "Yazı" menüsü), Hakkında, Ayarlar, sihirbaz,
  tur, Yardım, KILAVUZ, LISANS (ürün adı), README, SURUM_NOTLARI. "yazı" (metin anlamında) kalır — tek tek bak, kör değiştirme yok.
- Logo: `Resources/icon.swift` yeniden: adaçayı zemin, ince lavanta bir ok (yatık, sağa-yukarı), ucu kalem ucu gibi; Yazi.icns → Sagitta.icns.
- Hafıza ve YAPILACAKLAR: ad değişikliği not edilir.

## Sıra ve yürütme
Ana oturumda, ajansız (iş birbirine bağlı ve aynı dosyalara dokunuyor): 1 → 2 → 3, her adımda `swift build` + commit,
YAPILACAKLAR.md'ye ara not. Kurulum kullanıcıda (`! cd ~/Yazi && ./build.sh --install`), uygulamayı ben kapatmam.
Sonra ayrı tur: çeviri altyapısı (ben) + 2–3 ajan (metin taşıma, EN/AZ çeviri, belgeler), dile göre düzeltme promptları.

## Doğrulama
- `swift build` temiz; mevcut testler: scripts/okuma_test.swift, scripts/test/ritual_test.swift (Takvim değişirse temmet testine paket kapalı durumu ekle).
- Küçük swiftc sınaması: paket kapalı → newDocument boş başlar, Phrases uygulanmaz, temmet satırında hicri yok; açık → eskisi gibi.
- `grep -rni daktilo` yalnızca iç anahtar/kod adlarında ve ses paketinde kalmalı; `grep "Yazı.app\|com.kemal.yazi"` yalnızca taşıma kodunda.
- Kullanıcı denemesi: kurulumdan sonra ayarlar ve yazılar yerinde mi, İleri mod açık mı, sihirbazda Paketler adımı (Yardım → Kurulum Sihirbazı).
