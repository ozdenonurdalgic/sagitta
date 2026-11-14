# Sagitta Kılavuzu (Windows)

Sagitta sakin bir yazı masasıdır. Adı Latince “ok” demektir: fizikçilerin entropinin okuna verdiği ad. Ok yalnızca ileri gider; Sagitta'da yazı da öyle.

## Felsefe: yalnızca ileri

- **Geriye bakmak yok.** Yazı, hayat gibi, ileri akar. Sagitta İleri modda açılır: imleç hep sondadır, silmek yoktur.
- **Hatalar o an değil, sonra düzelir.** Yanlış bir harf için durmazsın; akış bozulmaz. Bir şeyi değiştirmek istersen geri dönmezsin, bir not bırakıp yoluna devam edersin.
- **Arkanı toparlayan biri var.** Sen ileri yürürken Claude arkanda sessizce toparlar: yazım hatalarını, eksik harfleri düzeltir, notlarını yerine işler. Değişiklik yumuşakça söner ve belirir; dikkatini çalmaz.
- **Senin yerine yazmaz.** Cümleni tamamlamaz, metin önermez. İstersen bir soru sorar, sonra kenara çekilir.
- **Gerçekten geri dönmen gerekirse** fn D serbest moda geçer; işin bitince yine fn D ile akışa dönersin.

> Sagitta'nın kısayolları Alt tuşuyla çalışır: soldaki Alt'ı basılı tut, harfe bas. Sağdaki Alt (AltGr) sayılmaz; @, ₺, € yine yazılır. İstersen Ayarlar → Kısayollar'dan Ctrl+Shift'e geçebilirsin.

## Başlarken

**Gerekenler:** Windows 10 ya da 11. Düzeltme ve ilham için bu bilgisayara kurulmuş, oturumu açık Claude Code ve kendi Claude aboneliğin. Claude Code olmadan da yazabilirsin; o zaman düzeltme ve ilham çalışmaz, köşede kısa bir durum yazısı görürsün.

**İlk açılış:** Sagitta bir kurulum sihirbazıyla açılır: dil, lisans sözleşmesi, Claude Code bağlantısı, gizlilik, görünüm, paketler ve klavye. Sihirbaza her zaman menüden (sol üstteki ☰) ya da Ayarlar → Genel'den dönebilirsin.

**Claude Code'u kurmak:** Başlat menüsünden PowerShell'i aç ve şunu çalıştır:

```
irm https://claude.ai/install.ps1 | iex
```

Claude Code, Windows'ta Git'e de ihtiyaç duyar (Sagitta da yazılarının geçmişini git ile tutar). Git yoksa:

```
winget install --id Git.Git -e
```

Sonra PowerShell'de `claude` yaz ve Claude hesabınla giriş yap. Sagitta, Claude Code'u `%USERPROFILE%\.local\bin`, npm'in klasörü (`%APPDATA%\npm`) ve PATH içinde arar. Sagitta açıkken kurduysan Ayarlar → Yazım & Claude → Bağlantıyı dene ile yeniden arat.

**Tanıtım turu:** Menü → Tanıtım Turu seni bir deneme yazısında adım adım gezdirir. Gerçek yazılarına dokunmaz; sonunda istersen deneme yazısı silinir.

## Yazmak

- Bütün yazılar tek bir klasörde durur: kullanıcı klasöründeki **Yazilar** (`C:\Users\<adın>\Yazilar`). Her yazı düz bir `.txt` dosyasıdır; Not Defteri'yle de açabilirsin.
- **Ctrl+N** yeni yazı açar. Dinî paket açıksa her yeni yazı bismillah ile başlar; Claude o satıra hiç dokunmaz.
- Soldaki kenar çubuğunda yazıların en son değiştirilen başta listelenir; başlık, yazının ilk satırıdır. **Ctrl+\\** kenar çubuğunu gizler, gösterir.
- Yazdıkça kendiliğinden kaydedilir. Klasör aynı zamanda bir git deposudur: her düzeltme turu ve önemli an sessizce kayda geçer, eski hâllere her zaman dönülebilir.
- Yazı değiştirirken eski metin yavaşça söner, yenisi belirir.
- **Ctrl+F** yazının içinde arar.
- **Ctrl +**, **Ctrl -** yazıyı büyütür, küçültür; **Ctrl 0** varsayılana döndürür.

