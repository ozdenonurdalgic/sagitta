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

## Oxucu Gözü və nəzərdən keçirmə

- **fn O · Skelet:** hər abzasın ilk cümləsi və uzunluğunu göstərən nazik zolaq; yazının tərs planı. Bir sətrə klikləyəndə ora yumşaqca sürüşür və o cümlə bir anlıq işıqlanır. fn O və ya Esc bağlayır.
- **fn R · Oxucu Gözü:** mətn yalnız oxunan olur və əks şriftlə (serifli şrift serifsizə, serifsiz seriflisə çevrilir), bir az dar sütunda göstərilir. Bir yerə klikləyib **⌫** ilə qeyd qoya bilərsən; yenə ⌫ bağlayır. Qeydlər fn S-də işlənir. Oxucu Gözü-nə girəndə İrəli rejim gözləməyə alınır, çıxanda axına qayıdırsan.
- **Redaktorun sualı:** Oxucu Gözü-ndə **fn I** ilham əvəzinə sakit bir redaktorun üç sətrini gətirir: yazının əslində başladığı cümlə, marağın düşdüyü yer və “Bu yazının bir cümləlik iddiası nədir?”. Yalnız sənin cümlələrini xatırladır, yeni cümlə təklif etmir.
- **Əks-səda xəritəsi:** Oxucu Gözü-ndə bir-birinə yaxın yerlərdə təkrarlanan söz köklərinin altında solğun lavanda xətt görünür.
- **fn B · Səsli oxu:** yazını bu kompüterdəki Windows səsi ilə oxuyur; oxunan cümlə yüngülcə işıqlanıb sönür. Yalnız cihazdakı səslər işlədilir, mətn heç yerə getmir. Kursorun olduğu abzasdan başlayır (İrəli rejimdə və ya sondasansa, əvvəldən). **Boşluq** fasilə verir, fn B və ya Esc dayandırır. Yazı dilində səs yoxdursa: Windows Parametrləri → Vaxt və dil → Danışıq → Səs əlavə et.
- **fn 3 · Dərin oxu:** yazının son abzasları yan-yana iki surət kimi gəlir. Gözlərini bir az çəpləşdirib yuxarıdakı iki nöqtəni üçə endirəndə mətn dərinləşir: indiki cümlə (İrəli rejimdə son cümlə, sərbəst rejimdə kursorun cümləsi) ən öndə, onun abzası bir az geridə, köhnə abzaslar getdikcə daha geridə; ⟦qeydlər⟧ mətnin önündə ayrıca bir qatda süzülür. Bu vaxt Claude bir sözü düzəltsə, o söz bir anlıq önə çıxıb yerinə oturur. Əvvəl düz gəlir, gözlər oturanda yavaş-yavaş dərinləşir. ↑ ↓ və təkər sürüşdürür; başqa bir düyməyə basanda yazıya qayıdırsan, basdığın düymə yazılır. Yazarkən mətn həmişə düz qalır; bu ayrıca bir oxu anıdır. Xüsusiyyətlər bölməsində “Dərin oxu öz-özünə” açıqdırsa, yarım dəqiqə toxunmayanda özü açılır (Dərinlik fonunun baxış anının yerinə). Uzun baxmaq gözü yorur, hamı da görə bilməyə bilər.
- **Kəsiklər dəftəri:** sərbəst rejimdə sildiyin və ya dəyişdirdiyin 80 simvoldan uzun parçalar səssizcə saxlanır. Menyu → Kəsiklər dəftəri-ndə birinə klikləyəndə mübadilə buferinə köçürülür.

Oxu alətlərindən Oxucu Gözü açıq gəlir; skelet, səsli oxu, əks-səda xəritəsi və kəsiklər dəftəri Parametrlər → Xüsusiyyətlər bölməsindən açılır.

## Musiqi

