# Sagitta Bələdçisi (Windows)

Sagitta sakit bir yazı masasıdır. Adı latınca “ox” deməkdir: fiziklərin entropiyanın oxuna verdiyi ad. Ox yalnız irəli gedir; Sagitta-da yazı da elədir.

## Fəlsəfə: yalnız irəli

- **Geriyə baxmaq yoxdur.** Yazı da həyat kimi irəli axır. Sagitta İrəli rejimdə açılır: kursor həmişə sondadır, silmək yoxdur.
- **Səhvlər o an yox, sonra düzəlir.** Yanlış bir hərf üçün dayanmırsan, axın pozulmur. Nəyisə dəyişmək istəsən, geri qayıtmırsan: bir qeyd qoyub yoluna davam edirsən.
- **Arxanı yığışdıran biri var.** Sən irəli gedərkən Claude arxanda səssizcə yığışdırır: yazı səhvlərini, çatışmayan hərfləri düzəldir, qeydlərini yerinə salır. Dəyişiklik yumşaqca sönür və görünür, diqqətini yayındırmır.
- **Sənin yerinə yazmır.** Cümləni tamamlamır, mətn təklif etmir. İstəsən bir sual verir, sonra kənara çəkilir.
- **Doğrudan da geri qayıtmalısansa,** fn D sərbəst rejimə keçir; işin bitəndə yenə fn D ilə axına qayıdırsan.

> Sagitta-nın qısayolları Alt düyməsi ilə işləyir: soldakı Alt-ı basılı saxla, hərfə bas. Sağdakı Alt (AltGr) sayılmır; @, ₼, € yenə yazılır. İstəsən Parametrlər → Qısayollar bölməsində Ctrl+Shift-ə keçə bilərsən.

## Başlanğıc

**Nə lazımdır:** Windows 10 və ya 11. Düzəliş və ilham üçün bu kompüterdə quraşdırılmış, hesaba daxil olunmuş Claude Code və öz Claude abunəliyin. Claude Code olmadan da yaza bilərsən; sadəcə düzəliş və ilham işləməz, küncdə qısa bir vəziyyət yazısı görərsən.

**İlk açılış:** Sagitta quraşdırma köməkçisi ilə açılır: dil, lisenziya müqaviləsi, Claude Code bağlantısı, məxfilik, görünüş, paketlər və klaviatura. Köməkçiyə istənilən vaxt menyudan (sol yuxarıdakı ☰) və ya Parametrlər → Ümumi bölməsindən qayıda bilərsən.

**Claude Code-u quraşdırmaq:** Başlat menyusundan PowerShell-i aç və bunu işə sal:

```
irm https://claude.ai/install.ps1 | iex
```

Windows-da Claude Code-a Git də lazımdır (Sagitta da yazılarının tarixçəsini git ilə saxlayır). Git yoxdursa:

```
winget install --id Git.Git -e
```

Sonra PowerShell-də `claude` yaz və Claude hesabınla daxil ol. Sagitta Claude Code-u `%USERPROFILE%\.local\bin`, npm qovluğu (`%APPDATA%\npm`) və PATH içində axtarır. Sagitta açıq ikən quraşdırmısansa, Parametrlər → Yazı və Claude → Bağlantını yoxla ilə yenidən axtart.

**Tanışlıq turu:** Menyu → Tanışlıq turu səni bir sınaq yazısında addım-addım gəzdirir. Əsl yazılarına toxunmur; sonda istəsən sınaq yazısı silinir.

## Yazmaq

- Bütün yazıların bir qovluqdadır: istifadəçi qovluğundakı **Yazilar** (`C:\Users\<adın>\Yazilar`). Hər yazı adi `.txt` faylıdır; onu Notepad ilə də aça bilərsən.
- **Ctrl+N** yeni yazı açır. Dini paket açıqdırsa, hər yeni yazı bismillah ilə başlayır; Claude o sətrə heç toxunmur.
- Soldakı yan paneldə yazıların sonuncu dəyişdirilən başda olmaqla sıralanır; başlıq yazının ilk sətridir. **Ctrl+\\** yan paneli açıb-bağlayır.
- Yazdıqca öz-özünə yadda saxlanır. Qovluq həm də git repozitoriyasıdır: hər düzəliş turu və vacib an səssizcə qeydə alınır, köhnə variantlara həmişə qayıtmaq olar.
- Sagitta nəyisə dəyişəndə köhnə mətn yavaş-yavaş sönür, yenisi görünür.
- **Ctrl+F** yazının içində axtarır.
- **Ctrl +**, **Ctrl -** mətni böyüdür, kiçildir; **Ctrl 0** susmaya qaytarır.

## Claude ilə düzəliş

Sagitta git kimi işləyir: hər yazının “son baxılmış variantı” var. Düzəliş vaxtı çatanda Claude-a yalnız o vaxtdan bəri yeni yazılan hissə gedir.

