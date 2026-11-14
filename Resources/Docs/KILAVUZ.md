# Sagitta Kılavuzu

Sagitta, Türkçe yazanlar için sakin bir yazı masası. Adı Latincede “ok” demek: fizikçilerin entropinin okuna verdiği ad. Ok yalnızca ileri gider; Sagitta'da yazı da öyle.

## Felsefe: yalnızca ileri

- **Geriye bakmak yok.** Yazı, hayat gibi, ileri akar. Sagitta İleri modda açılır: imleç hep sondadır, silmek yoktur.
- **Hatalar o an değil, sonra düzelir.** Yanlış bir harf için durmazsın; akış bozulmaz. Bir şeyi değiştirmek istersen geri dönmezsin, bir not bırakıp yoluna devam edersin.
- **Arkanı toparlayan biri var.** Sen ileri yürürken Claude arkanda sessizce toparlar: yazım hatalarını, eksik harfleri düzeltir, notlarını yerine işler. Değişiklik yumuşakça söner ve belirir; dikkatini çalmaz.
- **Senin yerine yazmaz.** Cümleni tamamlamaz, metin önermez. İstersen bir soru sorar, sonra kenara çekilir.
- **Gerçekten geri dönmen gerekirse** fn D serbest moda geçer; işin bitince yine fn D ile akışa dönersin.

> Kısayolların hepsi fn tuşuyla çalışır: fn'i basılı tut, harfe bas.

## Başlarken

**Gerekenler:** macOS 14 ya da sonrası. Düzeltme ve ilham için bu Mac'e kurulmuş, oturumu açık [Claude Code](https://claude.com/claude-code) ve kendi Claude aboneliğin. Claude Code olmadan da yazabilirsin; o zaman düzeltme ve ilham çalışmaz, köşede kısa bir durum yazısı görürsün.

**İlk açılış:** Sagitta bir kurulum sihirbazıyla açılır: lisans sözleşmesi, Claude Code bağlantısı, gizlilik, odak, görünüm, paketler ve klavye. Sihirbaza her zaman Yardım → [Kurulum Sihirbazı](yazi:KURULUM) ile dönebilirsin.

**Claude Code'u kurmak:** Terminal'i aç ve şunu çalıştır:

```
curl -fsSL https://claude.ai/install.sh | bash
```

Sonra Terminal'de `claude` yaz ve Claude hesabınla giriş yap. Sagitta, Claude Code'u `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin` ya da `~/.claude/local` içinde arar. Sagitta açıkken kurduysan Sagitta'yı bir kez kapatıp aç.

**Tanıtım turu:** Yardım → [Tanıtım Turu](yazi:TUR) seni bir deneme yazısında adım adım gezdirir. Gerçek yazılarına dokunmaz; sonunda istersen deneme yazısı silinir.

## Yazmak

- Bütün yazılar tek bir klasörde durur: ev klasöründeki **Yazilar**. Her yazı düz bir `.txt` dosyasıdır; başka bir uygulamayla da açabilirsin.
- **⌘N** yeni yazı açar. Dinî paket açıksa her yeni yazı bismillah ile başlar; Claude o satıra hiç dokunmaz.
- Soldaki kenar çubuğunda yazıların en son değiştirilen başta listelenir; başlık, yazının ilk satırıdır. **⌃⌘S** kenar çubuğunu açar, kapatır.
- Yazdıkça kendiliğinden kaydedilir. Klasör aynı zamanda bir git deposudur: her düzeltme turu ve önemli an sessizce kayda geçer, eski hâllere her zaman dönülebilir.
- Sagitta değiştirirken eski metin yavaşça söner, yenisi belirir; imleç kaldığın yerde bekler.
- Yapıştırılan metin her zaman düz metin olur; yazı hep aynı görünür.
- **⌘F** yazının içinde arar.

## Claude ile düzeltme

Sagitta, git gibi çalışır: her yazının “son bakılan hâli” vardır. Düzeltme zamanı gelince yalnızca o zamandan beri yeni yazılan kısım Claude'a gider.

