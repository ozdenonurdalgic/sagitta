# Yazı — durum ve yapılacaklar

Kaynak: ~/Yazi · Yazılar: ~/Yazilar (tek klasör, git deposu) · Uygulama: /Applications/Yazı.app
Derle/kur: `./build.sh --install`

## Bitenler (v0.1, 12 Kasım 2026)
- AppKit editör, Iowan Old Style gövde, Mishafi bismillah, soluk pastel palet (açık/koyu)
- Her yeni yazı bismillah ile başlar; Claude o satıra dokunmaz
- 5 dakikada bir: değişiklik varsa sadece yeni kısım → `claude -p --model sonnet --effort low`
  (kendi kısa sistem promptumuz, araç/MCP/ayar kapalı, oturum kaydı yok)
- Yarım kalan son cümle bir sonraki tura kalır; fn+S ve çıkışta o da düzeltilir
- Düzeltmeler bağlamla bulunur; metin o arada değiştiyse dokunulmaz
- Yumuşak geçiş: eski kelime söner → yenisi adaçayı renginde belirir → mürekkebe döner
- fn+S hemen düzelt + commit · fn+I ilham (Opus) + "ilham istendi" commit · fn+Z Claude'un
  son düzeltmesini geri al · fn+T tam ekran + Rahatsız Etme (Kestirmeler) · Esc ilham kartını kapat
- Kullanım logu: ~/Yazilar/.yazi/kullanim.jsonl, ilhamlar: ~/Yazilar/.yazi/ilhamlar.jsonl

## Daktilo modu (12 Kasım, v0.2) — kuruldu 12 Kasım, kullanıcı deniyor
- fn+D aç/kapat (Yazı menüsünde de; UserDefaults "daktilo"). Açıkken: imleç gizli ve hep sonda, yalnızca sona ekleme,
  tıklama/ok/silme/⌘Z yok. ⌫ → ⟦ not açar (lavanta italik), tekrar ⌫ → ⟧ kapatır.
- fn+S / 5 dk turu: önce kapalı notlar → Sonnet'e (notlardan önceki ≤6000 karakter + notlar), JSON {bul, yerine} döner;
  Notes.changes yerlerini bulur, notları siler, applyChanges ile solup belirerek uygular; fn+Z düzenlemeleri geri alır.
  Sonra normal düzeltme turu. Açık not varsa periyodik tur bekler; fn+S/yazı değişimi/çıkış notu kapatıp işler.
- Kod: Sources/Yazi/Notes.swift, Claude.notesPrompt, Editor.swift (toggleTypewriter, processNotes, shouldChangeTextIn).
- Kurallar: notla tanımlanır ("⟦kural: /bs yazınca bismillahirrahmanirrahim⟧"); notes JSON'unda "kurallar" döner →
  ~/Yazilar/.yazi/kurallar.json (Rules.swift). Değiştirme kuralı yerelde (regex, harf/rakama bitişik değilse) yalnızca
  yeni metne, Claude'a gitmeden önce uygulanır; genel kural düzeltme promptuna eklenir. Yazı → Kurallar menüsünde liste, tıkla-sil.

## Kullanıcının yapması gereken
- Kestirmeler kuruldu ve test edildi (12 Kasım). İsimler NFD kaydedildi; Focus.swift iki biçimi de dener.
  ve "Yazı Odak Kapat" (→ Kapat). Rahatsız Etme'de izin verilen kişi/uygulama olmasın,
  "tekrarlanan aramalara izin ver" kapalı olsun.

## Sonra (kenarda duranlar)
- AKADEMİK MOD (kullanıcı istedi, 12 Kasım): denklemler dahil. Öneri: metinde LaTeX `$...$` (dosya düz .txt kalır),
  imleç dışındayken SwiftMath gibi yerel kütüphaneyle dizilmiş gösterim, içine girince kaynak; Claude düzeltme/not
  işleme `$...$` içine dokunmasın. Ara çözüm: Unicode semboller + kural kısayolları (/int → ∫, /pi → π).
  Not: şu an düzeltme promptunda "matematiğe dokunma" kuralı yok.
- Yerel AI / bulut kararı (3), görsel ilerleme: bahçe/çiçek (4)
- "Dünkü yarım cümle" açılışı, "8 ay önce şunu yazmıştın", günün cümlesi
- Fren mekanizmaları (90 dk kapanış ritüeli, dinlenme günü)
- fn+Z ile geri alınan kelimeleri kalıcı "dokunma" sözlüğüne yazmak
- Ölçüm: birkaç gün sonra kullanim.jsonl'den gerçek token maliyeti

## Bilinen notlar
- "selamin aleykum" → "Selamın aleyküm" yaptı (doğrusu "Selamün aleyküm"); gerekirse prompta örnek
- fn+harf kısayolları yerel event monitörüyle yakalanıyor; sistemin Globe kısayollarıyla çakışmıyor (S/I/Z/T)
- 'Şüpheli yanıt' kontrolü artık Türkçe karakterleri sayıp reddetmiyor (fold ile karşılaştırma)
- Görünüm menüsü (12 Kasım): 7 pastel tema + Otomatik (renk örnekli), 12 yazı tipi (kendi fontuyla listelenir),
  ⌘+ / ⌘- / ⌘0 boyut; seçimler UserDefaults'ta, geçişler CATransition fade ile