- **fn M · Musiqi:** yazarkən arxada astaca çalan, kompüterində yaradılan musiqi. Susmaya görə bağlıdır; fn M açır, yenə fn M bağlayır. Heç nə yüklənmir, internet lazım deyil.
- **Tidal kodu ilə yazılır:** musiqi canlı kodlaşdırmada işlədilən TidalCycles dilində yazılmış bir neçə sətirdən ibarətdir (`d2 $ every 4 rev $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"`). Sagitta hər 8 və ya 16 taktdan bir, canlı kodlaşdıran biri kimi proqramı yenidən yazır: yeni motiv, başqa akkord ardıcıllığı, başqa çevrilmələr, arabir tonallıq dəyişməsi. Eyni əhval tanınır, amma eyni musiqi iki dəfə çalmır; hər açılışda toxum da yenilənir.
- **Avtomatik:** yazma sürətin hansı sətirlərin çalacağını müəyyən edir. Yavaş yazanda yalnız pad və seyrək melodiya, sürətləndikcə arpecio, bas və yüngül ritm qoşulur. Son dəqiqədə yazdıqlarının hissi də əhvalı seçir: sakit, kədərli, ümidli, coşqun və ya dərin. Dəyişiklik yalnız takt əvvəlində və eyni hiss iki dəfə ardıcıl duyulanda olur.
- **Çalınan kodu göstər** (menyuda): o an çalan Tidal proqramını canlı göstərir; susan sətirlər işarələnir.
- **Öz kodumu çal** (Parametrlər → Səslər → Musiqi): musiqini özün yaz. Kod faylını aç… ilə `.yazi\muzik.tidal` Notepad-da açılır (ilk dəfə çalan proqramla dolu gəlir); yadda saxlayanda növbəti taktda çalır. `n` akkord kökündən qamma pilləsidir (qamma və akkordlar əhvaldan gəlir), `"k7"` akkorddur; səslər: piyano, epiyano, pad, kalimba, bas, cin, bd, br, hh. Sətrin sonuna `-- enerji 0.5` yazsan, sətir yalnız o yazma sürətində çalır.
- **Parametrlər → Səslər → Musiqi:** əhvalı əl ilə sabitləyə, səs səviyyəsini (Pıçıltı, Alçaq, Orta, Yüksək) seçə, yağış fonunu bağlaya bilərsən. “Hissi Claude seçsin” açıqdırsa, bir neçə dəqiqədən bir son dəqiqənin mətni Claude haiku-ya gedir; bağlı olanda (susmaya görə) hiss yalnız kompüterindəki bir lüğətlə duyulur.
- Mac versiyasındakı “yerli model melodiya təklif etsin” (Apple-ın cihazdakı modeli) Windows-da yoxdur; musiqi generatorla çalır.

## Rituallar

Hamısı istəyə bağlıdır, heç biri token xərcləmir. Təmmət sətrindəki hicri tarix yalnız Dini paket açıq olanda yazılır; bağlı olanda sətir “Son · …” ilə başlayır. Susmaya görə bağlı gəlirlər; Parametrlər → Xüsusiyyətlər bölməsindən bir-bir açılır.

- **Astana:** açılışda mətn görünmür; bismillah (Dini paket açıqdırsa və yazı onunla başlayırsa) yavaş-yavaş görünür, altında son günlərdə qoyduğun “sabah” sətri və ya yarımçıq qalan son cümlə. İlk düymədə, klikdə və ya bir neçə saniyədən sonra çəkilir; basdığın düymə itmir.
- **Sabah sətri:** çıxanda, həmin seansda yazmısansa, “Sabah haradan davam edəcəksən?” deyə soruşur. Enter yadda saxlayır (boş Enter keçir), Esc keçir; heç nəyə toxunmasan, öz-özünə keçir.
- **Təmmət:** Menyu → Yazını Bitir (Təmmət) yazının sonuna solğun, ortada duran bir son sətir qoyur: “Təmmət · 12 noyabr 2026 · 2 Cəmadiyəlaxır 1448 · 1.234 söz”. Claude bu sətrə toxunmur; yan paneldə yazının yanında kiçik bir işarə görünür.
- **Sətir sonu zəngi və karetka:** İrəli rejimdə sətrin sonuna yaxınlaşanda kiçik bir zəng, Enter-də karetka səsi. Düymə səsinin səviyyəsinə uyur; düymə səsi bağlıdırsa susur.
- **Yarpaq:** İrəli rejimdə hər 250 sözdən bir kağız sürüşür, köhnə yazı yüngülcə sönür, küncdə “3-cü yarpaq” görünür.
- **Vaxt işığı:** kağızın rəngi gün boyu çox yüngülcə dəyişir: dan yerində lavanda, səhərdə şaftalı, ikindidə saman, axşamda qızılgül, gecədə bənövşəyi. Tünd mövzuda yoxdur.
- **Mürəkkəb izi:** yan panelin altında son üç həftənin akvarel ləkələri; yazdığın gün tündləşir. Rəqəm və seriya yoxdur; bugünkü ləkə yazarkən yavaş-yavaş nəfəs alır.

## Görünüş və səslər