- **Öz-özünə:** beş dəqiqədən bir, kifayət qədər yeni mətn yığılıbsa (Ağıllı tur açıqdırsa: təxminən 400 simvol, abzas sonu və ya 20 dəqiqə gözləmə).
- **fn S:** indi düzəlt və yadda saxla. Başqa yazıya keçəndə və çıxanda da düzəldilir.
- Yarımçıq qalan son cümlə növbəti turu gözləyir; fn S-də və çıxışda o da düzəldilir.
- Düzəliş görünür, amma səssizdir: yanlış söz sönür, düzgünü adaçayı rəngində görünür və yavaş-yavaş mürəkkəb rənginə qayıdır. Bu arada sən o sözü dəyişmisənsə, Sagitta ona toxunmur.
- Claude yazı dilinin qaydalarına görə yalnız yazı səhvlərini, aşkar hərf səhvlərini və cümlə əvvəlindəki böyük hərfləri düzəldir. Söz seçiminə, üslubuna və durğu işarələrinə toxunmur. Yenidən yazmağa cəhd etsə, Sagitta o cavabı tətbiq etmir.
- **fn Z:** Claude-un son düzəliş qrupunu geri qaytarır. Adi **Ctrl+Z**-yə toxunmur. Toxunma lüğəti açıqdırsa, geri qaytardığın düzəlişi Sagitta öyrənir və bir daha etmir.
- Yazı dili (Parametrlər → Ümumi) azərbaycanca, türkcə və ya ingiliscə ola bilər; Claude o dilin qaydaları ilə düzəldir.

## İlham

- **fn I:** Claude kursorun ətrafını oxuyur və qısa bir ilham verir: mətnin hara getdiyinə dair bir müşahidə, bir neçə sual, bəzən bir obraz. Cümləni heç vaxt tamamlamır.
- Kart aşağıdan yumşaqca qalxır; yazmağa davam edəndə sönür. **Esc** və ya klik bağlayır.
- Səhifə boşdursa, başlamağın üçün kiçik bir qığılcım gəlir.
- İlham keşi açıqdırsa və son ilhamdan bəri mətn az dəyişibsə, eyni ilham yenidən göstərilir; token xərclənmir.

## İrəli rejim və qeydlər

Sagitta **İrəli rejimdə** açılır: yalnız irəli yazılır; kursor görünmür və həmişə sondadır; klik, ox düymələri, silmə, Ctrl+Z, yapışdırma və sürüşdürüb-buraxma yoxdur. **fn D** sərbəst rejimə keçir (kursor, silmə və Ctrl+Z qayıdır); yenə **fn D** ilə İrəli rejimə qayıdırsan.

Geri qayıdıb düzəltmək əvəzinə qeyd qoyursan:

- **⌫** (Backspace) qeyd açır (⟦, lavanda rəngli kursiv). Qeydini yaz, yenə **⌫** ilə bağla (⟧).
- Qeyd özündən əvvəlki mətnlə bağlıdır: “mavi yox, göy”, “son cümləni sil”, “əvvəlinə Bəlkə əlavə et” və ya sadəcə düzgün variant.
- Qeydlər fn S-də (və ya düzəliş turunda) işlənir: Claude istənən dəyişikliyi tapır, tətbiq edir və qeydi silir. fn Z bu dəyişikliyi geri qaytarır.

**Sürətli qeydlər** Claude-a getmir, dərhal yerində işlənir:

- ⟦x⟧ qeyddən əvvəlki son sözü silir.
- ⟦xx⟧ son cümləni silir.
- ⟦p⟧ qeydin yerində yeni abzas açır.
- ⟦?⟧ “bura qayıt” işarəsidir: kiçik, lavanda rəngli, mətndə qalır, Claude-a heç getmir və düzəlişi ləngitmir.

## Qaydalar və hazır ifadələr

**Qaydalar** qeydlə təyin olunur və qalıcıdır:

- Qısaltma: ⟦qayda: /hr yazanda Hörmətlə yaz⟧. Bundan sonra **/hr** yazanda Sagitta onu yerində, Claude-a getmədən əvəz edir.
- Ümumi qayda: ⟦qayda: bundan sonra “çünki” sözünü həmişə ayrıca yaz⟧. Bu cümlə hər düzəliş turunda Claude-a əlavə göstəriş kimi gedir.
- Qaydalar Parametrlər → Yazı və Claude bölməsində siyahılanır; oradan silinir.

**Toxunma lüğəti:** fn Z ilə geri qaytardığın düzəlişlər (“gun → gün” kimi) lüğətə yazılır və bir daha tətbiq olunmur. Parametrlər → Yazı və Claude bölməsində siyahılanır.

## Paketlər

Paketlər şəxsi zövqə bağlı element qruplarıdır; heç biri məcburi deyil. Quraşdırmada soruşulur, heç biri əvvəlcədən seçilmiş gəlmir; sonra Parametrlər → Xüsusiyyətlər bölməsində açıb-bağlayırsan.