- **Kendiliğinden:** beş dakikada bir, yeterince yeni metin birikmişse (Akıllı tur açıksa: yaklaşık 400 karakter, bir paragraf sonu ya da 20 dakika bekleme).
- **fn S:** hemen düzelt ve kaydet. Sagitta değiştirirken ve çıkarken de düzeltilir.
- Yarım kalan son cümle bir sonraki tura bekler; fn S ve çıkışta o da düzeltilir.
- Düzeltme görünür ama sessizdir: yanlış kelime söner, doğrusu adaçayı renginde belirir ve yavaşça mürekkebe döner. O arada sen o kelimeyi değiştirdiysen Sagitta ona dokunmaz.
- Claude yalnızca yazım hatalarını (eksik Türkçe harfler dahil), de/da, ki, mi yazımını ve cümle başlarını düzeltir. Kelime seçimine, üslubuna ve noktalamana dokunmaz. Yeniden yazmaya kalkarsa Sagitta o yanıtı uygulamaz.
- **fn Z:** Claude'un son düzeltme grubunu geri alır. Normal **⌘Z**'ye dokunmaz. Dokunma sözlüğü açıksa geri aldığın düzeltmeyi Sagitta öğrenir ve bir daha yapmaz.
- Düzeltme için en hafif ayarlarla Sonnet modeli kullanılır; token harcaması `kullanim.jsonl` dosyasında görülebilir.

## İlham

- **fn I:** Claude imlecin çevresini okur ve kısa bir ilham verir: metnin nereye gittiğine dair bir gözlem, birkaç soru, bazen bir imge. Asla cümleni tamamlamaz.
- Kart alttan yumuşakça belirir; yazmaya devam edince söner. **Esc** ya da tıklama kapatır.
- Sayfa boşsa başlaman için küçük bir kıvılcım gelir.
- İlham önbelleği açıksa, son ilhamdan beri metin pek değişmediyse aynı ilham yeniden gösterilir; token harcanmaz.
- İlhamlar `ilhamlar.jsonl` dosyasında saklanır.

## İleri mod ve notlar

Sagitta **İleri modda** açılır: yalnızca ileri yazılır; imleç görünmez ve hep sondadır; tıklama, ok tuşları, silme, ⌘Z, yapıştırma ve sürükle-bırak yoktur. **fn D** serbest moda geçer (imleç, silme, ⌘Z gelir); yine **fn D** ile İleri moda dönersin.

Geri dönüp düzeltmek yerine not bırakırsın:

- **⌫** bir not açar (⟦, lavanta italik). Notunu yaz, yine **⌫** ile kapat (⟧).
- Not, kendisinden önceki metinle ilgilidir: “mavi yerine lacivert”, “son cümleyi sil”, “başa Belki ekle” ya da yalnızca doğru hâli.
- Notlar fn S'de (ya da düzeltme turunda) işlenir: Claude istenen değişikliği bulur, uygular ve notu siler. fn Z düzenlemeyi geri alır.

**Hızlı notlar** Claude'a gitmez, hemen yerelde işlenir:

- ⟦x⟧ nottan önceki son kelimeyi siler.
- ⟦xx⟧ son cümleyi siler.
- ⟦p⟧ notun yerinde yeni paragraf açar.
- ⟦?⟧ “buraya dön” işaretidir: küçük, lavanta, metinde kalır, Claude'a hiç gitmez ve düzeltmeyi bekletmez.

Açık bir not varken kendiliğinden tur bekler; fn S, yazı değiştirme ya da çıkış notu kapatıp işler. Serbest moda geçerken açık not kendiliğinden kapanır.

## Kurallar ve kalıplar

**Kurallar** bir notla tanımlanır ve kalıcıdır:

