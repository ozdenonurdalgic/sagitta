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

## Düzeltme hattı eklentileri (12 Kasım, v0.3 — derlendi, henüz kurulmadı/denenmedi)
Hepsi Yazı → Özellikler'den kapatılabilir; kapalıyken eskisi gibi.
- Dokunma sözlüğü (Touch.swift): fn+Z bir *düzeltme* grubunu geri alınca from→to çiftleri .yazi/dokunma.json'a;
  check() bu çiftleri uygulamaz (birebir, büyük/küçük harf dahil). Not düzenlemeleri öğrenilmez (DocSession.lastBatchKind).
  Yazı → Dokunma sözlüğü menüsünde liste, tıkla-sil.
- Hızlı notlar (QuickNotes.swift, EditorExtras.swift): ⟦x⟧ son kelime, ⟦xx⟧ son cümle, ⟦p⟧ paragraf — Claude'a gitmeden
  applyChanges ile; fn+Z silineni geri getirir, notu getirmez. ⟦?⟧ kalıcı "buraya dön" işareti: küçük lavanta, düzeltme
  turunu bekletmez, Claude'a gitmez (gönderirken çıkarılır, dönüşte QuickNotes.reinsert ile yerine konur).
- Dinî kalıplar (Phrases.swift): selamün aleyküm, inşallah, maşallah… + /sav /ra /cc /as; yerelde, ilk harf büyüklüğü
  korunur; Claude'un yanıtına da uygulanır. Kurallar menüsünde "Hazır kalıplar" (silinmez). Prompta şapka satırı.
- Akıllı tur (Diff.roundDue): periyodik tur ancak ≥400 karakter / paragraf sonu / 20 dk bekleme. fn+S, yazı değişimi, çıkış beklemez.
- Hatalar düzeltildi: 12000 kırpma artık cümle sonunda ve kalanı bekliyor; şüpheli yanıtta bölge bir kez daha deneniyor;
  baseline .yazi/baselines/<ad> içinde saklanıyor (açılışta oradan); Diff.hunks ortak baş/sonu kırpıyor, tablo 2M hücreyi
  aşarsa cümle düzeyine iniyor (küçük girdilerde sonuç birebir aynı). Not düzenlemelerinde fn+Z bağlamı da düzeldi
  (Diff.inverse(keeping:)).
- Testler: Sources dışında, swiftc ile Diff+Notes+QuickNotes+Phrases derlenip denendi (hepsi geçti).
## Ritüel ve atmosfer (12 Kasım, v0.3) — yazıldı, derlendi; henüz kurulmadı/denenmedi
Hepsi tokensiz, Yazı → Özellikler'den tek tek kapanır. Kod: Ritual.swift (+ Takvim.swift saf hesaplar, Zil.swift, Murekkep.swift).
- Yarın satırı: çıkışta (bu oturumda yazıldıysa, pencere görünür ve öndeyse) "Yarın nereden devam edeceksin?";
  Enter kaydeder (boş = geç), Esc geçer, 20 sn dokunulmazsa kendisi geçer. → .yazi/yarin.json
- Eşik: açılışta metin görünmez, bismillah belirir, altında son 4 günün "yarın" satırı ya da yarım kalan son cümle;
  ilk tuş/tık ya da 8 sn sonra çekilir (tuş yutulmaz). Boş yazıda yok.
- Temmet: Yazı → Yazıyı Bitir. Sona "Temmet · 12 Kasım 2026 · 2 Cemaziyelahir 1448 · 1.234 kelime" (soluk, italik, ortada);
  Claude'un düzeltme bölgesinden ve not değişikliklerinden çıkarılır. Commit "temmet", .yazi/durum.json, kenar çubuğunda ✓.