- **Mövzu:** Parametrlər → Görünüş. Solğun pastel mövzular və tünd mövzular; Avtomatik Windows-un açıq/tünd parametrinə uyur. Keçidlər yumşaq solma ilə olur.
- **Şrift:** Parametrlər → Görünüş. Sagitta-nın öz şriftləri (Literata, Lora…) və Windows şriftləri.
- **Fon:** Parametrlər → Görünüş → Fon (və ya menyuda Fon parametrləri…). Mətnin arxasında çox yavaş axan, istəyə bağlı canlı fon (bulud, qar, gecə səması…); hər birinin kiçik önizləməsi var, sıxlığını və sürətini tənzimləyə bilərsən. **Dərinlik** fonu yan-yana iki pəncərədə süzülən işıqlardır. Yazarkən solğun durur; yarım dəqiqə toxunmayanda mətn yavaşca geri çəkilir, pəncərələr və üstlərindəki iki nöqtə önə çıxır. Onda gözlərini bir az çəpləşdirib yuxarıdakı iki nöqtəni üçə endirəndə ortada dərinlik görünür. İstənilən düyməyə basanda yazı dərhal geri gəlir; mətn həmişə düz qalır. Sagitta arxa planda olanda fon dayanır; Windows-da “Animasiya effektləri” bağlıdırsa, demək olar hərəkətsizdir, Oxucu Gözü-ndə solur.
- **Fasilə: Dərinlik kartı** (menyuda): içindən Sagitta-nın oxu qalxan avtostereoqram (tək şəkilli stereoqram); paralel və ya çəp baxışa görə seçilir, “Yeni naxış” başqa naxış yaradır. Bir-iki dəqiqəlik göz fasiləsi üçündür; uzun baxmaq gözü yorur, hamı da görə bilməyə bilər.
- **Ölçü:** **Ctrl +** böyüdür, **Ctrl -** kiçildir, **Ctrl 0** susmaya görə ölçüyə qaytarır.
- **Düymə səsi** (Parametrlər → Səslər): əsl mexaniki klaviatura yazıları; müxtəlif paketlər, dörd səs səviyyəsi (Pıçıltı, Alçaq, Orta, Yüksək) və ya Bağlı. Paketi seçəndə qısa nümunə çalır.

## İxrac və çap

- **Ctrl+Shift+E · İxrac et:** açıq yazını düz mətn (.txt), Markdown (.md) və ya PDF kimi verir. “Qeydləri və ⟦?⟧ işarələrini çıxar” susmaya görə açıqdır. Yazının özü Yazilar qovluğunda olduğu kimi qalır; bu yalnız surətdir.
- **PDF:** Windows-un çap pəncərəsi açılır; printer kimi **PDF kimi yadda saxla** (və ya **Microsoft Print to PDF**) seç.
- **Ctrl+P · Çap et:** ağ kağız, tünd mürəkkəb; bismillah və təmmət ortada qalır.

## Paketlər

Paketlər şəxsi zövqə bağlı element qruplarıdır; heç biri məcburi deyil. Quraşdırmada soruşulur, heç biri əvvəlcədən seçilmiş gəlmir; sonra Parametrlər → Xüsusiyyətlər bölməsində açıb-bağlayırsan.

- **Dini paket:** yeni yazılar bismillah ilə açılır (Amiri şrifti ilə, Claude-a heç getmir); selamün aleyküm, inşallah, maşallah kimi türkcə dini ifadələr həmişə düzgün yazılır (yalnız yazı dili türkcə olanda); **/sav**, **/ra**, **/cc**, **/as** qısaltmaları açılır. Paketi bağlasan, köhnə yazılardakı bismillah sətri yerində qalır.

## Xüsusiyyətlər

Parametrlər → Xüsusiyyətlər bölməsində hər əlavə xüsusiyyət bir-bir açılıb bağlana bilər: toxunma lüğəti, sürətli qeydlər, ağıllı tur, ilham keşi, oxu alətləri və rituallar. Musiqi fn M ilə, fon Parametrlər → Görünüş bölməsindən açılır.

Mac versiyasındakı cihazdakı Apple modeli Windows-da yoxdur; düzəliş və ilham yalnız Claude Code ilə işləyir.

**Tam ekran (fn T və ya F11):** Sagitta tam ekrana keçir, yan panel çəkilir. Windows 11 tam ekran tətbiqlərdə bildirişləri özü susdurur (Parametrlər → Sistem → Bildirişlər → “Narahat etməyin rejimini avtomatik aç”, susmaya görə açıqdır). İstəsən “Narahat etməyin” rejimini bildiriş sahəsindən özün də aça bilərsən.

## Klaviatura qısayolları

**Yazarkən**

- **fn S** · indi düzəlt
- **fn I** · ilham ver
- **fn Z** · Claude-un son düzəlişini geri qaytar
- **fn T** və ya **F11** · tam ekran
- **Esc** · kartı bağla

**Oxu və musiqi**

- **fn O** · skelet
- **fn R** · Oxucu Gözü
- **fn B** · səsli oxu (**Boşluq** fasilə verir)
- **fn 3** · dərin oxu (çəp baxış)
- **fn M** · musiqi

**İrəli rejim və qeydlər**

- **fn D** · İrəli rejim / sərbəst rejim
- **⌫** · qeyd aç, yenə ⌫ ilə bağla
- ⟦x⟧ · ⟦xx⟧ · ⟦p⟧ · ⟦?⟧ · sürətli qeydlər

**Pəncərə**

- **Ctrl+N** yeni yazı · **Ctrl+,** parametrlər · **Ctrl+\\** yan panel · **Ctrl+F** axtar · **F1** bu bələdçi · **Ctrl+/** qısayol kartı
- **Ctrl+Shift+E** ixrac · **Ctrl+P** çap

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