- Kısaltma: ⟦kural: /sy yazınca Saygılarımla⟧. Bundan sonra **/sy** yazdığında Sagitta onu yerelde, Claude'a gitmeden değiştirir (harf ya da rakama bitişik değilse).
- Genel kural: ⟦kural: bundan sonra ki'leri ayrı yaz⟧. Bu cümle her düzeltme turunda Claude'a ek talimat olarak gider.
- Kurallar yalnızca yeni yazılan metne uygulanır. Sagitta → Kurallar menüsünde listelenir; birine tıklayınca silinir.

**Dinî paket** açıksa (Ayarlar → Özellikler → Paketler) dinî kalıplar her zaman doğru yazılır, Claude'a gitmeden: selamün aleyküm, aleyküm selam, inşallah, maşallah, elhamdülillah, sübhanallah, estağfurullah, bismillah. İlk harfin büyüklüğü korunur (Insallah → İnşallah).

**Hazır kısaltmalar:**

- **/sav** → sallallahu aleyhi ve sellem
- **/ra** → radıyallahu anh
- **/cc** → celle celâlühû
- **/as** → aleyhisselam

Kalıplar ve kısaltmalar Dinî paketle gelir ve onunla kapanır. Şapkalı kelimeler (hâlâ / hala, kâr / kar, âlem, hikâye) her zaman anlama göre yazılır.

**Dokunma sözlüğü:** fn Z ile geri aldığın düzeltmeler (“gun → gün” gibi) sözlüğe yazılır ve bir daha uygulanmaz. Sagitta → Dokunma sözlüğü menüsünde listelenir; tıklayınca silinir.

## Okur Gözü ve gözden geçirme

- **fn O · İskelet:** her paragrafın ilk cümlesi ve uzunluğunu gösteren ince bir çubuk; yazının ters taslağı. Bir satıra tıklayınca oraya yumuşakça kayılır ve o cümle bir an belirir. fn O ya da Esc kapatır.
- **fn R · Okur Gözü:** metin salt okunur olur ve karşıt bir yazı tipiyle (tırnaklıya tırnaksız, tırnaksıza tırnaklı), biraz daha dar bir sütunda gösterilir. Bir yere tıklayıp **⌫** ile not bırakabilirsin; yine ⌫ kapatır. Notlar fn S'de işlenir. Okur Gözü'ne girerken İleri mod beklemeye alınır, çıkınca akışa dönülür.
- **Editörün sorusu:** Okur Gözü'nde **fn I**, ilham yerine sakin bir editörün üç satırını getirir: yazının gerçekte başladığı cümle, ilginin düştüğü yer ve “Bu yazının tek cümlelik iddiası ne?”. Yalnızca senin cümlelerini anar, yeni cümle önermez.
- **Yankı haritası:** Okur Gözü'nde birbirine yakın yerlerde tekrar eden kelime köklerinin altı soluk lavanta bir çizgiyle belirir.
- **fn B · Sesli okuma:** yazını macOS'un en iyi Türkçe sesiyle okur; okunan cümle hafifçe belirip söner. İmlecin paragrafından başlar (İleri modda ya da sondaysan baştan). **Boşluk** duraklatır, fn B ya da Esc durdurur. Daha güzel bir ses için Sistem Ayarları → Erişilebilirlik → Sesli İçerik'ten gelişmiş bir Türkçe ses indirebilirsin.
- **fn 3 · Derin okuma:** yazının son paragrafları yan yana iki kopya olarak gelir. Gözlerini hafifçe şaşılaştırıp üstteki iki noktayı üçe indirince metin derinleşir: şu anki cümle (İleri modda son cümle, serbest modda imlecin cümlesi) en önde, onun paragrafı biraz geride, eski paragraflar giderek daha geride; ⟦notlar⟧ metnin önünde ayrı bir katmanda süzülür. Bu sırada Claude bir kelimeyi düzeltirse o kelime bir an öne çıkıp yerine oturur. Önce düz gelir, gözler oturunca yavaşça derinleşir. ↑ ↓ ve tekerlek kaydırır; başka bir tuşa basınca yazıya dönersin, bastığın tuş yazılır. Yazarken metin hep düz kalır; bu ayrı bir okuma anıdır. Özellikler'de “Derin okuma kendiliğinden” açıksa yarım dakika dokunmayınca kendisi açılır (Derinlik zemininin bakış anının yerine). Uzun bakmak gözü yorar, herkes de göremeyebilir.
- **Kesikler defteri:** serbest modda 80 karakterden uzun sildiğin ya da değiştirdiğin parçalar sessizce saklanır. Sagitta → Kesikler Defteri'nde birine tıklayınca panoya kopyalanır.