## Claude ile düzeltme

Sagitta, git gibi çalışır: her yazının “son bakılan hâli” vardır. Düzeltme zamanı gelince yalnızca o zamandan beri yeni yazılan kısım Claude'a gider.

- **Kendiliğinden:** beş dakikada bir, yeterince yeni metin birikmişse (Akıllı tur açıksa: yaklaşık 400 karakter, bir paragraf sonu ya da 20 dakika bekleme).
- **fn S:** hemen düzelt ve kaydet. Başka yazıya geçerken ve çıkarken de düzeltilir.
- Yarım kalan son cümle bir sonraki tura bekler; fn S ve çıkışta o da düzeltilir.
- Düzeltme görünür ama sessizdir: yanlış kelime söner, doğrusu adaçayı renginde belirir ve yavaşça mürekkebe döner. O arada sen o kelimeyi değiştirdiysen Sagitta ona dokunmaz.
- Claude yalnızca yazım hatalarını (eksik Türkçe harfler dahil), de/da, ki, mi yazımını ve cümle başlarını düzeltir. Kelime seçimine, üslubuna ve noktalamana dokunmaz. Yeniden yazmaya kalkarsa Sagitta o yanıtı uygulamaz.
- **fn Z:** Claude'un son düzeltme grubunu geri alır. Normal **Ctrl+Z**'ye dokunmaz. Dokunma sözlüğü açıksa geri aldığın düzeltmeyi Sagitta öğrenir ve bir daha yapmaz.
- Yazı dili (Ayarlar → Genel) Türkçe, Azerbaycanca ya da İngilizce olabilir; Claude o dilin kurallarıyla düzeltir.

## İlham

- **fn I:** Claude imlecin çevresini okur ve kısa bir ilham verir: metnin nereye gittiğine dair bir gözlem, birkaç soru, bazen bir imge. Asla cümleni tamamlamaz.
- Kart alttan yumuşakça belirir; yazmaya devam edince söner. **Esc** ya da tıklama kapatır.
- Sayfa boşsa başlaman için küçük bir kıvılcım gelir.
- İlham önbelleği açıksa, son ilhamdan beri metin pek değişmediyse aynı ilham yeniden gösterilir; token harcanmaz.

## İleri mod ve notlar

Sagitta **İleri modda** açılır: yalnızca ileri yazılır; imleç görünmez ve hep sondadır; tıklama, ok tuşları, silme, Ctrl+Z, yapıştırma ve sürükle-bırak yoktur. **fn D** serbest moda geçer (imleç, silme, Ctrl+Z gelir); yine **fn D** ile İleri moda dönersin.

Geri dönüp düzeltmek yerine not bırakırsın:

- **⌫** (geri silme tuşu) bir not açar (⟦, lavanta italik). Notunu yaz, yine **⌫** ile kapat (⟧).
- Not, kendisinden önceki metinle ilgilidir: “mavi yerine lacivert”, “son cümleyi sil”, “başa Belki ekle” ya da yalnızca doğru hâli.
- Notlar fn S'de (ya da düzeltme turunda) işlenir: Claude istenen değişikliği bulur, uygular ve notu siler. fn Z düzenlemeyi geri alır.

**Hızlı notlar** Claude'a gitmez, hemen yerelde işlenir:

- ⟦x⟧ nottan önceki son kelimeyi siler.
- ⟦xx⟧ son cümleyi siler.
- ⟦p⟧ notun yerinde yeni paragraf açar.
- ⟦?⟧ “buraya dön” işaretidir: küçük, lavanta, metinde kalır, Claude'a hiç gitmez ve düzeltmeyi bekletmez.

## Kurallar ve kalıplar

**Kurallar** bir notla tanımlanır ve kalıcıdır:

- Kısaltma: ⟦kural: /sy yazınca Saygılarımla⟧. Bundan sonra **/sy** yazdığında Sagitta onu yerelde, Claude'a gitmeden değiştirir.
- Genel kural: ⟦kural: bundan sonra ki'leri ayrı yaz⟧. Bu cümle her düzeltme turunda Claude'a ek talimat olarak gider.
- Kurallar Ayarlar → Yazım & Claude'da listelenir; oradan silinir.