- Daktilo zili/şaryo: yalnızca daktiloda; ses yerelde sentezlenir, tuş sesi düzeyine uyar, "Kapalı"da susar.
- Yaprak: daktiloda 250 kelimede bir kâğıt kayar, eski yazı hafif söner (geçici nitelik), köşede "3. yaprak".
- Vakit ışığı: kâğıt/kenar rengine en çok %8 ton (seher lavanta → kuşluk şeftali → öğle nötr → ikindi saman →
  akşam gül → yatsı/gece menekşe). Konum: defaults "enlem"/"boylam", yoksa İstanbul. Koyu temada yok.
- Mürekkep izi: kenar çubuğu altında son 21 günün suluboya lekeleri (git günlüğünden eklenen harf, arka planda);
  sayı ve seri yok, bugünkü leke yazarken yavaşça nefes alır.

## Kullanıcının yapması gereken
- Kestirmeler kuruldu ve test edildi (12 Kasım). İsimler NFD kaydedildi; Focus.swift iki biçimi de dener.
  ve "Yazı Odak Kapat" (→ Kapat). Rahatsız Etme'de izin verilen kişi/uygulama olmasın,
  "tekrarlanan aramalara izin ver" kapalı olsun.

## Sonra (kenarda duranlar)
- YAZARLIK GELENEĞİ (kullanıcı, 13 Kasım — aklımızda): Docs/tasarim/yazarlik-gelenegi.md. Fikirler: koşu modu, "evet, ve" ilhamı,
  diyalog modu, "önce yaz, sonra oku" anlatımı, tanıtımda Goldberg/TK/doğaçlama kökleri; dilde "geri dönmek sonra".
- STEREOGRAM — İKİSİ DE YAPILDI (13 Kasım, kullanıcı ikisini deneyip birini seçecek; KURULDU 13 Kasım, çeviriyle birlikte; seçim bekleniyor):
  (1) Zemin "Derinlik" (Zemin.derinlik, ZeminCizim.swift): ortada yan yana iki pencere, şaşı bakış çifti; yakın parçacık
      solda sola, sağda sağa kayar; üstte hizalama noktaları; metin düz. (2) Görünüm → Mola: Derinlik Kartı…
      (MolaKarti.swift + Otostereogram.swift): Sagitta oku derinlik haritası, pastel 2×2 benek deseni, paralel/şaşı
      seçimi ("molaSasi"), Yeni desen; 84 pt desen aralığı. Çeviriler parts/D.*.json. Kılavuz ×3 güncellendi.
      DÜZELTME (kullanıcı anlamadı: pencereler yazının arkasında kalıyordu): 30 sn dokunulmazsa yazı %94 söner,
      pencereler+noktalar öne çıkar, ipucu satırı; ilk tuş/tık/kaydırmada geri (Zemin.swift bakisAni). Kullanıcı "tam ekran olmalı" dedi → bakış anında iki pencere
      büyüyüp bütün alanı iki yarıya böler (odak ile ara değer). KURULMADI.
      Seçimden sonra: kaybedeni kaldır ya da ikisini de tut (kullanıcıya sor).
- 3D METİN / OKUMA ANI: YAPILDI (mac, 14 Kasım) → fn 3 · Derin Okuma (DerinOkuma.swift, DerinOkumaMantik.swift,
  sınama scripts/test/derin_test.swift). Yan yana iki sütun; şu anki cümle önde, eski paragraflar geride, notlar ayrı katman,
  Claude'un düzelttiği kelime sıçrar. Özellikler → "Derin okuma kendiliğinden" (30 sn; Derinlik zemininin bakış anının yerine).
  Kullanıcı kurdu (14 Kasım): "istediğim gibi olmadı, bu hâliyle bırakalım" — DURDURULDU, kendiliğinden geri açma. Windows'a taşındı (derin.ts, tests/derin.test.ts; DOM: span left + CSS değişkenleri). Eski not:
  Yöntem: yan yana çift (cross-eye) — aynı metin iki kopya, kelime/satır başına yatay kaydırma (Magic Eye içinde yazı okunmaz).
  Derinlik anlamla: şu anki cümle en önde, eski paragraflar geride, ⟦notlar⟧ ayrı katman, Claude'un düzelttiği kelime bir an öne çıkıp oturur.
  Sınırlar: şaşı bakarken yazmak zor, sütun daralır. Öneri: yazarken düz; 3D ayrı bir "okuma anı" (30 sn dokunmayınca ya da
  kısayolla son paragraflar tam ekranda çift olarak), tuşla dönüş; Okur Gözü'ne seçenek. Başlangıç: Derinlik zemininin bakış anı.