## Müzik
- **fn M · Müzik:** yazarken arkada usulca çalan, bilgisayarında üretilen bir müzik. Varsayılan olarak kapalıdır; fn M açar, yine fn M kapatır. Hiçbir şey indirilmez, internet gerekmez.
- **Tidal koduyla yazılır:** müzik, canlı kodlamada kullanılan TidalCycles diliyle yazılmış birkaç satırdan oluşur (`d2 $ every 4 rev $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"`). Sagitta her 8 ya da 16 ölçüde bir, canlı kodlayan biri gibi programı yeniden yazar: yeni bir motif, başka bir akor dizisi, başka dönüşümler, ara sıra ton kayması. Aynı ruh hâli tanınır kalır ama aynı müzik iki kez çalmaz; her açılışta tohum da yenilenir.
- **Yerel model:** Mac'inde Apple Intelligence açıksa cihazdaki dil modeli ara ara yeni ezgiler önerir (ücretsiz, internetsiz). Öneri çalmadan önce sınanır, uymazsa atılır. Sagitta → Müzik → “Yerel model ezgi önersin” ile kapatılabilir.
- **Otomatik:** yazma hızın hangi satırların çalacağını belirler. Yavaş yazarken yalnızca pad ve seyrek bir ezgi, hızlandıkça arpej, bas ve hafif ritim girer. Son dakikada yazdıklarının duygusu da ruh hâlini seçer: sakin, hüzünlü, umutlu, coşkulu ya da derin. Değişiklik ancak ölçü başında ve iki kez üst üste aynı duygu sezilince olur.
- **Çalan Kodu Göster:** o an çalan Tidal programını canlı gösterir; susan satırlar işaretlidir.
- **Kendi Kodumu Çal:** müziği kendin yaz. Kod Dosyasını Aç… ile `.yazi/muzik.tidal` açılır (ilk seferde çalan programla dolu gelir); kaydettiğinde bir sonraki ölçüde çalar. `n` akor kökünden gam derecesidir (gam ve akorlar ruh hâlinden gelir), `"k7"` akor; sesler: piyano, epiyano, pad, kalimba, bas, cin, bd, br, hh. Satır sonuna `-- enerji 0.5` yazarsan satır yalnızca o yazma hızında çalar.
- **Sagitta → Müzik:** ruh hâlini elle sabitleyebilir, ses düzeyini (Fısıltı, Kısık, Orta, Yüksek) seçebilir, yağmur dokusunu kapatabilirsin. “Duyguyu Claude seçsin” açıksa birkaç dakikada bir son dakikanın metni Claude haiku'ya gider; kapalıyken (varsayılan) duygu yalnızca bilgisayarındaki bir sözlükle sezilir.

## Ritüeller

Hepsi isteğe bağlıdır, hiçbiri token harcamaz. Temmet satırındaki hicri tarih yalnızca Dinî paket açıkken yazılır; kapalıyken satır “Son · …” diye başlar. Varsayılan olarak kapalı gelirler; Özellikler'den tek tek açılır.