- **Dini paket:** yeni yazılar bismillah ilə açılır (Amiri şrifti ilə, Claude-a heç getmir); selamün aleyküm, inşallah, maşallah kimi türkcə dini ifadələr həmişə düzgün yazılır (yalnız yazı dili türkcə olanda); **/sav**, **/ra**, **/cc**, **/as** qısaltmaları açılır. Paketi bağlasan, köhnə yazılardakı bismillah sətri yerində qalır.

## Xüsusiyyətlər

Parametrlər → Xüsusiyyətlər bölməsində hər əlavə xüsusiyyət bir-bir bağlana bilər: toxunma lüğəti, sürətli qeydlər, ağıllı tur, ilham keşi. Oxucu Gözü, musiqi, fonlar və rituallar Windows-a sonrakı versiyalarda gələcək.

**Tam ekran (fn T və ya F11):** Sagitta tam ekrana keçir, yan panel çəkilir. Windows-un “Narahat etməyin” rejimini istəsən, bildiriş sahəsindən özün aça bilərsən.

## Klaviatura qısayolları

**Yazarkən**

- **fn S** · indi düzəlt
- **fn I** · ilham ver
- **fn Z** · Claude-un son düzəlişini geri qaytar
- **fn T** və ya **F11** · tam ekran
- **Esc** · kartı bağla

**İrəli rejim və qeydlər**

- **fn D** · İrəli rejim / sərbəst rejim
- **⌫** · qeyd aç, yenə ⌫ ilə bağla
- ⟦x⟧ · ⟦xx⟧ · ⟦p⟧ · ⟦?⟧ · sürətli qeydlər

**Pəncərə**

- **Ctrl+N** yeni yazı · **Ctrl+,** parametrlər · **Ctrl+\\** yan panel · **Ctrl+F** axtar · **F1** bu bələdçi · **Ctrl+/** qısayol kartı

## Məxfilik

- Yazıların bu kompüterdə, Yazilar qovluğunda adi mətn kimi durur; tarixçə yerli git repozitoriyasındadır.
- Düzəliş üçün yalnız son yoxlamadan bəri yeni yazılan hissə və qısa kontekst sənin Claude Code-un vasitəsilə Anthropic-ə gedir. İlham yalnız sən istəyəndə gedir.
- Sagitta telemetriya, analitika və ya reklam məlumatı toplamır, hesab istəmir, öz-özünə şəbəkəyə qoşulmur.

## Problemlərin həlli

- **Küncdə “claude tapılmadı” yazılır:** Claude Code quraşdırılmayıb və ya axtarılan yerlərdə deyil. Başlanğıc bölməsindəki əmrlə quraşdır, sonra Parametrlər → Yazı və Claude → Bağlantını yoxla.
- **“Claude-a çatmaq olmadı, sonra yoxlayacağam”:** internet bağlantını, PowerShell-də `claude` ilə hesaba daxil olduğunu və istifadə limitini yoxla. Düzəldilməmiş hissə itmir; növbəti turda yenidən cəhd edilir.
- **Düzəliş heç gəlmir:** Ağıllı tur açıqdırsa, Sagitta kifayət qədər yeni mətnin yığılmasını gözləyir; fn S gözləmir. Açıq qeyd varkən avtomatik tur gözləyir.
- **Alt qısayolları işləmir:** soldakı Alt-dan istifadə etdiyinə əmin ol. Yenə işləmirsə, Parametrlər → Qısayollar bölməsində Ctrl+Shift-ə keç.
- **Silə bilmirəm:** İrəli rejimin məqsədi budur; ⌫ qeyd açır, səhvlər arxadan düzəlir. Doğrudan da geri qayıtmalısansa, fn D sərbəst rejimə keçir.
- **Yazının köhnə variantı lazımdır:** Yazilar qovluğu git repozitoriyasıdır; PowerShell-də `git log` ilə tarixçəyə baxa və ya onu bir git tətbiqi ilə aça bilərsən.

## Tez-tez verilən suallar

**Sagitta mənim yerimə yazırmı?**
Xeyr. Sagitta yalnız hərfləri və aşkar yazı səhvlərini düzəldir. İlham da sual və müşahidə kimi gəlir; hazır cümlə təklif etmir.

**Claude abunəliyi olmadan istifadə edə bilərəmmi?**
Bəli; yazmaq, İrəli rejim, sürətli qeydlər, hazır ifadələr və qaydalar Claude olmadan işləyir. Düzəliş, Claude-a gedən qeydlər və ilham işləmir.

**Yazılarım Mac-dəki Sagitta ilə uyğundurmu?**
Bəli. Fayllar eyni formatdadır (adi UTF-8 mətn, köməkçi fayllar `.yazi` qovluğunda); qovluğu hər iki kompüterdə aça bilərsən.

**Sagitta-nın Anthropic ilə əlaqəsi varmı?**
Xeyr. Sagitta sənin quraşdırdığın Claude Code-dan istifadə edir; Anthropic tərəfindən təsdiqlənməyib və dəstəklənmir.