**Dokunma sözlüğü:** fn Z ile geri aldığın düzeltmeler (“gun → gün” gibi) sözlüğe yazılır ve bir daha uygulanmaz. Ayarlar → Yazım & Claude'da listelenir.

## Okur Gözü ve gözden geçirme

- **fn O · İskelet:** her paragrafın ilk cümlesi ve uzunluğunu gösteren ince bir çubuk; yazının ters taslağı. Bir satıra tıklayınca oraya yumuşakça kayılır ve o cümle bir an belirir. fn O ya da Esc kapatır.
- **fn R · Okur Gözü:** metin salt okunur olur ve karşıt bir yazı tipiyle (tırnaklıya tırnaksız, tırnaksıza tırnaklı), biraz daha dar bir sütunda gösterilir. Bir yere tıklayıp **⌫** ile not bırakabilirsin; yine ⌫ kapatır. Notlar fn S'de işlenir. Okur Gözü'ne girerken İleri mod beklemeye alınır, çıkınca akışa dönülür.
- **Editörün sorusu:** Okur Gözü'nde **fn I**, ilham yerine sakin bir editörün üç satırını getirir: yazının gerçekte başladığı cümle, ilginin düştüğü yer ve “Bu yazının tek cümlelik iddiası ne?”. Yalnızca senin cümlelerini anar, yeni cümle önermez.
- **Yankı haritası:** Okur Gözü'nde birbirine yakın yerlerde tekrar eden kelime köklerinin altı soluk lavanta bir çizgiyle belirir.
- **fn B · Sesli okuma:** yazını Windows'un bu bilgisayardaki sesiyle okur; okunan cümle hafifçe belirip söner. Yalnızca cihazdaki sesler kullanılır, metin hiçbir yere gitmez. İmlecin paragrafından başlar (İleri modda ya da sondaysan baştan). **Boşluk** duraklatır, fn B ya da Esc durdurur. Yazı dilinde ses yoksa: Windows Ayarlar → Saat ve dil → Konuşma → Ses ekle.
- **fn 3 · Derin okuma:** yazının son paragrafları yan yana iki kopya olarak gelir. Gözlerini hafifçe şaşılaştırıp üstteki iki noktayı üçe indirince metin derinleşir: şu anki cümle (İleri modda son cümle, serbest modda imlecin cümlesi) en önde, onun paragrafı biraz geride, eski paragraflar giderek daha geride; ⟦notlar⟧ metnin önünde ayrı bir katmanda süzülür. Bu sırada Claude bir kelimeyi düzeltirse o kelime bir an öne çıkıp yerine oturur. Önce düz gelir, gözler oturunca yavaşça derinleşir. ↑ ↓ ve tekerlek kaydırır; başka bir tuşa basınca yazıya dönersin, bastığın tuş yazılır. Yazarken metin hep düz kalır; bu ayrı bir okuma anıdır. Özellikler'de “Derin okuma kendiliğinden” açıksa yarım dakika dokunmayınca kendisi açılır (Derinlik zemininin bakış anının yerine). Uzun bakmak gözü yorar, herkes de göremeyebilir.
- **Kesikler defteri:** serbest modda 80 karakterden uzun sildiğin ya da değiştirdiğin parçalar sessizce saklanır. Menü → Kesikler Defteri'nde birine tıklayınca panoya kopyalanır.

Okuma araçlarından Okur Gözü açık gelir; iskelet, sesli okuma, yankı haritası ve kesikler defteri Ayarlar → Özellikler'den açılır.

## Müzik