- **Eşik:** açılışta metin görünmez; bismillah (Dinî paket açıksa ve yazı onunla başlıyorsa) yavaşça belirir, altında son günlerde bıraktığın “yarın” satırı ya da yarım kalan son cümle. İlk tuşta, tıkta ya da birkaç saniye sonra çekilir; tuşun yutulmaz.
- **Yarın satırı:** çıkarken, o oturumda yazdıysan, “Yarın nereden devam edeceksin?” diye sorar. Enter kaydeder (boş Enter geçer), Esc geçer; dokunmazsan kendiliğinden geçer.
- **Temmet:** Sagitta → Yazıyı Bitir, yazının sonuna soluk, ortalı bir bitiş satırı koyar: “Temmet · 12 Kasım 2026 · 2 Cemaziyelahir 1448 · 1.234 kelime”. Claude bu satıra dokunmaz; kenar çubuğunda yazının yanında küçük bir işaret belirir.
- **Satır sonu zili ve şaryo:** İleri modda satır sonuna yaklaşınca küçük bir zil, Enter'da şaryo sesi. Tuş sesinin düzeyine uyar; tuş sesi kapalıysa susar.
- **Yaprak:** İleri modda her 250 kelimede bir kâğıt kayar, eski yazı hafifçe söner, köşede “3. yaprak” belirir.
- **Vakit ışığı:** kâğıdın rengi gün boyu çok hafifçe kayar: seherde lavanta, kuşlukta şeftali, ikindide saman, akşamda gül, gecede menekşe. Koyu temada yoktur.
- **Mürekkep izi:** kenar çubuğunun altında son üç haftanın suluboya lekeleri; yazdığın gün koyulaşır. Sayı ve seri yoktur; bugünkü leke yazarken yavaşça nefes alır.

## Görünüm ve sesler

- **Tema:** Görünüm → Tema ya da Ayarlar. Soluk pastel temalar ve koyu temalar; Otomatik, macOS'un açık/koyu görünümüne uyar. Geçişler yumuşak bir solmayla olur.
- **Yazı tipi:** Görünüm → Yazı Tipi. Her yazı tipi menüde kendi biçimiyle görünür.
- **Zemin:** Görünüm → Zemin. Metnin arkasında çok yavaş akan, isteğe bağlı bir canlı zemin (bulut, kar, gece göğü…). **Derinlik** zemini yan yana iki pencerede süzülen ışıklardır. Yazarken soluk durur; yarım dakika dokunmayınca yazı yavaşça çekilir, pencereler ve üstlerindeki iki nokta belirginleşir. O zaman gözlerini hafifçe şaşılaştırıp üstteki iki noktayı üçe indirince ortada derinlik belirir. Bir tuşa basınca yazı hemen geri gelir; metin hep düz kalır.
- **Mola: Derinlik Kartı:** Görünüm menüsünde. İçinden Sagitta'nın okunun yükseldiği bir otostereogram (tek resimli stereogram); paralel ya da şaşı bakışa göre seçilir, “Yeni desen” başka bir desen üretir. Bir iki dakikalık göz molası içindir; uzun bakmak gözü yorar, herkes de göremeyebilir.
- **Boyut:** **⌘+** büyütür, **⌘−** küçültür, **⌘0** gerçek boyuta döner.
- **Tuş sesi:** gerçek mekanik klavye kayıtları; farklı paketler, dört ses düzeyi (Fısıltı, Kısık, Orta, Yüksek) ya da Kapalı. Paketi seçince kısa bir örnek çalar.
- Seçimlerin hepsi saklanır; kurulum sihirbazının Görünüm adımında canlı önizlemeyle de seçebilirsin.

## Paketler

Paketler kişisel tercihe bağlı öğe gruplarıdır; hiçbiri zorunlu değil. Kurulumda sorulur, hiçbiri önceden işaretli gelmez; sonra Ayarlar → Özellikler'den ya da Sagitta → Özellikler menüsünden açıp kapatırsın.