- WINDOWS SÜRÜMÜ (14 Kasım: ÇEKİRDEK BİTTİ, windows/ klasörü). Tauri 2 + TS + CodeMirror 6; arkadaş Windows 11'de
  Claude Code yardımıyla derleyecek: windows/WINDOWS_DERLEME.md (adım adım), windows/CLAUDE.md (harita, kurallar).
  GitHub: özel depo ozdenonurdalgic/sagitta; .github/workflows/windows.yml her gönderimde NSIS .exe + .msi üretir
  (Actions → Artifacts). Taşınan: düzeltme hattı, notlar/hızlı notlar, kurallar, dokunma, kalıplar/Dinî paket, ilham,
  İleri mod, temalar/yazı tipleri, ayarlar, sihirbaz, tur, belgeler (TR/EN/AZ). Kısayollar: sol Alt+harf (AltGr hariç),
  isteğe bağlı Ctrl+Shift. Eşdeğerlik: tests/esdeger/calistir.sh (mac'te) 610 vaka 0 fark; `npm run denetle`.
  15 Kasım "windowsu tamamla": SIRAYLA taşınıyor. BİTTİ: Okur Gözü/iskelet/sesli okuma/yankı/kesikler (90dcb54), ritüeller+tuş sesleri (6f89e36).
  Zeminler (17 tür, Derinlik bakış anı, Mola kartı, Ayarlar önizlemeleri) bitti.
  Müzik (Tidal yorumlayıcısı, üretici, sentez, Çalan Kod, kendi kodun; mac ile 0 fark: windows/tests/esdeger/muzik) bitti.
  Dışa aktarma (.txt/.md/PDF yazdırma penceresiyle, Ctrl+Shift+E, Ctrl+P) bitti. Belgeler ×3 (yeni bölümler, kısayollar,
  gizlilik: editörün sorusu + müzik duygusu), sihirbaz (Görünüm'e tuş sesi), tur (fn O/R/B adımları), CLAUDE.md haritası bitti.
  BİLEREK YOK: yerel Apple modeli; Odak kısayolu (Windows 11 tam ekranda bildirimleri kendisi susturuyor, kılavuzda).
  WINDOWS TAMAM. Henüz gerçek Windows'ta çalıştırma yok: ilk geri bildirim arkadaştan / Actions çıktısından gelecek.
  LISANS: windows/belgeler/*LISANS.md'de "Apple Mac bilgisayarlar" → "Mac ya da Windows bilgisayarlar" (avukata sor).
- AKADEMİK MOD (kullanıcı istedi, 12 Kasım): denklemler dahil. Öneri: metinde LaTeX `$...$` (dosya düz .txt kalır),
  imleç dışındayken SwiftMath gibi yerel kütüphaneyle dizilmiş gösterim, içine girince kaynak; Claude düzeltme/not
  işleme `$...$` içine dokunmasın. Ara çözüm: Unicode semboller + kural kısayolları (/int → ∫, /pi → π).
  Not: şu an düzeltme promptunda "matematiğe dokunma" kuralı yok.
- Yerel AI / bulut kararı (3), görsel ilerleme: bahçe/çiçek (4)
- "Dünkü yarım cümle" açılışı, "8 ay önce şunu yazmıştın", günün cümlesi
- Fren mekanizmaları (90 dk kapanış ritüeli, dinlenme günü)
- Ölçüm: birkaç gün sonra kullanim.jsonl'den gerçek token maliyeti

## Bilinen notlar
- "selamin aleykum" → "Selamın aleyküm" yaptı (doğrusu "Selamün aleyküm"); gerekirse prompta örnek
- fn+harf kısayolları yerel event monitörüyle yakalanıyor; sistemin Globe kısayollarıyla çakışmıyor (S/I/Z/T)
- 'Şüpheli yanıt' kontrolü artık Türkçe karakterleri sayıp reddetmiyor (fold ile karşılaştırma)
- Görünüm menüsü (12 Kasım): 7 pastel tema + Otomatik (renk örnekli), 12 yazı tipi (kendi fontuyla listelenir),
  ⌘+ / ⌘- / ⌘0 boyut; seçimler UserDefaults'ta, geçişler CATransition fade ile
- Görünüm/ses genişlemesi (12 Kasım, derlendi, kurulmadı): 18 palet (13 açık + 5 koyu, "Berrak" yüksek karşıtlık;
  scripts/check_contrast.py), Otomatik çifti "otomatikAcik"/"otomatikKoyu"; 13 OFL yazı tipi Resources/Fonts
  (Fonts.swift süreç içi kaydeder, FONTS.md), bismillah yazı tipi "bismillahYaziTipi" (Divani Mushaf / Amiri);
  13 tuş sesi paketi (10 Mechvibes + scripts/synth_sounds.py ile daktilo/keçe/damla), kategoriler, SOUNDS.md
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
(Aşağıdaki dördü v0.3'te düzeltildi.)
- check(): bölge 12000'de kırpılıyor ama baseline tüm metne ilerliyor → büyük yapıştırmanın kalanı hiç düzeltilmez
- Şüpheli yanıtta bölge bir daha denenmiyor (baseline ilerliyor)
- Açılışta baseline = dosya: çökme/çıkış zaman aşımında düzeltilmemiş kısım "bakılmış" sayılır (.yazi'de baseline saklanmalı)
- Diff.hunks LCS ana iş parçacığında, O(n·m) bellek; büyük bölgede takılma (önek/sonek kırp ya da arka plan)

## v0.3 yapım (12 Kasım) — kullanıcı "hepsini yap, açılıp kapanabilir olsun" dedi
- Altyapı (main, commit 6da025d): ~/Yazi artık git deposu; Features.swift (Yazı → Özellikler, hepsi varsayılan açık),
  Reading.swift / Ritual.swift taslakları, fn+O/R/B kısayolları, daktiloda yapıştırma + sürükle-bırak kapalı.
- 3 ajan ayrı worktree'lerde: (1) düzeltme hattı + 4 hata, (2) okuma: iskelet/okur gözü/yankı/sesli okuma/kesikler/ilham önbelleği,
  (3) ritüel: yarın satırı/eşik/temmet/zil/yaprak/vakit ışığı/mürekkep izi. Sonra birleştir, derle, kullanıcıya kurulum için sor.
- DURUM: üçü birleşti (main 2382686), derleme + üç test paketi geçti, build/ hazır. KURULDU (12 Kasım, kullanıcı kurdu); kurulum
  (`! cd ~/Yazi && ./build.sh --install`; sınıflandırıcı /Applications silmeyi engelliyor). Hiçbir özellik ekranda denenmedi.
  Testler: scripts/test/ritual_test.swift (+Takvim.swift), scripts/okuma_test.swift (+ReadingLogic.swift), main.swift adıyla derle.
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

## v1.0 "satılabilir" turu (12 Kasım) — 3 ajan worktree'de
- (A) menüler + Ayarlar (⌘,) + Hakkında + Info.plist 1.0 + scripts/package_dmg.sh
- (B) kurulum sihirbazı + lisans (EULA TR/EN) + tanıtım turu + Kılavuz (Docs/, Resources/Docs)
- (C) OFL yazı tipleri (Resources/Fonts) + ~16 tema + yeni tuş sesi paketleri; build.sh
- Birleştirirken: [Geliştirici Adı] yer tutucularını doldur → Hakkında/teşekkür: "Claude ve Özden Onur Dalgıç";
  telif sahibi ve lisans veren (EULA, © satırı): "Özden Onur Dalgıç". Kullanıcı onayladı: Claude taraf değil, kredi için anılıyor.
  [E-posta] yer tutucusu kalsın (kullanıcı vermedi). build.sh'e Resources/Docs kopyalama satırı ekle.
- ZEMİN UYGULANDI (dal worktree-agent-afcd25ea46b7b0b51, main'e birleştirilmeyi bekliyor): Zemin.swift (ZeminView, ayarlar),
  ZeminCizim.swift (16 zeminin CoreGraphics çizimi, başsız ölçülebilir). Görünüm → Zemin menüsü; Ayarlar → Görünüm'de
  önizlemeli seçim + Yoğunluk/Hız. Varsayılan Bulut. Ölçüm (1400×900): kare başı 0,1–2,5 ms. Uygulamada henüz görülmedi.
- (eski not) ZEMİN — kullanıcı istedi. Önizleme: https://claude.ai/artifact/RJbovZhBYRcxynicRFws61
  (kaynak: scratchpad zemin/zemin.html). Görünüm → Zemin: Kapalı / Bulut (varsayılan) / Kabaran dalga (yazdıkça kabarır) /
  Ebru / Su yüzeyi (her tuşta halka) / İpek / Yaprak gölgesi / Mürekkep damlası (yazınca damlar) / Kum / Gece göğü /
  Kuzey ışığı / Samanyolu (çapraz sütlü kuşak, arasıra parlayan yıldız) / Çini (8 köşeli yıldız deseni, ışık dalgası) / Yağmurlu cam / Ateşböcekleri / Kar / Mum ışığı — 16 zemin, önizlemede hepsi; aynı anda tek zemin; Ayarlar Görünüm'de yoğunluk; pencere arka plandayken dur,
  hareketi azalt'ta neredeyse durağan, Okur Gözü'nde daha soluk. Yerel, tokensiz (Core Animation / düşük çözünürlüklü çizim).

## DEVAM NOTU (limit dolmak üzereyken yazıldı, 12 Kasım)
- v1.0 ajanları çalışıyordu: worktree'ler ~/Yazi/.claude/worktrees/agent-* (dallar worktree-agent-*). Yarıda kaldılarsa
  işleri o klasörlerde (commit edilmemiş olabilir): `git -C <worktree> status` ile bak, bitmişse commit et, main'e birleştir.
  A: menüler/Ayarlar/Hakkında/package_dmg.sh · B: kurulum sihirbazı/lisans/tur/Kılavuz (build.sh'e Resources/Docs kopyası ekle)
  · C: OFL yazı tipleri, ~16 tema, yeni tuş sesleri.
- Birleştirmede dikkat: iki ajan da FlippedView tanımlamış olabilir (çift tanım) → birini bırak. Yer tutucular: Hakkında
  "Claude ve Özden Onur Dalgıç"; © ve EULA lisans veren "Özden Onur Dalgıç"; [E-posta] kalsın.
- Sonra: 16 zemini uygulamaya ekle (önizleme: https://claude.ai/artifact/RJbovZhBYRcxynicRFws61, kaynak
  /private/tmp/claude-501/-Users-kemal/bc9b3f4a-8706-423e-ac0c-5e81a48aec58/scratchpad/zemin/zemin.html — geçici klasör,
  kaybolursa artifact'ı Artifact read ile oku). Kullanıcı istedi: bitince uygulamaya ekle.
- Kurulum: kullanıcı `! cd ~/Yazi && ./build.sh --install` ile kendisi kurar.
- Zemin önizlemesinin kalıcı kopyası: Docs/tasarim/zemin-onizleme.html
- C (tipler/temalar/sesler) main'e birleşti; A ve B hâlâ worktree'lerde (yarıda kalmış olabilir).

## v1.0 DURUM (12 Kasım, limit sonrası tamamlandı)
- Dört parça + zeminler main'de (9ab6ea8): menüler/Ayarlar/Hakkında/Dışa aktar/package_dmg.sh · kurulum sihirbazı/lisans/
  tanıtım turu/Kılavuz/Docs · 13 OFL yazı tipi + Amiri, 18 tema, 13 tuş sesi · 16 zemin (Zemin.swift, ZeminCizim.swift).
- Geliştirici adı yerleştirildi; [E-posta], [Şehir] boş; lisans avukata gösterilmeli. build/ 17 MB. Worktree'ler temizlendi.
- KURULDU (12 Kasım, kullanıcı kurdu). İlk açılışta kurulum sihirbazı çıkar (kurulumTamam yok).
- Hiçbiri ekranda denenmedi → kullanıcı denemesinden gelecek geri bildirimleri bekle. Ayar noktaları: zemin boyutları
  ZeminCizici içindeki D/unit/countScale; açık temada gece göğü/ateşböceği çok soluk (bilinçli).

## v1.1 turu (12 Kasım) — kullanıcı isteği
- YÖN: sadelik ve yazı ön planda. "İngilizce klavye" vurgusu HİÇBİR YERDE olmasın (kullanıcının kendi kısıtıydı);
  ürünün vaadi: yazarken yazım hatalarını sessizce düzelten uygulama (eksik Türkçe harfler de sıradan hata gibi).
- Yapıldı: daktilo zili varsayılan kapalı; "Her tuşta aynı ses" (bırakma sesi yok, varsayılan açık). Kuruldu (kullanıcı).
- Çalışıyor (Fable): 2 hata avı (düzeltme hattı / arayüz), 1 ürün incelemesi (sadelik + İngilizce klavye envanteri),
  1 müzik motoru (worktree): TidalCycles benzeri desen motoru, kaliteli lisanslı örnekler + zengin sentez, otomatik mod
  (yazma hızı + son dakikanın duygusu, yerel sözlükle; isteğe bağlı Claude haiku), fn+M, varsayılan kapalı.
- Sonra: raporlara göre düzeltme + sadeleştirme ajanları, birleştir, kullanıcıya kurulum.
- 12 Kasım: haftalık limit %95 → kullanıcı isteğiyle 2 hata avı + ürün incelemesi DURDURULDU (rapor yok). Yalnızca müzik
  motoru sürüyor. Limit yenilenince: hata avı + sadeleştirme + "İngilizce klavye" ifadelerini kaldırma (Claude.swift
  promptları, Docs/KILAVUZ, Onboarding, Tutorial, README, SURUM_NOTLARI) yeniden yapılacak.
- MÜZİK: kullanıcı isteğiyle DURDURULDU (12 Kasım). Ajan henüz örnek/lisans araştırmasındaydı, dosya yazmamıştı;
  worktree boş olduğu için kendiliğinden silindi → kaybolan kod yok. Limit yenilenince müzik ajanını aynı talimatla
  sıfırdan başlat (istek: TidalCycles benzeri desen motoru, kaliteli lisanslı örnekler, otomatik mod: yazma hızı +
  son dakikanın duygusu, fn+M, varsayılan kapalı; ara commit + Resources/Muzik/DURUM.md).

## v1.1 kalan işler (13 Kasım, ana oturum)
- YAPILDI (bbb779a): "İngilizce klavye" ifadeleri kaldırıldı (Claude.swift 4 prompt, Onboarding, Tutorial, README, KILAVUZ ×2).
- YAPILDI hata avı (derlendi, KURULMADI): UTF-8 olmayan .txt boş açılıp geçişte üstüne yazılıyordu (Store.read kodlama
  dener; DocSession.lastSaved ile değişmeyen yazı yeniden yazılmaz → bakılan yazı listede üste çıkmaz) · aynı saniyede yeni
  yazı çakışması ("ad (2).txt") · claude erken çıkınca SIGPIPE çökmesi (SIG_IGN + try write(contentsOf:)) · geçiş
  sürerken A→B→A tıklanınca B'de kalıyordu (shownURL). Diff/Notes'ta hata bulunmadı.
- YAPILDI sadelik (6a9f239, KURULMADI): ritüeller (eşik/yarın/temmet), görsel süsler (vakit ışığı/mürekkep izi/yaprak),
  okuma araçları (iskelet/sesli okuma/yankı/kesikler) varsayılan kapalı; açık: düzeltme hattı + Okur Gözü. Turda kapalı
  özelliklerin adımları atlanır; KILAVUZ güncellendi. Elle değiştirilmiş ayarlar korunur (UserDefaults "ozellik.*").
- YENİ İSTEK (13 Kasım): Azerice + İngilizce arayüz, ajanlarla. Kapsam: ~750 arayüz metni (Swift'te düz Türkçe,
  yerelleştirme altyapısı yok), ~5900 kelime belge (KILAVUZ, LISANS, SURUM_NOTLARI…), Claude promptları (dile göre:
  Azerice düzeltme ə/ğ/ı/ö/ş/ü/ç; İngilizce yazım), bismillah/dinî kalıplar dile göre. Plan kullanıcıya sunuldu, onay bekliyor.

## SAGITTA TURU (13 Kasım, onaylı plan: Docs/tasarim/plan-sagitta.md)
- Ad Yazı → Sagitta (Latince "ok", entropinin oku), İleri mod (eski daktilo, varsayılan açık), Paketler (Dinî paket:
  sihirbazda sorulur, boş gelir; eski kurulumda açık). Sıra: 1 paket → 2 İleri mod → 3 ad/logo. Sonra çeviri (AZ/EN, ajanlar).
- FELSEFE (kullanıcı, 13 Kasım — ürün bununla yayılacak): geriye bakmak yok, yalnızca ileri yönlü bir akış, hayat gibi.
  Hatalar o an değil, ileride düzeltilir; akışta (flow) çalışmaya uygun. Arkanı sürekli toparlayan biri var (Claude).
  Tanıtım turu bunu GÖSTERMELİ; hoş geldin, KILAVUZ, README, Hakkında da bu dille. Entropinin oku → Sagitta.
- DURUM: 1 (Paketler) BİTTİ: Paketler.swift, Ayarlar→Özellikler'in başında + menü, sihirbazda 'paketler' adımı, newDocument/Tutorial/Phrases/Temmet ('Son · ', hicrisiz) bağlı, KILAVUZ. 
  2 (İleri mod) KOD BİTTİ: 'daktilo' varsayılan true, görünen adlar İleri mod/serbest mod, tur felsefeyle yeniden kuruldu
  (Geriye bakma → Arkanı toparlayan biri → fn Z → ⌫ geri götürmez → Not da arkada hallolur → fn D serbest → Akışa dön → fn I …).
  Belgelerdeki 'daktilo' 3. adımdaki belge yeniden yazımında. 
  3 (Sagitta) BİTTİ: com.kemal.sagitta, build/Sagitta.app, ikili 'Sagitta', ok logosu (Resources/icon.swift → Sagitta.icns),
  eski ayarlar main.swift eskiAyarlariTasi() ile bir kez taşınır, eski 'Yazı Odak' kestirmeleri Focus.legacy ile çalışır.
  Belgeler: KILAVUZ'a 'Felsefe: yalnızca ileri', README, SURUM_NOTLARI 1.1, Hakkında 'Yalnızca ileri.'.
  Okur Gözü'nden çıkınca İleri moda dönülür (ReadingState.ileriOnce). KURULDU (13 Kasım, kullanıcı kurdu), ekranda denenmedi.
  Kaynak klasör ~/Yazi, hedef adı Yazi, Sources/Yazi, ~/Yazilar ve .yazi/ BİLEREK aynı kaldı.
  SONRAKİ: çeviri turu (AZ/EN, arayüz dili ≠ yazı dili, ajanlarla).

## ÇEVİRİ TURU (13 Kasım, kullanıcı başlattı)
- Altyapı (993e835, ana oturum): Dil.swift (arayüz dili = açılışta, yazı dili = anlık), L("Türkçe")/L("%@…", x),
  Resources/Lang/{az,en}.json (anahtar Türkçe metin), Docs/<dil>/ önce aranır, Claude.*Prompt(Dil) kancaları (AZ/EN şimdilik TR),
  Phrases.active yalnız TR, Ayarlar → Genel → Dil. Sözlük: Resources/Lang/SOZLUK.md. Denetim: scripts/lang_check.py.
- 3 ajan (worktree, dallar worktree-agent-*): A = Settings/main/Editor/EditorExtras/Export/About/Features/Paketler/Focus/Store;
  B = Onboarding/Tutorial/Reading/Ritual/Takvim/Murekkep/Zemin*/Theme/KeySound/Muzik*/Pastel/Tween/Fonts/Zil/Rules/Touch/
  QuickNotes/Notes/ReadingLogic/Markdown; C = belgeler (Resources/Docs/en, az) + Help.swift + Claude AZ/EN promptları.
  Her ajan çevirilerini Resources/Lang/parts/<A|B|C>.<az|en>.json'a yazar; birleştirme ana oturumda.
- AJANLAR BAŞLATILDI (13 Kasım). A BİRLEŞTİ (f5ab4d9, 306 metin). C BİRLEŞTİ (ff0de88: Docs/en, Docs/az, Help, AZ/EN promptlar). Yarıda kalırlarsa: `git worktree list`, her worktree'de `git status`/`git log`, bitmişse commit et.
- BİTTİ (13 Kasım): A+B+C birleşti, parts → Resources/Lang/{en,az}.json (664 metin, lang_check 0 eksik), derleme temiz,
  ritual/okuma/muzik testleri ajanlarda geçti. Çakışmalar elle çözüldü (lisans reddinde "Kapat" → "Sagitta'dan Çık").
  Görünen ad / saklanan anahtar ayrımı: Theme.gorunenAd, FontKind.ad, KeySound.duzeyAdi/duyguAdi (Muzik* L() çağırmaz: testler).
  Tur cümlesi yazı diline göre (TanitimTuru.hataliCumle). Sesli okuma yazı dilinin sesini seçer (az → tr sesi).
  EKRANDA DENENMEDİ. Deneme: Ayarlar → Genel → Dil → English/Azərbaycanca, yeniden başlat.
  Not: yeni çeviri eklerken parts/*.json düzenle ve birleştirme betiğini (yukarıdaki python) yeniden çalıştır, ya da doğrudan en/az.json.

## MÜZİK — yeniden yapıldı (12 Kasım, ana oturum devraldı, Fable kullanılmadı)
- main'de, derlendi, testler geçti; KURULDU (12 Kasım, kullanıcı kurdu), henüz dinlenmedi. Ayrıntı: Resources/Muzik/DURUM.md.
- fn M aç/kapat (varsayılan kapalı), Yazı → Müzik: Otomatik / 5 ruh hâli, ses düzeyi, yağmur, "Duyguyu Claude seçsin".
- Örnekler yerine tam sentez seçildi (lisans/boyut yok). Kullanıcı gerçek piyano örneği isterse DURUM.md'deki yol.
- Kurulum: kullanıcı `! cd ~/Yazi && ./build.sh --install`.
- MÜZİK v2 BİTTİ (13 Kasım): Tidal yorumlayıcı + canlı kodlayıcı + yerel model (FoundationModels) + Çalan Kod
  penceresi + kendi kodun (.yazi/muzik.tidal). Derlendi, testler geçti; KURULDU (13 Kasım, kullanıcı kurdu), henüz dinlenmedi. Ayrıntı: Resources/Muzik/DURUM.md.