- **fn M · Müzik:** yazarken arkada usulca çalan, bilgisayarında üretilen bir müzik. Varsayılan olarak kapalıdır; fn M açar, yine fn M kapatır. Hiçbir şey indirilmez, internet gerekmez.
- **Tidal koduyla yazılır:** müzik, canlı kodlamada kullanılan TidalCycles diliyle yazılmış birkaç satırdan oluşur (`d2 $ every 4 rev $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"`). Sagitta her 8 ya da 16 ölçüde bir, canlı kodlayan biri gibi programı yeniden yazar: yeni bir motif, başka bir akor dizisi, başka dönüşümler, ara sıra ton kayması. Aynı ruh hâli tanınır kalır ama aynı müzik iki kez çalmaz; her açılışta tohum da yenilenir.
- **Otomatik:** yazma hızın hangi satırların çalacağını belirler. Yavaş yazarken yalnızca pad ve seyrek bir ezgi, hızlandıkça arpej, bas ve hafif ritim girer. Son dakikada yazdıklarının duygusu da ruh hâlini seçer: sakin, hüzünlü, umutlu, coşkulu ya da derin. Değişiklik ancak ölçü başında ve iki kez üst üste aynı duygu sezilince olur.
- **Çalan Kodu Göster** (menüde): o an çalan Tidal programını canlı gösterir; susan satırlar işaretlidir.
- **Kendi Kodumu Çal** (Ayarlar → Sesler → Müzik): müziği kendin yaz. Kod Dosyasını Aç… ile `.yazi\muzik.tidal` Not Defteri'nde açılır (ilk seferde çalan programla dolu gelir); kaydettiğinde bir sonraki ölçüde çalar. `n` akor kökünden gam derecesidir (gam ve akorlar ruh hâlinden gelir), `"k7"` akor; sesler: piyano, epiyano, pad, kalimba, bas, cin, bd, br, hh. Satır sonuna `-- enerji 0.5` yazarsan satır yalnızca o yazma hızında çalar.
- **Ayarlar → Sesler → Müzik:** ruh hâlini elle sabitleyebilir, ses düzeyini (Fısıltı, Kısık, Orta, Yüksek) seçebilir, yağmur dokusunu kapatabilirsin. “Duyguyu Claude seçsin” açıksa birkaç dakikada bir son dakikanın metni Claude haiku'ya gider; kapalıyken (varsayılan) duygu yalnızca bilgisayarındaki bir sözlükle sezilir.
- Mac sürümündeki “yerel model ezgi önersin” (Apple'ın cihaz içi modeli) Windows'ta yoktur; müzik üreticiyle çalar.

## Ritüeller

Hepsi isteğe bağlıdır, hiçbiri token harcamaz. Temmet satırındaki hicri tarih yalnızca Dinî paket açıkken yazılır; kapalıyken satır “Son · …” diye başlar. Varsayılan olarak kapalı gelirler; Ayarlar → Özellikler'den tek tek açılır.

- **Eşik:** açılışta metin görünmez; bismillah (Dinî paket açıksa ve yazı onunla başlıyorsa) yavaşça belirir, altında son günlerde bıraktığın “yarın” satırı ya da yarım kalan son cümle. İlk tuşta, tıkta ya da birkaç saniye sonra çekilir; tuşun yutulmaz.
- **Yarın satırı:** çıkarken, o oturumda yazdıysan, “Yarın nereden devam edeceksin?” diye sorar. Enter kaydeder (boş Enter geçer), Esc geçer; dokunmazsan kendiliğinden geçer.
- **Temmet:** Menü → Yazıyı Bitir (Temmet), yazının sonuna soluk, ortalı bir bitiş satırı koyar: “Temmet · 12 Kasım 2026 · 2 Cemaziyelahir 1448 · 1.234 kelime”. Claude bu satıra dokunmaz; kenar çubuğunda yazının yanında küçük bir işaret belirir.
- **Satır sonu zili ve şaryo:** İleri modda satır sonuna yaklaşınca küçük bir zil, Enter'da şaryo sesi. Tuş sesinin düzeyine uyar; tuş sesi kapalıysa susar.
- **Yaprak:** İleri modda her 250 kelimede bir kâğıt kayar, eski yazı hafifçe söner, köşede “3. yaprak” belirir.
- **Vakit ışığı:** kâğıdın rengi gün boyu çok hafifçe kayar: seherde lavanta, kuşlukta şeftali, ikindide saman, akşamda gül, gecede menekşe. Koyu temada yoktur.
- **Mürekkep izi:** kenar çubuğunun altında son üç haftanın suluboya lekeleri; yazdığın gün koyulaşır. Sayı ve seri yoktur; bugünkü leke yazarken yavaşça nefes alır.

## Görünüm ve sesler

- **Tema:** Ayarlar → Görünüm. Soluk pastel temalar ve koyu temalar; Otomatik, Windows'un açık/koyu ayarına uyar. Geçişler yumuşak bir solmayla olur.
- **Yazı tipi:** Ayarlar → Görünüm. Sagitta'nın kendi yazı tipleri (Literata, Lora…) ve Windows'un yazı tipleri.
- **Zemin:** Ayarlar → Görünüm → Zemin (ya da menüde Zemin Ayarları…). Metnin arkasında çok yavaş akan, isteğe bağlı bir canlı zemin (bulut, kar, gece göğü…); her birinin küçük bir önizlemesi var, yoğunluğunu ve hızını ayarlayabilirsin. **Derinlik** zemini yan yana iki pencerede süzülen ışıklardır. Yazarken soluk durur; yarım dakika dokunmayınca yazı yavaşça çekilir, pencereler ve üstlerindeki iki nokta belirginleşir. O zaman gözlerini hafifçe şaşılaştırıp üstteki iki noktayı üçe indirince ortada derinlik belirir. Bir tuşa basınca yazı hemen geri gelir; metin hep düz kalır. Zemin, Sagitta arka plandayken durur; Windows'ta “Animasyon efektleri” kapalıysa neredeyse durağandır, Okur Gözü'nde solar.
- **Mola: Derinlik Kartı** (menüde): içinden Sagitta'nın okunun yükseldiği bir otostereogram (tek resimli stereogram); paralel ya da şaşı bakışa göre seçilir, “Yeni desen” başka bir desen üretir. Bir iki dakikalık göz molası içindir; uzun bakmak gözü yorar, herkes de göremeyebilir.
- **Boyut:** **Ctrl +** büyütür, **Ctrl -** küçültür, **Ctrl 0** varsayılana döner.
- **Tuş sesi** (Ayarlar → Sesler): gerçek mekanik klavye kayıtları; farklı paketler, dört ses düzeyi (Fısıltı, Kısık, Orta, Yüksek) ya da Kapalı. Paketi seçince kısa bir örnek çalar.

## Dışa aktarma ve yazdırma

- **Ctrl+Shift+E · Dışa Aktar:** açık yazıyı düz metin (.txt), Markdown (.md) ya da PDF olarak verir. “Notları ve ⟦?⟧ işaretlerini çıkar” varsayılan olarak açıktır. Yazının kendisi Yazilar klasöründe olduğu gibi kalır; bu yalnızca bir kopyadır.
- **PDF:** Windows'un yazdırma penceresi açılır; yazıcı olarak **PDF olarak kaydet** (ya da **Microsoft Print to PDF**) seç.
- **Ctrl+P · Yazdır:** beyaz kâğıt, koyu mürekkep; bismillah ve temmet ortada kalır.

## Paketler

Paketler kişisel tercihe bağlı öğe gruplarıdır; hiçbiri zorunlu değil. Kurulumda sorulur, hiçbiri önceden işaretli gelmez; sonra Ayarlar → Özellikler'den açıp kapatırsın.

- **Dinî paket:** yeni yazılar bismillah ile açılır (Amiri yazı tipiyle, Claude'a hiç gitmez); selamün aleyküm, inşallah, maşallah gibi kalıplar doğru yazılır; **/sav**, **/ra**, **/cc**, **/as** kısaltmaları açılır. Paketi kapatınca eski yazılardaki bismillah satırı yerinde kalır.

## Özellikler

Ayarlar → Özellikler'de her ek özellik tek tek açılıp kapatılabilir: dokunma sözlüğü, hızlı notlar, akıllı tur, ilham önbelleği, okuma araçları ve ritüeller. Müzik fn M ile, zemin Ayarlar → Görünüm'den açılır.

Mac sürümündeki cihaz içi Apple modeli Windows'ta yoktur; düzeltme ve ilham yalnızca Claude Code ile çalışır.

**Tam ekran (fn T ya da F11):** Sagitta tam ekrana geçer, kenar çubuğu çekilir. Windows 11, tam ekran uygulamalarda bildirimleri kendiliğinden susturur (Ayarlar → Sistem → Bildirimler → “Rahatsız etmeyin'i otomatik aç” altında, varsayılan olarak açık). Ayrıca istersen bildirim simgesinden “Rahatsız etmeyin”i kendin açabilirsin.

## Klavye kısayolları

**Yazarken**

- **fn S** · şimdi düzelt
- **fn I** · ilham ver
- **fn Z** · Claude'un son düzeltmesini geri al
- **fn T** ya da **F11** · tam ekran
- **Esc** · kartı kapat

**Okuma ve müzik**

- **fn O** · iskelet
- **fn R** · Okur Gözü
- **fn B** · sesli oku (**Boşluk** duraklatır)
- **fn 3** · derin okuma (şaşı bakış)
- **fn M** · müzik

**İleri mod ve notlar**

- **fn D** · İleri mod / serbest mod
- **⌫** · not aç, yine ⌫ ile kapat
- ⟦x⟧ · ⟦xx⟧ · ⟦p⟧ · ⟦?⟧ · hızlı notlar

**Pencere**

- **Ctrl+N** yeni yazı · **Ctrl+,** ayarlar · **Ctrl+\\** kenar çubuğu · **Ctrl+F** bul · **F1** bu kılavuz · **Ctrl+/** kısayol kartı
- **Ctrl+Shift+E** dışa aktar · **Ctrl+P** yazdır

## Gizlilik

- Yazıların bu bilgisayarda, Yazilar klasöründe düz metin olarak durur; geçmiş yerel bir git deposundadır.
- Düzeltme için yalnızca son kontrolden beri yeni yazılan kısım ve kısa bir bağlam, senin Claude Code'un üzerinden Anthropic'e gider. İlham yalnızca sen istediğinde gider.
- Sagitta telemetri, analiz ya da reklam verisi toplamaz, hesap istemez, kendi başına ağa bağlanmaz.

## Sorun giderme

- **Köşede “claude bulunamadı” yazıyor:** Claude Code kurulu değil ya da aranan yerlerde değil. Başlarken bölümündeki komutla kur, sonra Ayarlar → Yazım & Claude → Bağlantıyı dene.
- **“Claude'a ulaşılamadı, sonra denerim”:** internet bağlantını, PowerShell'de `claude` ile oturumunun açık olduğunu ve kullanım sınırını kontrol et. Düzeltilmemiş kısım kaybolmaz; bir sonraki turda yeniden denenir.
- **Bir düzeltme hiç gelmiyor:** Akıllı tur açıksa Sagitta yeterince yeni metin birikmesini bekler; fn S beklemez. Açık bir not varken kendiliğinden tur bekler.
- **Alt kısayolları çalışmıyor:** soldaki Alt'ı kullandığından emin ol. Olmuyorsa Ayarlar → Kısayollar'dan Ctrl+Shift'e geç.
- **Silemiyorum:** İleri modun amacı bu; ⌫ not açar, hatalar arkadan düzelir. Gerçekten geri dönmen gerekirse fn D serbest moda geçer.
- **Bir yazının eski hâli lazım:** Yazilar klasörü bir git deposudur; PowerShell'de `git log` ile geçmişe bakabilir ya da bir git uygulamasıyla açabilirsin.

## SSS

**Sagitta benim yerime yazar mı?**
Hayır. Sagitta yalnızca harfleri ve açık yazım hatalarını düzeltir. İlham bile soru ve gözlem olarak gelir; hazır cümle önermez.

**Claude aboneliğim olmadan kullanabilir miyim?**
Evet; yazmak, İleri mod, hızlı notlar, kalıplar ve kurallar Claude olmadan çalışır. Düzeltme, Claude'a giden notlar ve ilham çalışmaz.

**Yazılarım Mac'teki Sagitta'yla uyumlu mu?**
Evet. Dosyalar aynı biçimde (düz UTF-8 metin, yardımcı dosyalar `.yazi` klasöründe); klasörü iki bilgisayarda da açabilirsin.

**Sagitta'nın Anthropic'le bir bağı var mı?**
Hayır. Sagitta, senin kurduğun Claude Code'u kullanır; Anthropic tarafından onaylanmış ya da desteklenmiş değildir.