- **Dinî paket:** yeni yazılar bismillah ile açılır (satır Mishafi/Amiri yazı tipiyle, Claude'a hiç gitmez); dinî kalıplar ve /sav, /ra, /cc, /as kısaltmaları; Temmet satırında hicri tarih; bismillah yazı tipi seçimi. Paketi kapatınca eski yazılardaki bismillah satırı yerinde kalır, yalnızca yeni yazılar sade açılır.

## Özellikler

Sagitta → Özellikler'de (ve Ayarlar'da) her ek özellik tek tek kapatılabilir; kapalıyken Sagitta eskisi gibi davranır. Düzeltme araçları ve Okur Gözü açık gelir; ritüeller, görsel süsler (vakit ışığı, mürekkep izi, yaprak) ve öbür okuma araçları (iskelet, sesli okuma, yankı, kesikler) kapalı gelir, istersen buradan açarsın.

- **Düzeltme:** dokunma sözlüğü, hızlı notlar, akıllı tur, ilham önbelleği.
- **Okuma:** iskelet, Okur Gözü, sesli okuma, yankı haritası, kesikler defteri.
- **Ritüel ve atmosfer:** yarın satırı, eşik, temmet, satır sonu zili ve şaryo, yaprak, vakit ışığı, mürekkep izi.

**Odak (fn T):** Sagitta tam ekrana geçer, kenar çubuğu çekilir ve Rahatsız Etme açılır; tam ekrandan çıkınca kapanır. macOS bunu uygulamalara doğrudan açtırmadığı için Kestirmeler'de iki kestirme gerekir:

1. **Sagitta Odak Aç**: Odağı Ayarla → Rahatsız Etme → Aç.
2. **Sagitta Odak Kapat**: Odağı Ayarla → Rahatsız Etme → Kapat.

Kestirmeler yoksa tam ekran yine çalışır; köşede kısa bir hatırlatma görünür.

## Klavye kısayolları

Tam liste için Yardım → [Klavye Kısayolları](yazi:KISAYOLLAR).

**Yazarken**

