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

## Paketler

Paketler kişisel tercihe bağlı öğe gruplarıdır; hiçbiri zorunlu değil. Kurulumda sorulur, hiçbiri önceden işaretli gelmez; sonra Ayarlar → Özellikler'den açıp kapatırsın.

- **Dinî paket:** yeni yazılar bismillah ile açılır (Amiri yazı tipiyle, Claude'a hiç gitmez); selamün aleyküm, inşallah, maşallah gibi kalıplar doğru yazılır; **/sav**, **/ra**, **/cc**, **/as** kısaltmaları açılır. Paketi kapatınca eski yazılardaki bismillah satırı yerinde kalır.

## Özellikler

Ayarlar → Özellikler'de her ek özellik tek tek kapatılabilir: dokunma sözlüğü, hızlı notlar, akıllı tur, ilham önbelleği. Okur Gözü, müzik, zeminler ve ritüeller Windows'a sonraki sürümlerde gelecek.

**Tam ekran (fn T ya da F11):** Sagitta tam ekrana geçer, kenar çubuğu çekilir. Windows'ta “Rahatsız etmeyin”i istersen bildirim simgesinden kendin açabilirsin.

## Klavye kısayolları

**Yazarken**

- **fn S** · şimdi düzelt
- **fn I** · ilham ver
- **fn Z** · Claude'un son düzeltmesini geri al
- **fn T** ya da **F11** · tam ekran
- **Esc** · kartı kapat

**İleri mod ve notlar**

- **fn D** · İleri mod / serbest mod
- **⌫** · not aç, yine ⌫ ile kapat
- ⟦x⟧ · ⟦xx⟧ · ⟦p⟧ · ⟦?⟧ · hızlı notlar

**Pencere**

- **Ctrl+N** yeni yazı · **Ctrl+,** ayarlar · **Ctrl+\\** kenar çubuğu · **Ctrl+F** bul · **F1** bu kılavuz · **Ctrl+/** kısayol kartı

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