- Logo: Resources/Yazi.icns (kaynağı Resources/icon.swift — adaçayı zemin, Iowan italik "y" + lavanta imleç)
- Tuş sesi (12 Kasım): Mechvibes (MIT) gerçek kayıtları, 7 paket, Resources/Sounds (scripts/slice_sounds.py ile kesildi,
  oggdec gerekir: brew install vorbis-tools). Yazı menüsü → Tuş Sesi, 4 ses düzeyi, varsayılan EG Oreo / Kısık.
- DÜZELTİLDİ: imleç sona atlıyordu — sebep willProcessEditing’de tüm paragrafı yeniden biçimlendirmekti (düzenlenen aralık genişleyince NSLayoutManager imleci sona koyuyor). Artık yalnızca yeni karakterler, gerekirse. Hata ayıklama: defaults write com.kemal.yazi yaziDebug -bool true → .yazi/debug.jsonl

## Beyin fırtınası (12 Kasım, 4 Fable ajanı) — kullanıcı henüz seçmedi
Öncelik önerisi (hepsi küçük, tokensiz):
- Yarın için tek satır + Eşik: çıkışta "yarın nereden devam edeceksin?" (boş Enter geçerli), açılışta bismillah belirir, altında o satır/dünkü yarım cümle
- Dokunma sözlüğü: fn+Z ile geri alınan from→to çiftleri .yazi/dokunma.json, check() forward'dan süzülür
- Yerel not kısaltmaları: ⟦x⟧ son kelimeyi, ⟦xx⟧ son cümleyi sil, ⟦p⟧ paragraf, ⟦?⟧ "buraya dön" işareti — Claude'a gitmez
- Dinî kalıplar + şapka: Selamün aleyküm, inşallah, elhamdülillah… korunan liste; hazır kural paketi /sav /ra /cc
- İskelet (fn+O): paragraf ilk cümleleri + uzunluk çubuğu kartta (ters taslak)
- Akıllı tur eşiği: periyodik tur ancak ~400+ yeni karakter ya da paragraf sonu birikince
Orta: Okur Gözü/tashih modu (fn+R, salt okunur, başka font, not bırakma; fn+I orada "editörün sorusu"),
  sesli okuma (AVSpeechSynthesizer tr, cümle pastel belirir), yankı haritası (tekrar eden kökler), kesikler defteri,
  şaryo/satır sonu zili (daktilo), yaprak (250 kelimelik sayfa hissi), Temmet/ketebe bitiş satırı (hicri tarih),
  bitirme hattı (tohum→müsvedde→dinleniyor→tashih→bitti), kişisel düzeltme belleği (tokeni zamanla azaltır),
  mürekkep izi (günlük suluboya leke, seri sayacı YOK), ilham önbelleği.
Büyük/joker: vakit ışığı (tema güneşe/vakte göre kayar), vakit çizgisi, meşk (telifsiz usta cümlesi üzerinden yazma),
  hafızadan yeniden yazma, akraba paragraflar (NLContextualEmbedding), Türkçe dikte, haftalık mektup (Opus).
Sağlık uyarıları: seri sayacı yok; fren/ritüeller hiç zorunlu olmasın; yankı/mektup seyrek kalsın, değerlendirme dili yok.

## Ajanların bulduğu riskler (doğrulandı/olası)
- check(): bölge 12000'de kırpılıyor ama baseline tüm metne ilerliyor → büyük yapıştırmanın kalanı hiç düzeltilmez
- Şüpheli yanıtta bölge bir daha denenmiyor (baseline ilerliyor)
- Açılışta baseline = dosya: çökme/çıkış zaman aşımında düzeltilmemiş kısım "bakılmış" sayılır (.yazi'de baseline saklanmalı)
- Diff.hunks LCS ana iş parçacığında, O(n·m) bellek; büyük bölgede takılma (önek/sonek kırp ya da arka plan)

## Okuma özellikleri (12 Kasım, v0.3 dalı) — derlendi, kurulmadı, kullanıcı denemedi
- Kod: Sources/Yazi/Reading.swift (arayüz), ReadingLogic.swift (saf mantık; sınama: scripts/okuma_test.swift).
- fn+O İskelet: paragraf ilk cümleleri + kelime sayısı çubuğu, kaydırılabilir kart; tıkla → oraya yumuşak kayış
  (daktiloda imleç yerinde kalır). fn+O/Esc kapatır.
- fn+R Okur Gözü: salt okunur, karşıt yazı tipi (tırnaklı↔tırnaksız), 90pt dar sütun, solup belirerek geçiş.
  Tıkla/seç + ⌫ → oraya ⟦ not, ⌫ kapatır (boşsa geri alınır); notlar fn+S'de processNotes ile işlenir.
  Açık not varken periyodik tur bekler. fn+I burada "editörün sorusu" (Claude.editorPrompt, Opus). Daktilo ile birbirini kapatır.
- Yankı: Okur Gözü'nde ~300 karakter içinde kökü (ilk 5 harf, Türkçe sadeleştirme, durak kelimeler hariç) tekrar
  eden kelimelerin altı soluk lavanta çizgi (geçici nitelik).
- fn+B sesli okuma: tr-TR en iyi ses, imlecin paragrafından (daktiloda/sondaysa baştan); okunan cümle adaçayı zeminle
  belirip söner; boşluk duraklatır, fn+B/Esc durdurur.
- Kesikler: daktilo dışında ≥80 karakterlik silme/değiştirme → .yazi/kesikler/<yazı>.txt; Yazı → Kesikler Defteri
  kartında tıkla → panoya.
- İlham önbelleği: imleç çevresi son ilhamdan beri <200 karakter değiştiyse aynı ilham (.yazi/ilham_onbellek.json);
  editörün sorusu için de aynı kural (tüm metne bakar).