- **fn S** · şimdi düzelt
- **fn I** · ilham ver (Okur Gözü'nde: editörün sorusu)
- **fn Z** · Claude'un son düzeltmesini geri al
- **fn T** · tam ekran ve Rahatsız Etme
- **fn D** · İleri mod / serbest mod
- **Esc** · ilham kartını ya da açık kartı kapat

**Okurken**

- **fn O** · iskelet
- **fn R** · Okur Gözü
- **fn B** · sesli oku, durdur
- **fn 3** · derin okuma (şaşı bakış)
- **fn M** · müzik çal, kapat
- **Boşluk** · sesli okumayı duraklat, sürdür

**Notlar**

- **⌫** (İleri modda ya da Okur Gözü'nde) · not aç, kapat
- **⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧** · son kelime, son cümle, paragraf, buraya dön

**Uygulama**

- **⌘N** yeni yazı · **⌘,** Ayarlar · **⌘F** bul · **⌘?** bu kılavuz
- **⌘+ ⌘− ⌘0** yazı boyutu · **⌃⌘S** kenar çubuğu
- **⌘Z / ⇧⌘Z** geri al, yinele (serbest modda, Okur Gözü dışında)

**fn tuşu hakkında:** fn'e tek başına basınca macOS emoji ya da dikte penceresi açabilir. Sistem Ayarları → Klavye → “🌐 tuşuna basınca” → **Hiçbir şey yapma** seçmeni öneririz. Sagitta'nın fn kısayolları yalnızca Sagitta öndeyken çalışır, sistem kısayollarıyla çakışmaz.

## Gizlilik

- Yazıların bu Mac'te, Yazilar klasöründe düz metin olarak durur; geçmiş yerel bir git deposundadır.
- Düzeltme için yalnızca son kontrolden beri yeni yazılan kısım ve kısa bir bağlam, senin Claude Code'un üzerinden Anthropic'e gider. İlham ve editörün sorusu yalnızca sen istediğinde gider.
- Sagitta telemetri, analiz ya da reklam verisi toplamaz, hesap istemez, kendi başına ağa bağlanmaz.

Ayrıntılar: [Gizlilik metninin tamamı](yazi:GIZLILIK) · [Lisans Sözleşmesi](yazi:LISANS) · [Üçüncü Taraf Bileşenleri](yazi:UCUNCU_TARAF) · [Sürüm Notları](yazi:SURUM_NOTLARI)

## Sorun giderme

- **Köşede “claude bulunamadı” yazıyor:** Claude Code kurulu değil ya da aranan yerlerde değil. Başlarken bölümündeki komutla kur, sonra Sagitta'yı kapatıp aç. Kurulum Sihirbazı'nın Claude Code adımı durumu gösterir.
- **“Claude'a ulaşılamadı, sonra denerim”:** internet bağlantını, Terminal'de `claude` ile oturumunun açık olduğunu ve kullanım sınırını kontrol et. Kurulum Sihirbazı'nda “Bağlantıyı dene” tek küçük bir istekle sınar. Düzeltilmemiş kısım kaybolmaz; bir sonraki turda yeniden denenir.
- **Bir düzeltme hiç gelmiyor:** Akıllı tur açıksa Sagitta yeterince yeni metin birikmesini bekler; fn S beklemez. Açık bir not varken kendiliğinden tur bekler.
- **Aynı yanlış düzeltme tekrar ediyor:** fn Z ile geri al; dokunma sözlüğü bir daha yapmaz. Genel bir eğilimse bir kural tanımla.
- **fn kısayolları çalışmıyor ya da emoji penceresi açılıyor:** Klavye ayarında “🌐 tuşuna basınca” → Hiçbir şey yapma. Bazı harici klavyelerde fn tuşu macOS'a iletilmez; Sagitta menüsündeki komutları kullanabilirsin.
- **Rahatsız Etme açılmıyor:** iki kestirmenin adlarını tam olarak kontrol et (Sagitta Odak Aç, Sagitta Odak Kapat). Kurulum Sihirbazı'nın Odak adımındaki “Dene” düğmesi sınar.
- **Sesli okuma sessiz:** Türkçe ses yüklü olmayabilir: Sistem Ayarları → Erişilebilirlik → Sesli İçerik.
- **Silemiyorum:** İleri modun amacı bu; ⌫ not açar, hatalar arkadan düzelir. Gerçekten geri dönmen gerekirse fn D serbest moda geçer.
- **Bir yazının eski hâli lazım:** Yazilar klasörü bir git deposudur; Terminal'de `git log` ile geçmişe bakabilir ya da bir git uygulamasıyla açabilirsin.

## SSS

**Sagitta benim yerime yazar mı?**
Hayır. Sagitta yalnızca harfleri ve açık yazım hatalarını düzeltir. İlham bile soru ve gözlem olarak gelir; hazır cümle önermez.

**Claude aboneliğim olmadan kullanabilir miyim?**
Evet; yazmak, İleri mod, hızlı notlar, kalıplar, kurallar, iskelet, Okur Gözü, sesli okuma ve ritüeller Claude olmadan çalışır. Düzeltme, Claude'a giden notlar, ilham ve editörün sorusu çalışmaz.

**Ne kadar token harcar?**
Az: yalnızca yeni yazılan kısım, kısa bir talimatla ve en hafif ayarlarla gider; ilham yalnızca sen istediğinde. Kullanım `Yazilar/.yazi/kullanim.jsonl` dosyasında satır satır görülür.

**Yazılarım nerede, nasıl yedeklerim?**
Ev klasöründeki Yazilar klasöründe, düz metin. Klasörü Time Machine'e bırakabilir, kopyalayabilir ya da kendi uzak git deponla eşleyebilirsin.

**Sagitta'nın Anthropic'le bir bağı var mı?**
Hayır. Sagitta, senin kurduğun Claude Code'u kullanır; Anthropic tarafından onaylanmış ya da desteklenmiş değildir.

**Kaç bilgisayara kurabilirim?**
Lisans tek kişiliktir; kendi Mac'lerine kurabilirsin. Ayrıntı için [Lisans Sözleşmesi](yazi:LISANS).

**Bir özelliği beğenmedim.**
Sagitta → Özellikler'den kapat; Sagitta eskisi gibi davranır.
